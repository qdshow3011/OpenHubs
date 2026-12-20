import os, sys, time, json, urllib.request, urllib.error
import jwt
EMAIL=os.environ.get("TESTER_EMAIL","").strip().lower()
APP_ID="6846349258"
KEY_ID=os.environ["ASC_KEY_ID"]; ISSUER_ID=os.environ["ASC_ISSUER_ID"]
PRIVATE_KEY=os.environ["ASC_PRIVATE_KEY"]
if "\\n" in PRIVATE_KEY: PRIVATE_KEY=PRIVATE_KEY.replace("\\n","\n")
def token():
    now=int(time.time())
    return jwt.encode({"iss":ISSUER_ID,"iat":now,"exp":now+600,"aud":"appstoreconnect-v1"},PRIVATE_KEY,algorithm="ES256",headers={"kid":KEY_ID,"typ":"JWT"})
def api(method,path,body=None):
    req=urllib.request.Request("https://api.appstoreconnect.apple.com"+path,method=method,data=json.dumps(body).encode() if body else None,headers={"Authorization":"Bearer "+token(),"Content-Type":"application/json"})
    try:
        with urllib.request.urlopen(req) as r:
            raw=r.read().decode(); return r.status, json.loads(raw) if raw else {}
    except urllib.error.HTTPError as e:
        raw=e.read().decode()
        try: return e.code, json.loads(raw)
        except Exception: return e.code, {"raw":raw[:500]}
def show(label,s,p): print(f"== {label}: HTTP {s}"); print(json.dumps(p,ensure_ascii=False)[:2000])

s,testers=api("GET",f"/v1/betaTesters?filter[email]={EMAIL}&include=betaGroups&limit=5")
show("betaTesters",s,testers)
tester=(testers.get("data") or [None])[0]
if not tester:
    print("RESULT "+json.dumps({"email":EMAIL,"error":"betaTester not found"})); sys.exit(1)
tid=tester["id"]; state=tester.get("attributes",{}).get("state")
group_ids=[g["id"] for g in tester.get("relationships",{}).get("betaGroups",{}).get("data",[])]
print("tester",tid,"state",state,"groups",group_ids)

# Primary: resend invitation via betaTesterInvitations
body={"data":{"type":"betaTesterInvitations","relationships":{
  "app":{"data":{"type":"apps","id":APP_ID}},
  "betaTester":{"data":{"type":"betaTesters","id":tid}}}}}
s,resp=api("POST","/v1/betaTesterInvitations",body)
show("betaTesterInvitations POST",s,resp)
if s in (200,201):
    print("RESULT "+json.dumps({"email":EMAIL,"resent":True,"method":"betaTesterInvitations","state_before":state})); sys.exit(0)

# Fallback: delete tester and recreate in same groups -> triggers fresh invitation.
# Team-user status is untouched; group ids recorded above and restored on recreate.
print("primary resend failed, evaluating fallback delete+recreate")
s,resp=api("DELETE",f"/v1/betaTesters/{tid}")
show("DELETE betaTester",s,resp)
if s not in (200,204):
    print("RESULT "+json.dumps({"email":EMAIL,"resent":False,"error":"delete failed","status":s})); sys.exit(1)
body={"data":{"type":"betaTesters","attributes":{"email":EMAIL},
  "relationships":{"betaGroups":{"data":[{"type":"betaGroups","id":g} for g in group_ids]}}}}
for attempt in (1,2):
    s,resp=api("POST","/v1/betaTesters",body)
    show(f"recreate betaTester attempt{attempt}",s,resp)
    if s in (200,201): break
    time.sleep(5)
if s not in (200,201):
    print("RESULT "+json.dumps({"email":EMAIL,"resent":False,"error":"recreate failed after delete","status":s,"groups_to_restore":group_ids})); sys.exit(1)
new_id=resp["data"]["id"]
# verify groups restored (add any missing)
s,chk=api("GET",f"/v1/betaTesters/{new_id}?include=betaGroups")
show("verify tester",s,chk)
have=[g["id"] for g in chk.get("data",{}).get("relationships",{}).get("betaGroups",{}).get("data",[])]
missing=[g for g in group_ids if g not in have]
for g in missing:
    s2,r2=api("POST",f"/v1/betaGroups/{g}/relationships/betaTesters",{"data":[{"type":"betaTesters","id":new_id}]})
    show(f"restore group {g}",s2,r2)
print("RESULT "+json.dumps({"email":EMAIL,"resent":True,"method":"delete+recreate","new_tester_id":new_id,"groups_restored":group_ids,"state_before":state}))
