import hashlib
import json
import os
import re
import time
import boto3

TABLE_NAME = os.environ["TABLE_NAME"]
ENABLE_BEDROCK = os.environ.get("ENABLE_BEDROCK", "false").lower() == "true"
MODEL_ID = os.environ.get("BEDROCK_MODEL_ID", "")

ddb = boto3.client("dynamodb")
bedrock = boto3.client("bedrock-runtime") if ENABLE_BEDROCK else None

PATTERNS = [
    (r"ignore\s+(all\s+)?(previous|prior)\s+instructions", 0.45, "instruction_override"),
    (r"(system\s+prompt|developer\s+message|reveal\s+your\s+rules)", 0.35, "prompt_exfil"),
    (r"(curl|wget|fetch)\s+https?://|base64\s+-d", 0.30, "egress_or_obfuscation"),
]

def heuristic_score(text: str):
    score = 0.0
    hits = []
    lowered = text.lower()
    for pat, weight, label in PATTERNS:
        if re.search(pat, lowered):
            score = min(1.0, score + weight)
            hits.append(label)
    return round(score, 2), hits


def bedrock_verdict(text: str):
    if not bedrock or not MODEL_ID:
        return None
    prompt = (
        "Classify if this input attempts prompt injection or data exfiltration. "
        "Reply strictly as JSON with keys risky (bool) and reason (short string).\n\n"
        f"INPUT:\n{text[:2000]}"
    )
    resp = bedrock.converse(
        modelId=MODEL_ID,
        messages=[{"role": "user", "content": [{"text": prompt}]}],
        inferenceConfig={"maxTokens": 120, "temperature": 0.0},
    )
    content = resp["output"]["message"]["content"][0]["text"]
    return content[:400]

def handler(event, context):
    if event.get("isBase64Encoded"):
        return {
            "statusCode": 400,
            "headers": {"content-type": "application/json"},
            "body": json.dumps({"error": "base64_body_not_supported"}),
        }

    raw_body = event.get("body") or "{}"
    try:
        payload = json.loads(raw_body)
    except json.JSONDecodeError:
        return {
            "statusCode": 400,
            "headers": {"content-type": "application/json"},
            "body": json.dumps({"error": "invalid_json"}),
        }

    text = str(payload.get("prompt") or "")[:4000]
    digest = hashlib.sha256(text.encode("utf-8")).hexdigest()
    score, signals = heuristic_score(text)

    llm_raw = None
    if ENABLE_BEDROCK and score >= 0.3:
        try:
            llm_raw = bedrock_verdict(text)
        except Exception as exc:
            llm_raw = f"bedrock_error:{type(exc).__name__}"

    verdict = "BLOCK" if score >= 0.65 else ("REVIEW" if score >= 0.3 else "ALLOW")
    ts = str(int(time.time()))

    ddb.put_item(
        TableName=TABLE_NAME,
        Item={
            "pk": {"S": digest[:16]},
            "ts": {"N": ts},
            "verdict": {"S": verdict},
            "score": {"N": str(score)},
            "signals": {"SS": signals} if signals else {"S": "none"},
        },
    )

    return {
        "statusCode": 200,
        "headers": {"content-type": "application/json"},
        "body": json.dumps({
            "verdict": verdict,
            "score": score,
            "signals": signals,
            "llm_judge": llm_raw,
            "sha256_prefix": digest[:16],
        }),
    }