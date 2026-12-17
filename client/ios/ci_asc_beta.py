#!/usr/bin/env python3
"""Poll build processing, ensure internal beta group + tester, distribute."""
import base64, json, os, subprocess, sys, time, urllib.error, urllib.parse, urllib.request
API="https://api.appstoreconnect.apple.com"
BUNDLE="com.getbesthubs.vpn"; BUILD=os.environ.get("BUILD_NUMBER","2026110462")
EMAIL=os.environ.get("TESTER_EMAIL","czk@workbao.net")
def b64url(d): return base64.urlsafe_b64encode(d).rstrip(b"=").decode()
def make_jwt(key_path,key_id,issuer):
    h={"alg":"ES256","kid":key_id,"typ":"JWT"}; now=int(time.time())
    p={"iss":issuer,"iat":now,"exp":now+1200,"aud":"appstoreconnect-v1"}
    si=b64url(json.dumps(h).encode())+"."+b64url(json.dumps(p).encode())
    der=subprocess.check_output(["openssl","dgst","-sha256","-sign",key_path],input=si.encode())
    idx=2
    if der[1]&0x80: idx+=der[1]&0x7F
    parts=[]
    for _ in range(2):
        ln=der[idx+1]; v=der[idx+2:idx+2+ln].lstrip(b"\x00"); parts.append(v.rjust(32,b"\x00")); idx+=2+ln
    return si+"."+b64url(b"".join(parts))
class ASC:
    def __init__(s,t): s.t=t
    def call(s,m,path,body=None,ok=(200,201,204)):
        data=json.dumps(body).encode() if body is not None else None
        req=urllib.request.Request(API+path,data=data,method=m)
        req.add_header("Authorization","Bearer "+s.t)
        if data: req.add_header("Content-Type","application/json")
        try:
            with urllib.request.urlopen(req,timeout=60) as r:
                raw=r.read(); return r.status,(json.loads(raw) if raw else {})
        except urllib.error.HTTPError as e:
            detail=e.read().decode("utf-8","replace")[:2000]
            if e.code in ok: return e.code,detail
            raise SystemExit(f"ASC {m} {path} HTTP {e.code}\n{detail}")
def main():
    tmp=os.environ["RUNNER_TEMP"]; kp=os.path.join(tmp,"asc_key.p8")
    with open(kp,"w") as f: f.write(os.environ["ASC_PRIVATE_KEY"])
    asc=ASC(make_jwt(kp,os.environ["ASC_KEY_ID"],os.environ["ASC_ISSUER_ID"]))
    _,apps=asc.call("GET",f"/v1/apps?filter[bundleId]={BUNDLE}")
    app=apps["data"][0]; app_id=app["id"]; print("app",app_id,app["attributes"]["name"])
    build=None
    for i in range(60):
        q=urllib.parse.urlencode({"filter[app]":app_id,"filter[version]":BUILD,"limit":1})
        _,r=asc.call("GET",f"/v1/builds?{q}")
        if r.get("data"):
            build=r["data"][0]; state=build["attributes"].get("processingState")
            print("build",build["id"],"state",state,"expired",build["attributes"].get("expired"),flush=True)
            if state=="VALID": break
            if state in ("INVALID","FAILED"): raise SystemExit(f"build processing {state}")
        else:
            print("build not visible yet",flush=True)
        time.sleep(30)
    else:
        raise SystemExit("build processing timeout")
    # beta group
    _,groups=asc.call("GET",f"/v1/apps/{app_id}/betaGroups?limit=50")
    group=None
    for g in groups.get("data",[]):
        print("group",g["id"],g["attributes"])
        if g["attributes"].get("isInternalGroup"): group=g; break
    if not group:
        _,created=asc.call("POST","/v1/betaGroups",{"data":{"type":"betaGroups","attributes":{"name":"Internal","isInternalGroup":True,"hasAccessToAllBuilds":True},"relationships":{"app":{"data":{"type":"apps","id":app_id}}}}})
        group=created["data"]; print("created internal group",group["id"])
    gid=group["id"]
    # tester
    q=urllib.parse.urlencode({"filter[email]":EMAIL})
    _,testers=asc.call("GET",f"/v1/betaTesters?{q}")
    if testers.get("data"):
        tid=testers["data"][0]["id"]; print("tester exists",tid,testers["data"][0]["attributes"])
        code,_=asc.call("POST",f"/v1/betaGroups/{gid}/relationships/betaTesters",{"data":[{"type":"betaTesters","id":tid}]},ok=(204,409,422))
        print("add tester to group status",code)
    else:
        _,created=asc.call("POST","/v1/betaTesters",{"data":{"type":"betaTesters","attributes":{"email":EMAIL,"firstName":"zukai","lastName":"Chen"},"relationships":{"betaGroups":{"data":[{"type":"betaGroups","id":gid}]}}}})
        print("created tester",created["data"]["id"])
    # distribute build to group
    code,resp=asc.call("POST",f"/v1/betaGroups/{gid}/relationships/builds",{"data":[{"type":"builds","id":build["id"]}]},ok=(204,409,422))
    print("add build to group status",code,resp if code!=204 else "")
    _,gb=asc.call("GET",f"/v1/betaGroups/{gid}/builds?limit=10")
    print("group builds",[(b["attributes"].get("version"),b["attributes"].get("processingState")) for b in gb.get("data",[])])
    _,gt=asc.call("GET",f"/v1/betaGroups/{gid}/betaTesters?limit=10")
    print("group testers",[t["attributes"].get("email") for t in gt.get("data",[])])
if __name__=="__main__": main()
