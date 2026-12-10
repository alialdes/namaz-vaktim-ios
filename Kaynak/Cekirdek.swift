import Foundation
import SwiftUI

// ───────────────────────── Bölge, dil, ayarlar ─────────────────────────

let TR_ULKE = "2"

/// Uygulama dilleri: kod ve kendi dilindeki adı.
let DILLER: [(String, String)] = [("tr", "Türkçe"), ("en", "English"), ("ar", "العربية"), ("ru", "Русский"), ("de", "Deutsch")]

let TR_YEREL = Locale(identifier: "tr_TR")

struct Konum: Equatable {
    let sehirId: String
    let sehir: String
    let ilceId: String
    let ilce: String

    var baslik: String {
        ilce.compare(sehir, options: .caseInsensitive, locale: TR_YEREL) == .orderedSame ? sehir : "\(ilce), \(sehir)"
    }
}

struct Yer: Identifiable, Hashable {
    let id: String
    let ad: String
}

struct Ulke: Identifiable, Hashable {
    let id: String
    let adTr: String
    let adEn: String
    var ad: String { Ayar.s.dil == "tr" ? adTr : adEn }
}

/// Kalıcı ayarlar (UserDefaults). Görünümler `@EnvironmentObject` ile dinler.
final class Ayar: ObservableObject {
    static let s = Ayar()
    let ud = UserDefaults.standard

    @Published var dil: String { didSet { ud.set(dil, forKey: "dil"); Ceviri.yukle(dil) } }
    @Published var ulkeId: String { didSet { ud.set(ulkeId, forKey: "ulkeId") } }
    @Published var ulkeAdTr: String { didSet { ud.set(ulkeAdTr, forKey: "ulkeAdTr") } }
    @Published var ulkeAdEn: String { didSet { ud.set(ulkeAdEn, forKey: "ulkeAdEn") } }
    @Published var tema: Int { didSet { ud.set(tema, forKey: "tema") } }
    @Published var meal: String { didSet { ud.set(meal, forKey: "meal") } }
    @Published var konum: Konum?
    /// Herhangi bir ayar değişince artırılır; ekranların yenilenmesini sağlar.
    @Published var surum: Int = 0

    private init() {
        let cihaz = Locale.current.language.languageCode?.identifier ?? "en"
        let d = ud.string(forKey: "dil") ?? (DILLER.contains { $0.0 == cihaz } ? cihaz : "en")
        dil = d
        ulkeId = ud.string(forKey: "ulkeId") ?? TR_ULKE
        ulkeAdTr = ud.string(forKey: "ulkeAdTr") ?? "Türkiye"
        ulkeAdEn = ud.string(forKey: "ulkeAdEn") ?? "Türkiye"
        tema = ud.integer(forKey: "tema")
        meal = ud.string(forKey: "meal") ?? (MEAL_DILLERI[d] != nil ? d : "en")
        Ceviri.yukle(d)
        konum = konumOku()
    }

    var en: Bool { dil != "tr" }
    var trUlke: Bool { ulkeId == TR_ULKE }
    var ulkeAd: String { dil == "tr" ? ulkeAdTr : ulkeAdEn }
    private var onEk: String { trUlke ? "" : "u\(ulkeId)_" }

    /// Konum her ülke için ayrı saklanır.
    func konumOku() -> Konum? {
        let o = onEk
        guard let id = ud.string(forKey: o + "ilceId"), !id.isEmpty else { return nil }
        return Konum(sehirId: ud.string(forKey: o + "sehirId") ?? "", sehir: ud.string(forKey: o + "sehir") ?? "",
                     ilceId: id, ilce: ud.string(forKey: o + "ilce") ?? "")
    }

    func konumKaydet(_ k: Konum) {
        let o = onEk
        ud.set(k.sehirId, forKey: o + "sehirId"); ud.set(k.sehir, forKey: o + "sehir")
        ud.set(k.ilceId, forKey: o + "ilceId"); ud.set(k.ilce, forKey: o + "ilce")
        konum = k
    }

    func ulkeKaydet(_ u: Ulke) {
        ulkeAdTr = baslikYap(u.adTr); ulkeAdEn = baslikYapEn(u.adEn); ulkeId = u.id
        konum = konumOku()
    }

