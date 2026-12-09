import SwiftUI
import CoreLocation

/// Kâbe'ye doğru pusula açısı (kuzeyden saat yönünde, derece).
func kibleAcisi(_ enlem: Double, _ boylam: Double) -> Double {
    let f1 = enlem * .pi / 180
    let f2 = 21.4225 * .pi / 180
    let dl = (39.8262 - boylam) * .pi / 180
    let a = atan2(sin(dl) * cos(f2), cos(f1) * sin(f2) - sin(f1) * cos(f2) * cos(dl))
    return (a * 180 / .pi + 360).truncatingRemainder(dividingBy: 360)
}

/// Türkiye dışındaki yerlerin koordinatı ağdan bulunur ve saklanır.
enum Koordinat {
    static func kayitli(_ ilceId: String) -> (Double, Double)? {
        guard let s = Ayar.s.ud.string(forKey: "koor_\(ilceId)") else { return nil }
        let p = s.split(separator: ",").compactMap { Double($0) }
        return p.count == 2 ? (p[0], p[1]) : nil
    }

    static func bul(_ k: Konum, _ ulke: String) async -> (Double, Double)? {
        if let kayit = kayitli(k.ilceId) { return kayit }
        var adlar = [k.ilce]
        if k.sehir != k.ilce { adlar.append(k.sehir) }
        for ad in adlar {
            guard let kodlu = ad.addingPercentEncoding(withAllowedCharacters: .alphanumerics),
                  let veri = try? await httpGet("https://geocoding-api.open-meteo.com/v1/search?count=10&language=en&format=json&name=" + kodlu),
                  let j = (try? JSONSerialization.jsonObject(with: veri)) as? [String: Any],
                  let a = j["results"] as? [[String: Any]], !a.isEmpty else { continue }
            let sec = a.first { (($0["country"] as? String) ?? "").caseInsensitiveCompare(ulke) == .orderedSame } ?? a[0]
            guard let e = sec["latitude"] as? Double, let b = sec["longitude"] as? Double else { continue }
            Ayar.s.ud.set("\(e),\(b)", forKey: "koor_\(k.ilceId)")
            return (e, b)
        }
        return nil
    }
}

/// Pusula yönü (gerçek kuzeye göre; konum izni yoksa manyetik kuzeye göre).
final class Pusula: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published var yon: Double? = nil
    @Published var dogrulukDusuk = false
    let sensorVar = CLLocationManager.headingAvailable()
    private let yonetici = CLLocationManager()

    override init() {
        super.init()
        yonetici.delegate = self
        yonetici.headingFilter = 0.5
        yonetici.desiredAccuracy = kCLLocationAccuracyKilometer
    }

    func basla() {
        guard sensorVar else { return }
        yonetici.startUpdatingHeading()
        konumIste()
    }

    func dur() {
        yonetici.stopUpdatingHeading()
    }

    /// Gerçek kuzey için yaklaşık konum gerekir; izin varsa bir kez alınır.
    private func konumIste() {
        let d = yonetici.authorizationStatus
        if d == .authorizedWhenInUse || d == .authorizedAlways { yonetici.requestLocation() }
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) { konumIste() }
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {}
    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {}
    func locationManagerShouldDisplayHeadingCalibration(_ manager: CLLocationManager) -> Bool { true }

    func locationManager(_ manager: CLLocationManager, didUpdateHeading h: CLHeading) {
        let az = h.trueHeading >= 0 ? h.trueHeading : h.magneticHeading
        if let onceki = yon {
            let d = (az - onceki + 540).truncatingRemainder(dividingBy: 360) - 180
            yon = (onceki + d * 0.35 + 360).truncatingRemainder(dividingBy: 360)
        } else {
            yon = az
        }
        dogrulukDusuk = h.headingAccuracy < 0 || h.headingAccuracy > 25
    }
}

struct KibleEkrani: View {
    let konum: Konum
    @EnvironmentObject var ayar: Ayar
    @EnvironmentObject var gezinti: Gezinti
    @StateObject private var gps = GpsDurumu()
    @StateObject private var pusula = Pusula()
    @State private var gpsKonum: CLLocation? = nil
    @State private var agKonum: (Double, Double)? = nil

    private var disUlke: Bool { !ayar.trUlke }
    private var merkezAd: String { disUlke ? konum.ilce : konum.sehir }

    private var koordinat: (Double, Double) {
        if let g = gpsKonum { return (g.coordinate.latitude, g.coordinate.longitude) }
        if disUlke { return agKonum ?? (39.93, 32.86) }
        return Iller.koordinat(konum.sehir) ?? (39.93, 32.86)
    }

