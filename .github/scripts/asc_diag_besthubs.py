#!/usr/bin/env python3
"""Diagnose + fix BestHubs (6848453132) TestFlight invisibility."""
import base64, json, os, subprocess, sys, time, urllib.error, urllib.parse, urllib.request
API="https://api.appstoreconnect.apple.com"
NEW_APP="6848453132"; OLD_APP="6846349258"; EMAIL="czk@workbao.net"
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
TOKEN=None
def call(m,path,body=None):
    data=json.dumps(body).encode() if body is not None else None
    req=urllib.request.Request(API+path,data=data,method=m)
    req.add_header("Authorization","Bearer "+TOKEN)
    if data: req.add_header("Content-Type","application/json")
    try:
        with urllib.request.urlopen(req,timeout=60) as r:
            raw=r.read(); return r.status,(json.loads(raw) if raw else {})
    except urllib.error.HTTPError as e:
        raw=e.read().decode("utf-8","replace")
        try: return e.code,json.loads(raw)
        except Exception: return e.code,{"raw":raw[:800]}
def show(label,st,obj):
    print(f"\n### {label} HTTP {st}")
    print(json.dumps(obj,ensure_ascii=False)[:3000],flush=True)
def main():
    global TOKEN
    tmp=os.environ["RUNNER_TEMP"]; kp=os.path.join(tmp,"asc_key.p8")
    key=os.environ["ASC_PRIVATE_KEY"]
    if "\\n" in key: key=key.replace("\\n","\n")
    with open(kp,"w") as f: f.write(key)
    TOKEN=make_jwt(kp,os.environ["ASC_KEY_ID"],os.environ["ASC_ISSUER_ID"])
    # builds of new app
    st,r=call("GET",f"/v1/builds?filter[app]={NEW_APP}&sort=-uploadedDate&limit=10&include=buildBetaDetail,preReleaseVersion")
    show("new app builds",st,r)
    builds=r.get("data",[]) if st==200 else []
    build=next((b for b in builds if b["attributes"].get("version")=="2026110462"), builds[0] if builds else None)
    # groups both apps
    group=None
    for app,label in [(NEW_APP,"new"),(OLD_APP,"old")]:
        st,r=call("GET",f"/v1/apps/{app}/betaGroups?limit=50")
        show(f"{label} app betaGroups",st,r)
        for g in r.get("data",[]) if st==200 else []:
            gid=g["id"]
            st2,t=call("GET",f"/v1/betaGroups/{gid}/betaTesters?limit=50")
            print(f"group {g['attributes'].get('name')} internal={g['attributes'].get('isInternalGroup')} allBuilds={g['attributes'].get('hasAccessToAllBuilds')} testers_http={st2} testers={[(x['attributes'].get('email'),x['attributes'].get('state'),x['attributes'].get('inviteType')) for x in t.get('data',[])]}",flush=True)
            if app==NEW_APP and g["attributes"].get("isInternalGroup"): group=g
    # team users + invitations
    st,r=call("GET","/v1/users?limit=50"); show("team users",st,{"data":[{"id":u["id"],**u["attributes"]} for u in r.get("data",[])]} if st==200 else r)
    st,r=call("GET","/v1/userInvitations?limit=50"); show("user invitations",st,r)
    # tester records
    q=urllib.parse.urlencode({"filter[email]":EMAIL})
    st,r=call("GET",f"/v1/betaTesters?{q}&include=apps,betaGroups")
    show("betaTesters by email (incl apps/groups)",st,r)
    tester_id=r["data"][0]["id"] if st==200 and r.get("data") else None
    st,r=call("GET",f"/v1/betaTesters?filter[apps]={NEW_APP}&limit=50")
    show("betaTesters for new app",st,r)
    # review detail / localizations / encryption
    st,r=call("GET",f"/v1/apps/{NEW_APP}/betaAppReviewDetail"); show("betaAppReviewDetail",st,r)
    st,r=call("GET",f"/v1/apps/{NEW_APP}/betaAppLocalizations?limit=10"); show("betaAppLocalizations",st,r)
    if build:
        st,r=call("GET",f"/v1/builds/{build['id']}/buildBetaDetail"); show("buildBetaDetail 0462",st,r)
        st,r=call("GET",f"/v1/builds/{build['id']}/appEncryptionDeclaration"); show("appEncryptionDeclaration",st,r)
    print("\n===== FIX ATTEMPTS =====",flush=True)
    if build and build["attributes"].get("usesNonExemptEncryption") is None:
        st,r=call("PATCH",f"/v1/builds/{build['id']}",{"data":{"type":"builds","id":build["id"],"attributes":{"usesNonExemptEncryption":False}}})
        show("PATCH usesNonExemptEncryption=false",st,r)
    else:
        print("usesNonExemptEncryption =", build["attributes"].get("usesNonExemptEncryption") if build else "no build",flush=True)
    if group:
        gid=group["id"]
        # attempt A: create betaTester with internal group relationship
        st,r=call("POST","/v1/betaTesters",{"data":{"type":"betaTesters","attributes":{"email":EMAIL,"firstName":"zukai","lastName":"Chen"},"relationships":{"betaGroups":{"data":[{"type":"betaGroups","id":gid}]}}}})
        show("POST betaTesters with internal group rel",st,r)
        if st in (200,201) and isinstance(r,dict) and r.get("data"): tester_id=r["data"]["id"]
        # attempt B: relationship add again (capture error detail)
        if tester_id:
            st,r=call("POST",f"/v1/betaGroups/{gid}/relationships/betaTesters",{"data":[{"type":"betaTesters","id":tester_id}]})
            show("POST group rel betaTesters (retry)",st,r)
        st,t=call("GET",f"/v1/betaGroups/{gid}/betaTesters?limit=50")
        print("group testers after fix:",[(x['attributes'].get('email'),x['attributes'].get('state')) for x in t.get('data',[])],flush=True)
    if tester_id:
        st,r=call("POST","/v1/betaTesterInvitations",{"data":{"type":"betaTesterInvitations","relationships":{"app":{"data":{"type":"apps","id":NEW_APP}},"betaTester":{"data":{"type":"betaTesters","id":tester_id}}}}})
        show("POST betaTesterInvitations (resend invite)",st,r)
    st,r=call("GET",f"/v1/betaTesters?filter[apps]={NEW_APP}&limit=50")
    show("betaTesters for new app AFTER",st,r)
if __name__=="__main__": main()