    // Genel anahtar-değer erişimi
    func sayi(_ anahtar: String, _ varsayilan: Int = 0) -> Int { ud.object(forKey: anahtar) == nil ? varsayilan : ud.integer(forKey: anahtar) }
    func sayiYaz(_ anahtar: String, _ deger: Int) { ud.set(deger, forKey: anahtar); surum += 1 }
    func yazi(_ anahtar: String) -> String? { ud.string(forKey: anahtar) }
    func yaziYaz(_ anahtar: String, _ deger: String?) { ud.set(deger, forKey: anahtar); surum += 1 }
    func mantik(_ anahtar: String, _ varsayilan: Bool = false) -> Bool { ud.object(forKey: anahtar) == nil ? varsayilan : ud.bool(forKey: anahtar) }
    func mantikYaz(_ anahtar: String, _ deger: Bool) { ud.set(deger, forKey: anahtar); surum += 1 }

    /// Vakit hatırlatıcısı (0…5) açık mı?
    func hatirlat(_ i: Int) -> Bool { ud.bool(forKey: "hatirlat\(i)") }
    func hatirlatAyarla(_ i: Int, _ acik: Bool) { ud.set(acik, forKey: "hatirlat\(i)"); surum += 1 }
}

// ───────────────────────── Çeviri ─────────────────────────

/// Arapça, Rusça ve Almanca çeviriler: Veri/dil_xx.txt içinde "İngilizce<TAB>çeviri" satırları.
/// İçinde değişken olan metinlerde {0}, {1}… yer tutucuları kullanılır.
enum Ceviri {
    private static var tam: [String: String] = [:]
    private static var kalip: [(NSRegularExpression, String)] = []
    private static var onbellek: [String: String] = [:]
    private static let kilit = NSLock()

    static func yukle(_ dil: String) {
        kilit.lock(); defer { kilit.unlock() }
        tam = [:]; kalip = []; onbellek = [:]
        if dil == "tr" || dil == "en" { return }
        guard let yol = Bundle.main.url(forResource: "dil_\(dil)", withExtension: "txt"),
              let metin = try? String(contentsOf: yol, encoding: .utf8) else { return }
        var kaliplar: [(String, NSRegularExpression, String)] = []
        for satir in metin.split(separator: "\n", omittingEmptySubsequences: true) {
            let p = satir.split(separator: "\t", omittingEmptySubsequences: false)
            if p.count < 2 || p[0].isEmpty || p[1].trimmingCharacters(in: .whitespaces).isEmpty { continue }
            let k = p[0].replacingOccurrences(of: "\\n", with: "\n")
            let d = p[1].replacingOccurrences(of: "\\n", with: "\n").replacingOccurrences(of: "\r", with: "")
            if k.range(of: "\\{\\d\\}", options: .regularExpression) == nil {
                tam[k] = d
            } else {
                // Sabit parçaları kaçışla, yer tutucuları yakalama grubuyla değiştir.
                var desen = ""
                var kalan = Substring(k)
                while let r = kalan.range(of: "\\{\\d\\}", options: .regularExpression) {
                    desen += NSRegularExpression.escapedPattern(for: String(kalan[kalan.startIndex..<r.lowerBound])) + "(.+?)"
                    kalan = kalan[r.upperBound...]
                }
                desen += NSRegularExpression.escapedPattern(for: String(kalan))
                if let re = try? NSRegularExpression(pattern: "^" + desen + "$", options: [.dotMatchesLineSeparators]) {
                    kaliplar.append((desen, re, d))
                }
            }
        }
        // Daha belirli (sabit metni uzun) kalıplar önce denenir.
        kalip = kaliplar.sorted { $0.0.count > $1.0.count }.map { ($0.1, $0.2) }
    }

    static func bul(_ en: String) -> String {
        kilit.lock(); defer { kilit.unlock() }
        if let t = tam[en] { return t }
        if let o = onbellek[en] { return o }
        var sonuc = en
        let ns = en as NSString
        for (re, d) in kalip {
            guard let m = re.firstMatch(in: en, options: [], range: NSRange(location: 0, length: ns.length)) else { continue }
            var s = d
            for i in 0..<(m.numberOfRanges - 1) {
                let r = m.range(at: i + 1)
                if r.location != NSNotFound { s = s.replacingOccurrences(of: "{\(i)}", with: ns.substring(with: r)) }
            }
            sonuc = s
            break
        }
        if onbellek.count > 3000 { onbellek = [:] }
        onbellek[en] = sonuc
        return sonuc
    }
}

