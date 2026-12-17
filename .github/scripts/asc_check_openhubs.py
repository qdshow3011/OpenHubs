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

def call(token, path, method="GET", body=None, ok=()):
    data = json.dumps(body).encode() if body is not None else None
    req = urllib.request.Request(API + path, data=data, method=method)
    req.add_header("Authorization", "Bearer " + token)
    if data:
        req.add_header("Content-Type", "application/json")
    try:
        with urllib.request.urlopen(req, timeout=60) as r:
            raw = r.read()
            return json.loads(raw) if raw else {}
    except urllib.error.HTTPError as e:
        detail = e.read().decode('utf-8', 'replace')[:2000]
        if e.code in ok:
            print("ASC", method, path, "HTTP", e.code, detail[:300], flush=True)
            return {}
        raise SystemExit(f"ASC {method} {path} HTTP {e.code}\n{detail}")


def distribute(token, build_id):
    groups = call(token, f"/v1/apps/{APP_ID}/betaGroups?limit=50")
    for g in groups.get("data", []):
        a = g["attributes"]
        print("group", g["id"], a.get("name"), "internal",
              a.get("isInternalGroup"), "allBuilds",
              a.get("hasAccessToAllBuilds"), flush=True)
        if not a.get("isInternalGroup"):
            continue
        res = call(token, f"/v1/betaGroups/{g['id']}/relationships/builds",
             method="POST",
             body={"data": [{"type": "builds", "id": build_id}]},
             ok=(404, 409, 422))
        print("build add POST to internal group", g["id"], "resp", res, flush=True)
        gb = call(token, f"/v1/betaGroups/{g['id']}/builds?limit=10")
        print("group builds", [(b["attributes"].get("version"),
              b["attributes"].get("processingState"))
              for b in gb.get("data", [])], flush=True)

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
                bd = call(token, f"/v1/builds/{r['data'][0]['id']}/buildBetaDetail")
                print("buildBetaDetail", bd.get("data",{}).get("attributes"), flush=True)
                distribute(token, r["data"][0]["id"])
                return
            if state in ("INVALID", "FAILED"):
                raise SystemExit(f"build processing {state}")
        else:
            print("build not visible yet", BUILD, flush=True)
        time.sleep(30)
    raise SystemExit("build processing timeout")

if __name__ == "__main__":
    main()
