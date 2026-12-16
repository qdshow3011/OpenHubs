import os, sys, time, json, urllib.request, urllib.error
import jwt  # PyJWT

EMAIL = os.environ.get("TESTER_EMAIL","chendejingyi@gmail.com").strip().lower()
APP_ID = "6846349258"
KEY_ID = os.environ["ASC_KEY_ID"]
ISSUER_ID = os.environ["ASC_ISSUER_ID"]
PRIVATE_KEY = os.environ["ASC_PRIVATE_KEY"]
if "\\n" in PRIVATE_KEY:
    PRIVATE_KEY = PRIVATE_KEY.replace("\\n", "\n")

def token():
    now = int(time.time())
    return jwt.encode(
        {"iss": ISSUER_ID, "iat": now, "exp": now + 600, "aud": "appstoreconnect-v1"},
        PRIVATE_KEY, algorithm="ES256", headers={"kid": KEY_ID, "typ": "JWT"})

def api(method, path, body=None):
    req = urllib.request.Request(
        "https://api.appstoreconnect.apple.com" + path,
        method=method,
        data=json.dumps(body).encode() if body else None,
        headers={"Authorization": "Bearer " + token(),
                 "Content-Type": "application/json"})
    try:
        with urllib.request.urlopen(req) as r:
            raw = r.read().decode()
            return r.status, json.loads(raw) if raw else {}
    except urllib.error.HTTPError as e:
        raw = e.read().decode()
        try:
            return e.code, json.loads(raw)
        except Exception:
            return e.code, {"raw": raw[:500]}

def show(label, status, payload):
    print(f"== {label}: HTTP {status}")
    print(json.dumps(payload, ensure_ascii=False)[:3000])

# 1. Current state: team user? pending invitation? beta tester?
s, users = api("GET", "/v1/users?limit=200")
show("users", s, {"count": len(users.get("data", []))})
user = next((u for u in users.get("data", [])
             if u.get("attributes", {}).get("username", "").lower() == EMAIL), None)

s, invites = api("GET", f"/v1/userInvitations?filter[email]={EMAIL}&limit=5")
show("userInvitations", s, invites)
invite = (invites.get("data") or [None])[0]

s, groups = api("GET", f"/v1/apps/{APP_ID}/betaGroups?limit=50")
show("betaGroups", s, groups)
internal = [g for g in groups.get("data", [])
            if g.get("attributes", {}).get("isInternalGroup")]
print("internal groups:", [(g["id"], g["attributes"].get("name")) for g in internal])

s, testers = api("GET", f"/v1/betaTesters?filter[email]={EMAIL}&include=betaGroups&limit=5")
show("betaTesters", s, testers)
tester = (testers.get("data") or [None])[0]

result = {"email": EMAIL, "team_user": bool(user),
          "pending_invitation": bool(invite),
          "internal_groups": [g["attributes"].get("name") for g in internal]}

if not internal:
    result["error"] = "no internal beta group found"
    print("RESULT " + json.dumps(result, ensure_ascii=False)); sys.exit(1)
group = internal[0]

if user:
    roles = user.get("attributes", {}).get("roles", [])
    result["roles"] = roles
    eligible = {"ADMIN", "APP_MANAGER", "DEVELOPER", "MARKETING"}
    if not (set(roles) & eligible):
        result["error"] = f"team user roles {roles} cannot be internal tester"
        print("RESULT " + json.dumps(result, ensure_ascii=False)); sys.exit(1)
    if not tester:
        body = {"data": {"type": "betaTesters",
                         "attributes": {"email": EMAIL},
                         "relationships": {"betaGroups": {"data": [
                             {"type": "betaGroups", "id": group["id"]}]}}}}
        s, created = api("POST", "/v1/betaTesters", body)
        show("create betaTester", s, created)
        tester = created.get("data")
        result["tester_created"] = s in (200, 201)
    if tester:
        ok = True
        for g in internal:
            body = {"data": [{"type": "betaTesters", "id": tester["id"]}]}
            s, added = api("POST", f"/v1/betaGroups/{g['id']}/relationships/betaTesters", body)
            show(f"add to internal group {g['attributes'].get('name')}", s, added)
            ok = ok and s in (200, 201, 204)
        result["added_to_internal_group"] = ok
        result["needs_accept_invitation"] = False
elif invite:
    result["added_to_internal_group"] = False
    result["needs_accept_invitation"] = True
    result["note"] = "team invitation already pending; add to internal group after acceptance"
else:
    body = {"data": {"type": "userInvitations",
                     "attributes": {"email": EMAIL, "firstName": os.environ.get("TESTER_FIRST_NAME","BestHubs"),
                                    "lastName": os.environ.get("TESTER_LAST_NAME","Tester"), "roles": ["DEVELOPER"],
                                    "allAppsVisible": False,
                                    "provisioningAllowed": False},
                     "relationships": {"visibleApps": {"data": [
                         {"type": "apps", "id": APP_ID}]}}}}
    s, created = api("POST", "/v1/userInvitations", body)
    show("create userInvitation", s, created)
    result["invitation_sent"] = s in (200, 201)
    result["added_to_internal_group"] = False
    result["needs_accept_invitation"] = True
    result["note"] = "invited as DEVELOPER (BestHubs only); add to internal group after acceptance"

# Latest build available to internal group
s, builds = api("GET", f"/v1/builds?filter[app]={APP_ID}&sort=-uploadedDate&limit=3"
                       "&fields[builds]=version,uploadedDate,processingState")
show("latest builds", s, builds)
result["latest_builds"] = [
    {"version": b["attributes"].get("version"),
     "processingState": b["attributes"].get("processingState"),
     "uploadedDate": b["attributes"].get("uploadedDate")}
    for b in builds.get("data", [])]
print("RESULT " + json.dumps(result, ensure_ascii=False))