/// Seçili dile göre metin.
func c(_ tr: String, _ en: String) -> String {
    switch Ayar.s.dil {
    case "tr": return tr
    case "en": return en
    default: return Ceviri.bul(en)
    }
}

func yerel() -> Locale { Ayar.s.dil == "tr" ? TR_YEREL : Locale(identifier: Ayar.s.dil) }

var VAKIT_ADLARI: [String] {
    switch Ayar.s.dil {
    case "ar": return ["الفجر", "الشروق", "الظهر", "العصر", "المغرب", "العشاء"]
    case "ru": return ["Фаджр", "Восход", "Зухр", "Аср", "Магриб", "Иша"]
    case "de": return ["Fadschr", "Sonnenaufgang", "Dhuhr", "Asr", "Maghrib", "Ischa"]
    case "en": return ["Fajr", "Sunrise", "Dhuhr", "Asr", "Maghrib", "Isha"]
    default: return ["İmsak", "Güneş", "Öğle", "İkindi", "Akşam", "Yatsı"]
    }
}

func kalanBaslik(_ ad: String) -> String { c("\(ad) vaktine kalan süre", "Time until \(ad)") }
func sureBaslik(_ ad: String) -> String { c("\(ad) Sûresi", "Surah \(ad)") }

let HICRI_AYLAR_TR = ["Muharrem", "Safer", "Rebiülevvel", "Rebiülahir", "Cemaziyelevvel", "Cemaziyelahir",
                      "Recep", "Şaban", "Ramazan", "Şevval", "Zilkade", "Zilhicce"]
let HICRI_AYLAR_EN = ["Muharram", "Safar", "Rabi' al-Awwal", "Rabi' al-Thani", "Jumada al-Ula", "Jumada al-Akhirah",
                      "Rajab", "Sha'ban", "Ramadan", "Shawwal", "Dhu al-Qi'dah", "Dhu al-Hijjah"]
private let HICRI_AYLAR_AR = ["محرم", "صفر", "ربيع الأول", "ربيع الآخر", "جمادى الأولى", "جمادى الآخرة",
                              "رجب", "شعبان", "رمضان", "شوال", "ذو القعدة", "ذو الحجة"]
private let HICRI_AYLAR_RU = ["Мухаррам", "Сафар", "Раби аль-авваль", "Раби ас-сани", "Джумада аль-уля", "Джумада ас-сани",
                              "Раджаб", "Шаабан", "Рамадан", "Шавваль", "Зуль-када", "Зуль-хиджа"]
private let HICRI_AYLAR_DE = ["Muharram", "Safar", "Rabi al-awwal", "Rabi ath-thani", "Dschumada al-ula", "Dschumada al-achira",
                              "Radschab", "Schaban", "Ramadan", "Schawwal", "Dhu l-Qada", "Dhu l-Hiddscha"]
var HICRI_AYLAR: [String] {
    switch Ayar.s.dil {
    case "tr": return HICRI_AYLAR_TR
    case "ar": return HICRI_AYLAR_AR
    case "ru": return HICRI_AYLAR_RU
    case "de": return HICRI_AYLAR_DE
    default: return HICRI_AYLAR_EN
    }
}

// ───────────────────────── Tarih yardımcıları ─────────────────────────

let TAKVIM: Calendar = {
    var t = Calendar(identifier: .gregorian)
    t.timeZone = TimeZone.current
    return t
}()

func gunBasi(_ d: Date = Date()) -> Date { TAKVIM.startOfDay(for: d) }
func gunEkle(_ d: Date, _ n: Int) -> Date { TAKVIM.date(byAdding: .day, value: n, to: d) ?? d }
func gunFarki(_ a: Date, _ b: Date) -> Int { TAKVIM.dateComponents([.day], from: gunBasi(a), to: gunBasi(b)).day ?? 0 }
func tarihYap(_ yil: Int, _ ay: Int, _ gun: Int) -> Date {
    TAKVIM.date(from: DateComponents(year: yil, month: ay, day: gun)) ?? Date()
}

/// "09 Aralık 2026 Çarşamba" / "Wednesday, 9 December 2026"
func tarihYazi(_ t: Date) -> String {
    let f = DateFormatter()
    f.locale = yerel()
    f.dateFormat = Ayar.s.en ? "EEEE, d MMMM yyyy" : "dd MMMM yyyy EEEE"
    return f.string(from: t)
}

