import json
import sys
import urllib.error
import urllib.request

SUPABASE_URL = "https://ckvjmsctfuzhykxxjqbh.supabase.co"
ANON_KEY = "sb_publishable_EKnrIqc-Eh45NmtQtjHRpA_LEWg2Xkn"

DEMO_CASES = [
    ("Class-3-EDU", "class_3"),
    ("  class-4-edu ", "class_4"),
    ("CLASS-5-EDU", "class_5"),
    ("class-6-edu", "class_6"),
    (" Class-7-Edu ", "class_7"),
]


def call_rpc(token: str, fn: str, params: dict) -> tuple[int, dict]:
    req = urllib.request.Request(
        f"{SUPABASE_URL}/rest/v1/rpc/{fn}",
        data=json.dumps(params).encode("utf-8"),
        headers={
            "apikey": ANON_KEY,
            "Authorization": f"Bearer {token}",
            "Content-Type": "application/json",
        },
        method="POST",
    )
    try:
        with urllib.request.urlopen(req, timeout=15) as resp:
            return resp.status, json.loads(resp.read().decode("utf-8"))
    except urllib.error.HTTPError as e:
        return e.code, json.loads(e.read().decode("utf-8"))


def main():
    auth_req = urllib.request.Request(
        f"{SUPABASE_URL}/auth/v1/signup",
        data=b"{}",
        headers={"apikey": ANON_KEY, "Content-Type": "application/json"},
        method="POST",
    )
    with urllib.request.urlopen(auth_req, timeout=15) as resp:
        token = json.loads(resp.read().decode("utf-8"))["access_token"]

    for raw_code, expected_class in DEMO_CASES:
        normalized = "".join(raw_code.strip().upper().split())
        status, body = call_rpc(token, "validate_classroom_code", {"p_code": normalized})
        if status != 200 or body.get("valid") is not True or body.get("class_id") != expected_class:
            print(f"[FAIL] {raw_code!r} -> status={status}, body={body}")
            sys.exit(1)
        print(f"[PASS] {raw_code!r} -> class_id={body['class_id']} ({body.get('classroom_name')})")

    status, bad_body = call_rpc(token, "validate_classroom_code", {"p_code": "INVALID-CODE-999"})
    if status != 200 or bad_body.get("valid") is not False:
        print(f"[FAIL] Invalid code should be rejected: status={status}, body={bad_body}")
        sys.exit(1)
    print(f"[PASS] Invalid code rejected cleanly: {bad_body.get('error_message')}")


if __name__ == "__main__":
    main()
