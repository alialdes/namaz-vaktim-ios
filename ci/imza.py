"""App Store dağıtım imzası için geçici sertifika ve profilleri hazırlar ya da temizler.

Kullanım:
  imza.py hazirla <csr.pem> <cikti klasoru> <ad eki>   -> sertifika.cer, uygulama/widget profilleri, kimlikler.json
  imza.py temizle <cikti klasoru>                      -> oluşturulan profilleri ve sertifikayı siler

Yüklenen derleme App Store tarafından yeniden imzalandığı için sertifikanın silinmesi onu etkilemez.
"""
import base64, json, os, sys, time, urllib.error, urllib.request
import jwt

TABAN = "https://api.appstoreconnect.apple.com/v1"
PAKETLER = {"uygulama": "com.huzur.namazvakitleri", "widget": "com.huzur.namazvakitleri.widget"}


def belirtec():
    simdi = int(time.time())
    return jwt.encode(
        {"iss": os.environ["ASC_ISSUER_ID"], "iat": simdi, "exp": simdi + 600, "aud": "appstoreconnect-v1"},
        os.environ["ASC_KEY_P8"], algorithm="ES256", headers={"kid": os.environ["ASC_KEY_ID"]},
    )


def istek(yontem, yol, govde=None, hataDurdur=True):
    r = urllib.request.Request(TABAN + yol, method=yontem, data=json.dumps(govde).encode() if govde else None,
                               headers={"Authorization": "Bearer " + belirtec(), "Content-Type": "application/json"})
    try:
        with urllib.request.urlopen(r, timeout=90) as y:
            veri = y.read()
            return json.loads(veri) if veri else {}
    except urllib.error.HTTPError as h:
        print("Apple yaniti:", yontem, yol.split("?")[0], h.code, h.read().decode()[:700])
        if hataDurdur:
            sys.exit(1)
        return None


def hazirla(csrYolu, klasor, ek):
    os.makedirs(klasor, exist_ok=True)
    kimlikler = {"sertifika": None, "profiller": []}
    kayit = os.path.join(klasor, "kimlikler.json")

    def kaydet():
        with open(kayit, "w") as f:
            json.dump(kimlikler, f)

    csr = open(csrYolu).read()
    s = istek("POST", "/certificates", {"data": {"type": "certificates", "attributes": {"csrContent": csr, "certificateType": "DISTRIBUTION"}}})
    kimlikler["sertifika"] = s["data"]["id"]
    kaydet()
    with open(os.path.join(klasor, "sertifika.cer"), "wb") as f:
        f.write(base64.b64decode(s["data"]["attributes"]["certificateContent"]))

    for ad, paket in PAKETLER.items():
        liste = istek("GET", "/bundleIds?limit=200&filter%5Bidentifier%5D=" + paket)
        uyan = [b for b in liste["data"] if b["attributes"]["identifier"] == paket]
        if not uyan:
            print("Paket kimligi bulunamadi:", paket)
            sys.exit(1)
        profilAdi = "NamazVaktim %s %s" % (ad, ek)
        p = istek("POST", "/profiles", {"data": {
            "type": "profiles",
            "attributes": {"name": profilAdi, "profileType": "IOS_APP_STORE"},
            "relationships": {
                "bundleId": {"data": {"type": "bundleIds", "id": uyan[0]["id"]}},
                "certificates": {"data": [{"type": "certificates", "id": kimlikler["sertifika"]}]},
            }}})
        kimlikler["profiller"].append(p["data"]["id"])
        kaydet()
        with open(os.path.join(klasor, ad + ".mobileprovision"), "wb") as f:
            f.write(base64.b64decode(p["data"]["attributes"]["profileContent"]))
        with open(os.path.join(klasor, ad + ".uuid"), "w") as f:
            f.write(p["data"]["attributes"]["uuid"])
        with open(os.path.join(klasor, ad + ".ad"), "w") as f:
            f.write(profilAdi)
    print("Imza dosyalari hazir")


def temizle(klasor):
    kayit = os.path.join(klasor, "kimlikler.json")
    if not os.path.exists(kayit):
        return
    kimlikler = json.load(open(kayit))
    for p in kimlikler.get("profiller", []):
        istek("DELETE", "/profiles/" + p, hataDurdur=False)
    if kimlikler.get("sertifika"):
        istek("DELETE", "/certificates/" + kimlikler["sertifika"], hataDurdur=False)
    print("Gecici imza dosyalari silindi")


if __name__ == "__main__":
    if sys.argv[1] == "hazirla":
        hazirla(sys.argv[2], sys.argv[3], sys.argv[4])
    else:
        temizle(sys.argv[2])