    var body: some View {
        let k = koordinat
        let kible = kibleAcisi(k.0, k.1)
        let az = pusula.yon ?? 0
        let fark = (kible - az + 540).truncatingRemainder(dividingBy: 360) - 180
        let hizali = pusula.sensorVar && pusula.yon != nil && abs(fark) < 3
        ScrollView {
            VStack(spacing: 0) {
                EkranBasligi(baslik: c("Kıble", "Qibla"),
                             alt: gpsKonum != nil ? c("GPS konumunuza göre", "Based on your GPS location")
                                                  : c("\(merkezAd) merkezine göre", "Based on the centre of \(merkezAd)"))
                Spacer().frame(height: 8)
                Ucgen().fill(hizali ? Yesil : Metin).frame(width: 22, height: 14)
                Spacer().frame(height: 6)
                KibleKadrani(kible: kible, az: az, hizali: hizali).frame(width: 300, height: 300)
                Spacer().frame(height: 20)
                Text(durumYazisi(fark, hizali)).font(yazi(20, .bold)).foregroundColor(hizali ? Yesil : Metin)
                    .multilineTextAlignment(.center)
                Spacer().frame(height: 6)
                Text(c("Kıble açısı: \(Int(kible.rounded()))° (kuzeyden saat yönünde)", "Qibla bearing: \(Int(kible.rounded()))° (clockwise from north)"))
                    .font(yazi(14)).foregroundColor(Soluk).multilineTextAlignment(.center)
                Spacer().frame(height: 14)
                gpsDugmesi
                GpsUyarilari(durum: gps)
                if let g = gpsKonum {
                    Text(String(format: c("Konum: %.4f, %.4f · ±%d m", "Location: %.4f, %.4f · ±%d m"),
                                g.coordinate.latitude, g.coordinate.longitude, Int(max(0, g.horizontalAccuracy).rounded())))
                        .font(yazi(13)).foregroundColor(Soluk).padding(.top, 6)
                    Button(c("\(merkezAd) merkezine dön", "Back to the centre of \(merkezAd)")) { gpsKonum = nil }
                        .font(yazi(15, .medium)).foregroundColor(Yesil).padding(.vertical, 8)
                }
                Spacer().frame(height: 12)
                Kart {
                    Text(pusula.sensorVar && pusula.dogrulukDusuk
                         ? c("Pusula doğruluğu düşük. Telefonu havada 8 çizerek hareket ettirip kalibre edin; metal eşyalardan ve mıknatıslı kılıflardan uzak tutun.", "Compass accuracy is low. Calibrate by moving the phone in a figure 8; keep it away from metal objects and magnetic cases.")
                         : c("Telefonu yere paralel tutun. Siyah Kâbe işareti üstteki oka geldiğinde kıbleye dönmüş olursunuz. Farklı bir yerdeyseniz yukarıdaki düğmeyle GPS konumunuza göre kesin açıyı bulun.", "Hold the phone flat. When the black Kaaba mark lines up with the arrow at the top, you are facing the qibla. If you are somewhere else, use the button above to get the exact bearing from your GPS location."))
                        .font(yazi(13)).foregroundColor(Soluk).padding(16)
                }
            }
            .padding(16)
        }
        .task(id: konum.ilceId) {
            agKonum = Koordinat.kayitli(konum.ilceId)
            if disUlke && agKonum == nil { agKonum = await Koordinat.bul(konum, ayar.ulkeAdEn) }
        }
        .onChange(of: gezinti.sekme) { s in
            if s == 1 { pusula.basla() } else { pusula.dur() }
        }
        .onAppear { if gezinti.sekme == 1 { pusula.basla() } }
    }

    private func durumYazisi(_ fark: Double, _ hizali: Bool) -> String {
        if !pusula.sensorVar { return c("Bu cihazda pusula sensörü bulunmuyor", "This device has no compass sensor") }
        if pusula.yon == nil { return c("Pusula bekleniyor…", "Waiting for compass…") }
        if hizali { return c("Kıble yönündesiniz", "You are facing the qibla") }
        let yonTr = fark > 0 ? "sağa" : "sola"
        let yonEn = fark > 0 ? "right" : "left"
        return c("Telefonu \(yonTr) çevirin", "Turn the phone \(yonEn)") + " · \(Int(abs(fark).rounded()))°"
    }

