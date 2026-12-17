#!/usr/bin/env python3
"""Read-only: poll OpenHubs build processing state until VALID."""
import base64, json, os, subprocess, sys, time, urllib.error, urllib.parse, urllib.request
API = "https://api.appstoreconnect.apple.com"
APP_ID = "6846349258"
BUILD = os.environ.get("BUILD_NUMBER", "2026110464")

def b64url(d):
    return base64.urlsafe_b64encode(d).rstrip(b"=").decode()

def make_jwt(key_path, key_id, issuer):
    h = {"alg": "ES256", "kid": key_id, "typ": "JWT"}
    now = int(time.time())
    p = {"iss": issuer, "iat": now, "exp": now + 1200, "aud": "appstoreconnect-v1"}
    si = b64url(json.dumps(h).encode()) + "." + b64url(json.dumps(p).encode())
    der = subprocess.check_output(
        ["openssl", "dgst", "-sha256", "-sign", key_path], input=si.encode()
    )
    idx = 2
    if der[1] & 0x80:
        idx += der[1] & 0x7F
    parts = []
    for _ in range(2):
        ln = der[idx + 1]
        v = der[idx + 2:idx + 2 + ln].lstrip(b"\x00")
        parts.append(v.rjust(32, b"\x00"))
        idx += 2 + ln
    return si + "." + b64url(b"".join(parts))

def call(token, path):
    req = urllib.request.Request(API + path, method="GET")
    req.add_header("Authorization", "Bearer " + token)
    try:
        with urllib.request.urlopen(req, timeout=60) as r:
            return json.loads(r.read() or b"{}")
    except urllib.error.HTTPError as e:
        raise SystemExit(f"ASC GET {path} HTTP {e.code}\n{e.read().decode('utf-8', 'replace')[:2000]}")

def main():
    tmp = os.environ.get("RUNNER_TEMP", "/tmp")
    kp = os.path.join(tmp, "asc_key.p8")
    with open(kp, "w") as f:
        f.write(os.environ["ASC_PRIVATE_KEY"])
    token = make_jwt(kp, os.environ["ASC_KEY_ID"], os.environ["ASC_ISSUER_ID"])
    app = call(token, f"/v1/apps/{APP_ID}")["data"]
    print("app", app["id"], app["attributes"].get("name"),
          app["attributes"].get("bundleId"), flush=True)
    for _ in range(60):
        q = urllib.parse.urlencode(
            {"filter[app]": APP_ID, "filter[version]": BUILD, "limit": 5,
             "include": "preReleaseVersion"})
        r = call(token, f"/v1/builds?{q}")
        if r.get("data"):
            for build in r["data"]:
                a = build["attributes"]
                print("build", build["id"], "version", a.get("version"),
                      "state", a.get("processingState"),
                      "expired", a.get("expired"),
                      "uploaded", a.get("uploadedDate"), flush=True)
            state = r["data"][0]["attributes"].get("processingState")
            if state == "VALID":
                print("ASC_BUILD_VALID", BUILD, flush=True)
                return
            if state in ("INVALID", "FAILED"):
                raise SystemExit(f"build processing {state}")
        else:
            print("build not visible yet", BUILD, flush=True)
        time.sleep(30)
    raise SystemExit("build processing timeout")

if __name__ == "__main__":
    main()