func tarihBicim(_ t: Date, _ bicim: String) -> String {
    let f = DateFormatter()
    f.locale = yerel()
    f.dateFormat = bicim
    return f.string(from: t)
}

/// Gün içindeki dakikayı "HH:mm" yazar.
func saatYazi(_ dakika: Int) -> String { String(format: "%02d:%02d", dakika / 60 % 24, dakika % 60) }
func saatYazi(_ t: Date) -> String {
    let b = TAKVIM.dateComponents([.hour, .minute], from: t)
    return String(format: "%02d:%02d", b.hour ?? 0, b.minute ?? 0)
}

/// Saniyeyi "HH:mm:ss" geri sayım biçiminde yazar.
func sayacYazi(_ saniye: Int) -> String {
    let s = max(0, saniye)
    return String(format: "%02d:%02d:%02d", s / 3600, s % 3600 / 60, s % 60)
}

func baslikYap(_ s: String) -> String {
    s.lowercased(with: TR_YEREL).split(separator: " ").map { w in
        String(w.prefix(1)).uppercased(with: TR_YEREL) + w.dropFirst()
    }.joined(separator: " ")
}

func baslikYapEn(_ s: String) -> String {
    s.lowercased().split(separator: " ").map { w in String(w.prefix(1)).uppercased() + w.dropFirst() }.joined(separator: " ")
}

/// Türkçe harfleri ASCII karşılıklarına indirger (arama için).
func sadelestir(_ s: String) -> String {
    var sonuc = ""
    sonuc.reserveCapacity(s.count)
    for ch in s {
        switch ch {
        case "İ", "I", "ı", "î", "Î": sonuc.append("i")
        case "Ş", "ş": sonuc.append("s")
        case "Ğ", "ğ": sonuc.append("g")
        case "Ü", "ü", "û", "Û": sonuc.append("u")
        case "Ö", "ö": sonuc.append("o")
        case "Ç", "ç": sonuc.append("c")
        case "Â", "â": sonuc.append("a")
        case "´", "`", "‘", "’": sonuc.append("'")
        default: sonuc.append(contentsOf: String(ch).lowercased())
        }
    }
    return sonuc
}

// ───────────────────────── Vakit verisi ─────────────────────────

/// Bir günün altı vakti (İmsak, Güneş, Öğle, İkindi, Akşam, Yatsı); vakitler gün içindeki dakika olarak tutulur.
struct Gun: Identifiable {
    let tarih: Date
    let hicri: String
    let miladi: String
    let vakitler: [Int]
    let hicriKisa: String
    var id: Date { tarih }

    /// i. vaktin tam zamanı.
    func an(_ i: Int) -> Date {
        TAKVIM.date(bySettingHour: vakitler[i] / 60, minute: vakitler[i] % 60, second: 0, of: tarih) ?? tarih
    }
}

struct Durum {
    let bugun: Gun
    let simdiki: Int
    let siradaki: Int
    let siradakiZaman: Date
}

struct An {
    let vakit: Int
    let zaman: Date
}

func durumHesapla(_ gunler: [Gun], _ simdi: Date) -> Durum? {
    let bugunBasi = gunBasi(simdi)
    guard let bugun = gunler.first(where: { $0.tarih == bugunBasi }) else { return nil }
    if let i = (0..<6).first(where: { bugun.an($0) > simdi }) {
        return Durum(bugun: bugun, simdiki: i == 0 ? 5 : i - 1, siradaki: i, siradakiZaman: bugun.an(i))
    }
    let yarin = gunEkle(bugunBasi, 1)
    let yarinGun = gunler.first(where: { $0.tarih == yarin })
    let dakika = (yarinGun ?? bugun).vakitler[0]
    let zaman = TAKVIM.date(bySettingHour: dakika / 60, minute: dakika % 60, second: 0, of: yarin) ?? yarin
    return Durum(bugun: bugun, simdiki: 5, siradaki: 0, siradakiZaman: zaman)
}

/// Şu andan sonraki vakit anları (bugün ve sonraki günler).
func gelecekAnlar(_ gunler: [Gun], _ simdi: Date, gunSayisi: Int = 3) -> [An] {
    let bas = gunBasi(simdi)
    let son = gunEkle(bas, gunSayisi)
    return gunler.filter { $0.tarih >= bas && $0.tarih < son }
        .flatMap { g in (0..<6).map { An(vakit: $0, zaman: g.an($0)) } }
        .filter { $0.zaman > simdi }
        .sorted { $0.zaman < $1.zaman }
}

