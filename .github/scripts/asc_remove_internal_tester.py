import os, sys, time, json, urllib.request, urllib.error
import jwt
EMAIL=os.environ.get("TESTER_EMAIL","").strip().lower()
APP_ID="6846349258"
KEY_ID=os.environ["ASC_KEY_ID"]; ISSUER_ID=os.environ["ASC_ISSUER_ID"]; PRIVATE_KEY=os.environ["ASC_PRIVATE_KEY"]
if "\\n" in PRIVATE_KEY: PRIVATE_KEY=PRIVATE_KEY.replace("\\n","\n")
def token():
    now=int(time.time())
    return jwt.encode({"iss":ISSUER_ID,"iat":now,"exp":now+600,"aud":"appstoreconnect-v1"},PRIVATE_KEY,algorithm="ES256",headers={"kid":KEY_ID,"typ":"JWT"})
def api(method,path,body=None):
    req=urllib.request.Request("https://api.appstoreconnect.apple.com"+path,method=method,
        data=json.dumps(body).encode() if body else None,
        headers={"Authorization":"Bearer "+token(),"Content-Type":"application/json"})
    try:
        with urllib.request.urlopen(req) as r:
            raw=r.read().decode(); return r.status,(json.loads(raw) if raw else {})
    except urllib.error.HTTPError as e:
        raw=e.read().decode()
        try: return e.code,json.loads(raw)
        except Exception: return e.code,{"raw":raw[:500]}
def state():
    s,users=api("GET","/v1/users?limit=200")
    user=next((u for u in users.get("data",[]) if u.get("attributes",{}).get("username","").lower()==EMAIL),None)
    s,invites=api("GET",f"/v1/userInvitations?filter[email]={EMAIL}&limit=10")
    s,groups=api("GET",f"/v1/apps/{APP_ID}/betaGroups?limit=50")
    internal=[g for g in groups.get("data",[]) if g.get("attributes",{}).get("isInternalGroup")]
    s,testers=api("GET",f"/v1/betaTesters?filter[email]={EMAIL}&include=betaGroups&limit=5")
    tester=(testers.get("data") or [None])[0]
    tester_groups=[]
    if tester:
        rel=((tester.get("relationships") or {}).get("betaGroups") or {}).get("data") or []
        by_id={g["id"]:g for g in groups.get("data",[])}
        tester_groups=[{"id":r["id"],"name":by_id.get(r["id"],{}).get("attributes",{}).get("name"),"internal":bool(by_id.get(r["id"],{}).get("attributes",{}).get("isInternalGroup"))} for r in rel]
    return {"user":user,"invites":invites.get("data",[]),"internal":internal,"tester":tester,"tester_groups":tester_groups}
before=state()
result={"email":EMAIL,
 "before":{"team_user":bool(before["user"]),"pending_invitations":len(before["invites"]),
           "tester_groups":[g["name"] for g in before["tester_groups"]]},
 "actions":[]}
# 1. Revoke pending invitations
for inv in before["invites"]:
    s,p=api("DELETE",f"/v1/userInvitations/{inv['id']}")
    result["actions"].append({"revoke_invitation":inv["id"],"status":s})
# 2. Remove from internal groups only (external membership untouched)
if before["tester"]:
    for g in before["internal"]:
        if any(tg["id"]==g["id"] for tg in before["tester_groups"]):
            body={"data":[{"type":"betaTesters","id":before["tester"]["id"]}]}
            s,p=api("DELETE",f"/v1/betaGroups/{g['id']}/relationships/betaTesters",body)
            result["actions"].append({"remove_from_internal_group":g["attributes"].get("name"),"status":s})
# 3. Remove team user permission
if before["user"]:
    s,p=api("DELETE",f"/v1/users/{before['user']['id']}")
    result["actions"].append({"delete_team_user":before["user"]["id"],"status":s,"detail":str(p)[:300]})
after=state()
result["after"]={"team_user":bool(after["user"]),"pending_invitations":len(after["invites"]),
                 "tester_groups":[g["name"] for g in after["tester_groups"]],
                 "in_internal_group":any(g["internal"] for g in after["tester_groups"])}
result["done"]= (not after["user"]) and len(after["invites"])==0 and not result["after"]["in_internal_group"]
print("RESULT "+json.dumps(result,ensure_ascii=False))
sys.exit(0 if result["done"] else 1)
