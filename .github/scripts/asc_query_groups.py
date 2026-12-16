import os, time, json, urllib.request, urllib.error, urllib.parse
import jwt
APP_ID="6846349258"
KEY_ID=os.environ["ASC_KEY_ID"]; ISSUER_ID=os.environ["ASC_ISSUER_ID"]; PRIVATE_KEY=os.environ["ASC_PRIVATE_KEY"]
if "\\n" in PRIVATE_KEY: PRIVATE_KEY=PRIVATE_KEY.replace("\\n","\n")
def token():
    now=int(time.time())
    return jwt.encode({"iss":ISSUER_ID,"iat":now,"exp":now+600,"aud":"appstoreconnect-v1"},PRIVATE_KEY,algorithm="ES256",headers={"kid":KEY_ID,"typ":"JWT"})
def api(path):
    url=path if path.startswith("http") else "https://api.appstoreconnect.apple.com"+path
    req=urllib.request.Request(url,headers={"Authorization":"Bearer "+token()})
    try:
        with urllib.request.urlopen(req) as r: return r.status,json.loads(r.read().decode() or "{}")
    except urllib.error.HTTPError as e:
        raw=e.read().decode()
        try: return e.code,json.loads(raw)
        except Exception: return e.code,{"raw":raw[:500]}
def all_data(path):
    out=[]; status=None
    while path:
        status,payload=api(path)
        if status!=200: return status,out,payload
        out+=payload.get("data",[])
        path=(payload.get("links") or {}).get("next")
    return status,out,{}
result={}
s,groups,err=all_data(f"/v1/apps/{APP_ID}/betaGroups?limit=50")
result["groups_status"]=s
internal=[g for g in groups if g.get("attributes",{}).get("isInternalGroup")]
result["all_groups"]=[{"name":g["attributes"].get("name"),"internal":g["attributes"].get("isInternalGroup")} for g in groups]
result["internal_groups"]=[]
for g in internal:
    gid=g["id"]; a=g["attributes"]
    s,testers,_=all_data(f"/v1/betaGroups/{gid}/betaTesters?limit=200")
    s2,builds,_=all_data(f"/v1/betaGroups/{gid}/builds?limit=200")
    bsorted=sorted(builds,key=lambda b:b.get("attributes",{}).get("uploadedDate",""),reverse=True)
    result["internal_groups"].append({
      "name":a.get("name"),"id":gid,"attributes":a,
      "member_count":len(testers),
      "members":[{"email":t["attributes"].get("email"),"name":" ".join(filter(None,[t["attributes"].get("firstName"),t["attributes"].get("lastName")])),"inviteType":t["attributes"].get("inviteType"),"state":t["attributes"].get("state")} for t in testers],
      "builds_count":len(builds),
      "latest_group_builds":[{"version":b["attributes"].get("version"),"processingState":b["attributes"].get("processingState"),"uploadedDate":b["attributes"].get("uploadedDate"),"expired":b["attributes"].get("expired")} for b in bsorted[:5]],
    })
s,builds,_=all_data(f"/v1/builds?filter[app]={APP_ID}&sort=-uploadedDate&limit=10")
result["latest_app_builds"]=[{"version":b["attributes"].get("version"),"processingState":b["attributes"].get("processingState"),"uploadedDate":b["attributes"].get("uploadedDate"),"expired":b["attributes"].get("expired")} for b in builds[:10]]
s,invites,_=all_data("/v1/userInvitations?limit=200")
result["pending_invitations"]=[{"email":i["attributes"].get("email"),"roles":i["attributes"].get("roles"),"expirationDate":i["attributes"].get("expirationDate"),"allAppsVisible":i["attributes"].get("allAppsVisible")} for i in invites]
s,users,_=all_data("/v1/users?limit=200")
result["team_users"]=[{"username":u["attributes"].get("username"),"roles":u["attributes"].get("roles")} for u in users]
print("RESULT_JSON_START")
print(json.dumps(result,ensure_ascii=False,indent=1))
print("RESULT_JSON_END")