/// Günün hicri tarihi; "27.6.1448" kısa biçiminden seçili dile göre yazılır.
func hicriYazi(_ g: Gun) -> String {
    let p = g.hicriKisa.split(separator: ".").compactMap { Int($0.trimmingCharacters(in: .whitespaces)) }
    if p.count == 3, (1...12).contains(p[1]) { return "\(p[0]) \(HICRI_AYLAR[p[1] - 1]) \(p[2])" }
    return g.hicri
}

enum AgHatasi: Error { case durum(Int), bos }

func httpGet(_ adres: String) async throws -> Data {
    guard let url = URL(string: adres) else { throw AgHatasi.bos }
    var istek = URLRequest(url: url, timeoutInterval: 30)
    istek.setValue("application/json", forHTTPHeaderField: "Accept")
    istek.setValue("NamazVakitleri-iOS", forHTTPHeaderField: "User-Agent")
    let (veri, yanit) = try await URLSession.shared.data(for: istek)
    if let h = yanit as? HTTPURLResponse, h.statusCode != 200 { throw AgHatasi.durum(h.statusCode) }
    return veri
}

/// Diyanet İşleri Başkanlığı vakitleri. Veriler Diyanet'in takvimini sunan
/// ezanvakti.emushaf.net servisinden alınır ve cihazda saklanır (çevrimdışı çalışır).
enum VakitDeposu {
    static let api = "https://ezanvakti.emushaf.net"
    static var klasor: URL { FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0] }

    private static func onbellek(_ ad: String, _ adres: String) async throws -> Data {
        let f = klasor.appendingPathComponent(ad)
        if let d = try? Data(contentsOf: f), d.count > 2 { return d }
        let govde = try await httpGet(adres)
        guard (try? JSONSerialization.jsonObject(with: govde)) is [Any] else { throw AgHatasi.bos }
        try? govde.write(to: f)
        return govde
    }

    static func ulkeler() -> [Ulke] {
        guard let yol = Bundle.main.url(forResource: "ulkeler", withExtension: "txt"),
              let metin = try? String(contentsOf: yol, encoding: .utf8) else { return [] }
        return metin.split(separator: "\n").compactMap { satir in
            let p = satir.replacingOccurrences(of: "\r", with: "").split(separator: "|", omittingEmptySubsequences: false)
            if p.count < 3 { return nil }
            return Ulke(id: String(p[0]), adTr: baslikYap(String(p[1])), adEn: baslikYapEn(String(p[2])))
        }.sorted { $0.ad.compare($1.ad, locale: yerel()) == .orderedAscending }
    }

    static func sehirler() async throws -> [Yer] {
        let a = Ayar.s
        let d = try await onbellek("sehirler_\(a.ulkeId).json", "\(api)/sehirler/\(a.ulkeId)")
        return yerler(d, "SehirID", a.trUlke ? "SehirAdi" : "SehirAdiEn")
    }

    static func ilceler(_ sehirId: String) async throws -> [Yer] {
        let d = try await onbellek("ilceler_\(sehirId).json", "\(api)/ilceler/\(sehirId)")
        return yerler(d, "IlceID", Ayar.s.trUlke ? "IlceAdi" : "IlceAdiEn")
    }

    private static func yerler(_ json: Data, _ idAlan: String, _ adAlan: String) -> [Yer] {
        guard let a = (try? JSONSerialization.jsonObject(with: json)) as? [[String: Any]] else { return [] }
        let trUlke = Ayar.s.trUlke
        return a.compactMap { o in
            guard let id = o[idAlan].map({ "\($0)" }) else { return nil }
            var ad = (o[adAlan] as? String) ?? ""
            if ad.trimmingCharacters(in: .whitespaces).isEmpty {
                ad = (o[adAlan.hasSuffix("En") ? String(adAlan.dropLast(2)) : adAlan] as? String) ?? ""
            }
            return Yer(id: id, ad: trUlke ? baslikYap(ad) : baslikYapEn(ad))
        }.sorted { $0.ad.compare($1.ad, locale: TR_YEREL) == .orderedAscending }
    }

    static func kayitli(_ ilceId: String) -> [Gun] {
        guard let d = try? Data(contentsOf: klasor.appendingPathComponent("vakit_\(ilceId).json")) else { return [] }
        return coz(d)
    }

    /// Ağdan indirir ve kaydeder.
    static func indir(_ ilceId: String) async throws -> [Gun] {
        let govde = try await httpGet("\(api)/vakitler/\(ilceId)")
        let yeni = coz(govde)
        if yeni.isEmpty { throw AgHatasi.bos }
        try? govde.write(to: klasor.appendingPathComponent("vakit_\(ilceId).json"))
        return yeni
    }

    /// Bugünden itibaren kaç günlük veri var?
    static func kalanGun(_ gunler: [Gun]) -> Int {
        let b = gunBasi()
        return gunler.filter { $0.tarih >= b }.count
    }

    static func coz(_ json: Data) -> [Gun] {
        guard let a = (try? JSONSerialization.jsonObject(with: json)) as? [[String: Any]] else { return [] }
        return a.compactMap { o -> Gun? in
            guard let kisa = o["MiladiTarihKisa"] as? String else { return nil }
            let t = kisa.split(separator: ".").compactMap { Int($0) }
            if t.count != 3 { return nil }
            var vakitler: [Int] = []
            for k in ["Imsak", "Gunes", "Ogle", "Ikindi", "Aksam", "Yatsi"] {
                guard let s = o[k] as? String else { return nil }
                let p = s.trimmingCharacters(in: .whitespaces).split(separator: ":").compactMap { Int($0) }
                if p.count < 2 { return nil }
                vakitler.append(p[0] % 24 * 60 + p[1])
            }
            return Gun(tarih: tarihYap(t[2], t[1], t[0]), hicri: (o["HicriTarihUzun"] as? String) ?? "",
                       miladi: (o["MiladiTarihUzun"] as? String) ?? "", vakitler: vakitler,
                       hicriKisa: (o["HicriTarihKisa"] as? String) ?? "")
        }.sorted { $0.tarih < $1.tarih }
    }
}

