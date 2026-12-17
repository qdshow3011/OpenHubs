import os, time, json, urllib.request, urllib.error
import jwt
APP_ID="6846349258"; NEW_NAME="OpenHubs"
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
        with urllib.request.urlopen(req) as r: return r.status,json.loads(r.read().decode() or "{}")
    except urllib.error.HTTPError as e:
        raw=e.read().decode()
        try: return e.code,json.loads(raw)
        except Exception: return e.code,{"raw":raw[:800]}
out={}
s,app=api("GET",f"/v1/apps/{APP_ID}")
out["app_status"]=s; out["app_name_before"]=app.get("data",{}).get("attributes",{}).get("name")
s,infos=api("GET",f"/v1/apps/{APP_ID}/appInfos")
out["appInfos_status"]=s; out["renames"]=[]
for info in infos.get("data",[]):
    iid=info["id"]
    s2,locs=api("GET",f"/v1/appInfos/{iid}/appInfoLocalizations")
    for loc in locs.get("data",[]):
        lid=loc["id"]; a=loc["attributes"]
        if a.get("name")==NEW_NAME:
            out["renames"].append({"locale":a.get("locale"),"before":a.get("name"),"status":"already"}); continue
        s3,resp=api("PATCH",f"/v1/appInfoLocalizations/{lid}",{"data":{"type":"appInfoLocalizations","id":lid,"attributes":{"name":NEW_NAME}}})
        out["renames"].append({"locale":a.get("locale"),"before":a.get("name"),"patch_status":s3,
            "after":resp.get("data",{}).get("attributes",{}).get("name"),
            "errors":resp.get("errors")})
s,app=api("GET",f"/v1/apps/{APP_ID}")
out["app_name_after"]=app.get("data",{}).get("attributes",{}).get("name")
print("RESULT_JSON_START"); print(json.dumps(out,ensure_ascii=False,indent=1)); print("RESULT_JSON_END")