    private var gpsDugmesi: some View {
        Button {
            gps.bul { l in gpsKonum = l }
        } label: {
            HStack(spacing: 8) {
                if gps.ariyor {
                    ProgressView().tint(.white)
                    Text(c("Konumunuz bulunuyor…", "Finding your location…"))
                } else {
                    Image(systemName: "location.fill").font(.system(size: 15))
                    Text(gpsKonum == nil ? c("Bulunduğum yere göre kesin kıbleyi bul", "Find the exact qibla for where I am") : c("Konumu yenile", "Refresh location"))
                }
            }
            .font(yazi(15, .semibold)).foregroundColor(.white)
            .frame(maxWidth: .infinity).padding(.vertical, 12)
            .background(Yesil.opacity(gps.ariyor ? 0.6 : 1)).clipShape(Capsule())
        }
        .disabled(gps.ariyor)
    }
}

private struct Ucgen: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.midX, y: r.maxY))
        p.addLine(to: CGPoint(x: r.minX, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX, y: r.minY))
        p.closeSubpath()
        return p
    }
}

/// Dönen pusula kadranı ve Kâbe işareti.
private struct KibleKadrani: View {
    let kible: Double
    let az: Double
    let hizali: Bool

    var body: some View {
        let cizgi = Cizgi, metin = Metin, soluk = Soluk, yesil = Yesil
        ZStack {
            Circle().fill(hizali ? YesilAcik : KartRengi)
            ZStack {
                Canvas { ctx, boyut in
                    let m = CGPoint(x: boyut.width / 2, y: boyut.height / 2)
                    let yaricap = min(boyut.width, boyut.height) / 2
                    ctx.stroke(Path(ellipseIn: CGRect(x: m.x - yaricap + 1, y: m.y - yaricap + 1, width: (yaricap - 1) * 2, height: (yaricap - 1) * 2)),
                               with: .color(cizgi), lineWidth: 2)
                    for i in 0..<72 {
                        let buyuk = i % 6 == 0
                        var c2 = ctx
                        c2.translateBy(x: m.x, y: m.y)
                        c2.rotate(by: .degrees(Double(i) * 5))
                        c2.translateBy(x: -m.x, y: -m.y)
                        var yol = Path()
                        yol.move(to: CGPoint(x: m.x, y: 6))
                        yol.addLine(to: CGPoint(x: m.x, y: buyuk ? 18 : 12))
                        c2.stroke(yol, with: .color(buyuk ? metin : soluk.opacity(0.5)), style: StrokeStyle(lineWidth: buyuk ? 2 : 1, lineCap: .round))
                    }
                    // Kıble oku
                    var k = ctx
                    k.translateBy(x: m.x, y: m.y)
                    k.rotate(by: .degrees(kible))
                    k.translateBy(x: -m.x, y: -m.y)
                    var ok = Path()
                    ok.move(to: m)
                    ok.addLine(to: CGPoint(x: m.x, y: 62))
                    k.stroke(ok, with: .color(yesil), style: StrokeStyle(lineWidth: 5, lineCap: .round))
                    let kenar: CGFloat = 26
                    let kutu = CGRect(x: m.x - kenar / 2, y: 30, width: kenar, height: kenar)
                    let altin = Color(hex: 0xD4A937)
                    k.fill(Path(roundedRect: kutu, cornerRadius: 4), with: .color(Color(hex: 0x111111)))
                    k.stroke(Path(roundedRect: kutu, cornerRadius: 4), with: .color(altin), lineWidth: 1.5)
                    k.fill(Path(CGRect(x: kutu.minX, y: kutu.minY + kenar * 0.25, width: kenar, height: kenar * 0.14)), with: .color(altin))
                    ctx.fill(Path(ellipseIn: CGRect(x: m.x - 8, y: m.y - 8, width: 16, height: 16)), with: .color(yesil))
                    ctx.fill(Path(ellipseIn: CGRect(x: m.x - 3, y: m.y - 3, width: 6, height: 6)), with: .color(.white))
                }
                Text(c("K", "N")).font(yazi(18, .bold)).foregroundColor(Color(hex: 0xC0392B)).frame(maxHeight: .infinity, alignment: .top).padding(26)
                Text(c("D", "E")).font(yazi(16, .bold)).foregroundColor(soluk).frame(maxWidth: .infinity, alignment: .trailing).padding(26)
                Text(c("G", "S")).font(yazi(16, .bold)).foregroundColor(soluk).frame(maxHeight: .infinity, alignment: .bottom).padding(26)
                Text(c("B", "W")).font(yazi(16, .bold)).foregroundColor(soluk).frame(maxWidth: .infinity, alignment: .leading).padding(26)
            }
            .rotationEffect(.degrees(-az))
        }
        .accessibilityHidden(true)
    }
}
