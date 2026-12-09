"""Telefonu (UDID) geliştirici hesabına kaydeder; zaten kayıtlıysa bir şey yapmaz."""
import json, os, sys, time, urllib.error, urllib.parse, urllib.request
import jwt

simdi = int(time.time())
belirtec = jwt.encode(
    {"iss": os.environ["ASC_ISSUER_ID"], "iat": simdi, "exp": simdi + 900, "aud": "appstoreconnect-v1"},
    os.environ["ASC_KEY_P8"], algorithm="ES256", headers={"kid": os.environ["ASC_KEY_ID"]},
)
udid = os.environ["CIHAZ_UDID"].strip()
taban = "https://api.appstoreconnect.apple.com/v1/devices"


def istek(adres, govde=None):
    r = urllib.request.Request(adres, data=json.dumps(govde).encode() if govde else None,
                               headers={"Authorization": "Bearer " + belirtec, "Content-Type": "application/json"})
    try:
        return json.load(urllib.request.urlopen(r, timeout=60))
    except urllib.error.HTTPError as h:
        print("Apple yaniti:", h.code, h.read().decode()[:600])
        sys.exit(1)


var = istek(taban + "?" + urllib.parse.urlencode({"filter[udid]": udid}))
if var.get("data"):
    print("Cihaz zaten kayitli")
else:
    istek(taban, {"data": {"type": "devices", "attributes": {"name": "Namaz Vaktim iPhone", "platform": "IOS", "udid": udid}}})
    print("Cihaz kaydedildi")