/// İl merkezlerinin koordinatları (kıble açısı için).
enum Iller {
    private static let k: [String: (Double, Double)] = [
        "ADANA": (37.00, 35.32), "ADIYAMAN": (37.76, 38.28), "AFYONKARAHISAR": (38.76, 30.54),
        "AGRI": (39.72, 43.05), "AKSARAY": (38.37, 34.03), "AMASYA": (40.65, 35.83),
        "ANKARA": (39.93, 32.86), "ANTALYA": (36.89, 30.71), "ARDAHAN": (41.11, 42.70),
        "ARTVIN": (41.18, 41.82), "AYDIN": (37.85, 27.85), "BALIKESIR": (39.65, 27.88),
        "BARTIN": (41.64, 32.34), "BATMAN": (37.88, 41.13), "BAYBURT": (40.26, 40.23),
        "BILECIK": (40.14, 29.98), "BINGOL": (38.88, 40.50), "BITLIS": (38.40, 42.11),
        "BOLU": (40.74, 31.61), "BURDUR": (37.72, 30.29), "BURSA": (40.19, 29.06),
        "CANAKKALE": (40.15, 26.41), "CANKIRI": (40.60, 33.62), "CORUM": (40.55, 34.95),
        "DENIZLI": (37.78, 29.09), "DIYARBAKIR": (37.91, 40.24), "DUZCE": (40.84, 31.16),
        "EDIRNE": (41.68, 26.56), "ELAZIG": (38.68, 39.22), "ERZINCAN": (39.75, 39.49),
        "ERZURUM": (39.90, 41.27), "ESKISEHIR": (39.78, 30.52), "GAZIANTEP": (37.07, 37.38),
        "GIRESUN": (40.91, 38.39), "GUMUSHANE": (40.46, 39.48), "HAKKARI": (37.58, 43.74),
        "HATAY": (36.20, 36.16), "IGDIR": (39.92, 44.05), "ISPARTA": (37.76, 30.55),
        "ISTANBUL": (41.01, 28.98), "IZMIR": (38.42, 27.14), "KAHRAMANMARAS": (37.58, 36.93),
        "KARABUK": (41.20, 32.63), "KARAMAN": (37.18, 33.22), "KARS": (40.60, 43.10),
        "KASTAMONU": (41.38, 33.78), "KAYSERI": (38.73, 35.48), "KILIS": (36.72, 37.12),
        "KIRIKKALE": (39.85, 33.51), "KIRKLARELI": (41.73, 27.22), "KIRSEHIR": (39.15, 34.16),
        "KOCAELI": (40.77, 29.92), "KONYA": (37.87, 32.48), "KUTAHYA": (39.42, 29.98),
        "MALATYA": (38.35, 38.31), "MANISA": (38.61, 27.43), "MARDIN": (37.31, 40.74),
        "MERSIN": (36.80, 34.63), "MUGLA": (37.22, 28.36), "MUS": (38.73, 41.49),
        "NEVSEHIR": (38.62, 34.71), "NIGDE": (37.97, 34.68), "ORDU": (40.98, 37.88),
        "OSMANIYE": (37.07, 36.25), "RIZE": (41.02, 40.52), "SAKARYA": (40.76, 30.40),
        "SAMSUN": (41.29, 36.33), "SANLIURFA": (37.16, 38.80), "SIIRT": (37.93, 41.94),
        "SINOP": (42.03, 35.15), "SIRNAK": (37.52, 42.46), "SIVAS": (39.75, 37.02),
        "TEKIRDAG": (40.98, 27.51), "TOKAT": (40.31, 36.55), "TRABZON": (41.00, 39.72),
        "TUNCELI": (39.11, 39.55), "USAK": (38.68, 29.41), "VAN": (38.49, 43.38),
        "YALOVA": (40.65, 29.27), "YOZGAT": (39.82, 34.81), "ZONGULDAK": (41.45, 31.79)
    ]

    /// İl merkezinin (enlem, boylam) değeri; bulunamazsa nil.
    static func koordinat(_ sehir: String) -> (Double, Double)? { k[sadelestir(sehir).uppercased()] }
}

// ───────────────────────── Mealler ─────────────────────────

/// Yazılı meal: kod, tam ad, kısa ad, quran-api sürüm adı, veritabanı dosyası.
struct MealBilgi: Identifiable {
    let kod: String
    let ad: String
    let kisa: String
    let surum: String
    let dosya: String
    var id: String { kod }
}

let MEALLER = [
    MealBilgi(kod: "tr", ad: "Diyanet Vakfı", kisa: "Diyanet Vakfı", surum: "tur-diyanetvakfi", dosya: "meal_tdv.json"),
    MealBilgi(kod: "en", ad: "Saheeh International", kisa: "Saheeh Intl.", surum: "eng-ummmuhammad", dosya: "meal_en.json"),
    MealBilgi(kod: "de", ad: "Bubenheim & Elyas", kisa: "Bubenheim", surum: "deu-frankbubenheima", dosya: "meal_de.json"),
    MealBilgi(kod: "ru", ad: "Эльмир Кулиев", kisa: "Кулиев", surum: "rus-elmirkuliev", dosya: "meal_ru.json"),
    MealBilgi(kod: "ar", ad: "التفسير الميسر", kisa: "الميسر", surum: "ara-kingfahadquranc", dosya: "meal_ar.json")
]

/// Meal dilinin kendi dilindeki adı.
let MEAL_DILLERI = ["tr": "Türkçe", "en": "English", "de": "Deutsch", "ru": "Русский", "ar": "العربية"]

func mealBilgi(_ kod: String) -> MealBilgi { MEALLER.first { $0.kod == kod } ?? MEALLER[0] }

/// Ayet sesi okuyucuları: everyayah.com klasörü ve görünen ad.
let OKUYUCULAR: [(String, String)] = [
    ("Alafasy_64kbps", "Mishary Alafasy"),
    ("Abdul_Basit_Murattal_64kbps", "Abdul Basit (Murattal)"),
    ("Abdul_Basit_Mujawwad_128kbps", "Abdul Basit (Mujawwad)"),
    ("Husary_64kbps", "Mahmoud Al-Husary"),
    ("Minshawy_Murattal_128kbps", "Al-Minshawi"),
    ("Abdurrahmaan_As-Sudais_64kbps", "Abdurrahman As-Sudais"),
    ("Saood_ash-Shuraym_64kbps", "Saud Ash-Shuraym"),
    ("MaherAlMuaiqly128kbps", "Maher Al-Muaiqly"),
    ("Ghamadi_40kbps", "Saad Al-Ghamdi")
]

let MUSHAF_SAYFA = 604
