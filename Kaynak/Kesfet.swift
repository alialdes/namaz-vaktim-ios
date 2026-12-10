import SwiftUI
import UIKit
import CoreLocation
import UniformTypeIdentifiers

// ───────────────────────── Keşfet menüsü ─────────────────────────

/// Keşfet alt sayfalarının üst çubuğu (geri düğmesi ve başlık).
struct KesfetBasligi: View {
    let baslik: String
    var alt: String? = nil
    let onGeri: () -> Void

    var body: some View {
        GeriBasligi(baslik: baslik, alt: alt, onGeri: onGeri)
            .padding(.leading, 4).padding(.trailing, 12).padding(.top, 8).padding(.bottom, 6)
    }
}

private struct KesfetOge {
    let hedef: Int
    let ikon: String
    let ad: String
    let alt: String
}

/// Varsayılan menü sırası (alt sayfa numaraları).
private let KESFET_HEPSI: [Int] = [1, 3, 2, 4, 8, 11, 9, 10, 5, 6, 7]

private func kesfetOgesi(_ hedef: Int) -> KesfetOge {
    switch hedef {
    case 1:
        return KesfetOge(hedef: 1, ikon: "mappin.and.ellipse", ad: c("Yakındaki camiler", "Nearby mosques"),
                         alt: c("Konumunuza en yakın camiler ve yol tarifi", "Mosques closest to you, with directions"))
    case 3:
        return KesfetOge(hedef: 3, ikon: "calendar", ad: c("Hicri takvim", "Hijri calendar"),
                         alt: c("Hicri aylar ve yaklaşan dini günler", "Hijri months and upcoming religious days"))
    case 2:
        return KesfetOge(hedef: 2, ikon: "radio", ad: c("Kur'an radyoları", "Qur'an radio"),
                         alt: c("Kur'an tilaveti ve dini yayın yapan canlı radyolar", "Live stations with Qur'an recitation and Islamic programmes"))
    case 4:
        return KesfetOge(hedef: 4, ikon: "headphones", ad: c("Sesli meal", "Audio translation"),
                         alt: c("Hamdi Döndüren · sure sure dinle veya indir", "Ibrahim Walk · Saheeh International, surah by surah"))
    case 8:
        return KesfetOge(hedef: 8, ikon: "book", ad: c("Dualar ve Zikirler", "Duas and Dhikr"),
                         alt: c("Hısnul Müslim · sabah–akşam zikirleri ve günlük dualar", "Hisnul Muslim · morning–evening adhkar and daily duas"))
    case 9:
        return KesfetOge(hedef: 9, ikon: "book", ad: c("Hatim takibi", "Khatm tracker"),
                         alt: c("Birden çok hatmi aynı anda takip edin", "Track several khatms at the same time"))
    case 10:
        return KesfetOge(hedef: 10, ikon: "checklist", ad: c("Kaza takibi", "Qada tracker"),
                         alt: c("Kaza namazlarını ve oruçları sayın", "Count the prayers and fasts you are making up"))
    case 11:
        return KesfetOge(hedef: 11, ikon: "sparkles", ad: c("Esmaü'l-Hüsna", "Asma ul-Husna"),
                         alt: c("Allah'ın 99 güzel ismi ve anlamları", "The 99 beautiful names of Allah and their meanings"))
    case 5:
        return KesfetOge(hedef: 5, ikon: "circle.grid.3x3", ad: c("Zikirmatik", "Dhikr counter"),
                         alt: c("Tesbih sayacı, hedef ve titreşim", "Tasbih counter with targets and vibration"))
    case 6:
        return KesfetOge(hedef: 6, ikon: "moon", ad: c("Ramazan", "Ramadan"),
                         alt: c("İftar ve sahur sayacı, imsakiye, oruç takibi", "Iftar and suhoor countdown, timetable, fasting tracker"))
    default:
        return KesfetOge(hedef: 7, ikon: "calendar", ad: c("Aylık vakit çizelgesi", "Monthly timetable"),
                         alt: c("Önümüzdeki günlerin tüm vakitleri, paylaşılabilir", "All times for the coming days, shareable"))
    }
}

/// Kayıtlı menü sırası; kayıtta olmayan yeni öğeler sona eklenir.
private func kesfetSirasiOku() -> [Int] {
    var kayitli: [Int] = []
    let ham = Ayar.s.ud.string(forKey: "kesfetSira") ?? ""
    for p in ham.split(separator: ",") {
        if let n = Int(p), KESFET_HEPSI.contains(n), !kayitli.contains(n) { kayitli.append(n) }
    }
    return kayitli + KESFET_HEPSI.filter { !kayitli.contains($0) }
}

/// Menü satırlarının basılı tutup sürükleyerek sıralanması.
private struct KesfetBirakici: DropDelegate {
    let hedef: Int
    @Binding var sira: [Int]
    @Binding var suruklenen: Int?

    func dropEntered(info: DropInfo) {
        guard let s = suruklenen, s != hedef,
              let a = sira.firstIndex(of: s), let b = sira.firstIndex(of: hedef) else { return }
        withAnimation(.easeInOut(duration: 0.2)) {
            sira.move(fromOffsets: IndexSet(integer: a), toOffset: b > a ? b + 1 : b)
        }
        Ayar.s.ud.set(sira.map { String($0) }.joined(separator: ","), forKey: "kesfetSira")
    }

    func dropUpdated(info: DropInfo) -> DropProposal? {
        DropProposal(operation: .move)
    }

    func performDrop(info: DropInfo) -> Bool {
        suruklenen = nil
        return true
    }
}

struct KesfetEkrani: View {
    let konum: Konum
    @EnvironmentObject var ayar: Ayar
    @State private var sayfa = Ayar.s.sayi("testKesfet", 0)
    @State private var sira: [Int] = kesfetSirasiOku()
    @State private var suruklenen: Int? = nil

    init(konum: Konum) {
        self.konum = konum
    }

    private func geri() { sayfa = 0 }

    var body: some View {
        Group {
            switch sayfa {
            case 1: CamilerEkrani(onGeri: geri)
            case 2: RadyoEkrani(onGeri: geri)
            case 3: HicriTakvimEkrani(konum: konum, onGeri: geri)
            case 4: SesliMealEkrani(onGeri: geri)
            case 5: ZikirmatikEkrani(onGeri: geri)
            case 6: RamazanEkrani(konum: konum, onGeri: geri)
            case 7: CizelgeEkrani(konum: konum, onGeri: geri)
            case 8: DualarEkrani(onGeri: geri)
            case 9: HatimEkrani(onGeri: geri)
            case 10: KazaEkrani(onGeri: geri)
            case 11: EsmaEkrani(onGeri: geri)
            default: menu
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }

    private var menu: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                EkranBasligi(baslik: c("Keşfet", "Explore"))
                Text(c("Sıralamak için bir satıra basılı tutup sürükleyin.", "Press and hold a row, then drag to reorder."))
                    .font(yazi(12)).foregroundColor(Soluk)
                    .padding(.leading, 4).padding(.bottom, 8)
                Kart {
                    ForEach(sira, id: \.self) { kimlik in
                        satir(kesfetOgesi(kimlik), sonMu: kimlik == sira.last)
                    }
                }
            }
            .padding(16)
        }
    }

    private func satir(_ o: KesfetOge, sonMu: Bool) -> some View {
        HStack(spacing: 0) {
            Image(systemName: o.ikon).font(.system(size: 20)).foregroundColor(Yesil)
                .frame(width: 44, height: 44)
                .background(IkonZemin)
                .clipShape(Circle())
            VStack(alignment: .leading, spacing: 1) {
                Text(o.ad).font(yazi(17, .medium)).foregroundColor(Metin)
                Text(o.alt).font(yazi(13)).foregroundColor(Soluk).multilineTextAlignment(.leading)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.leading, 14)
            Image(systemName: "chevron.right").font(.system(size: 14, weight: .semibold)).foregroundColor(Soluk)
                .padding(.leading, 6)
        }
        .padding(16)
        .background(KartRengi)
        .overlay(alignment: .bottom) {
            if !sonMu { Ayirici() }
        }
        .contentShape(Rectangle())
        .onTapGesture { sayfa = o.hedef }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
        .onDrag {
            suruklenen = o.hedef
            return NSItemProvider(object: String(o.hedef) as NSString)
        }
        .onDrop(of: [UTType.text], delegate: KesfetBirakici(hedef: o.hedef, sira: $sira, suruklenen: $suruklenen))
    }
}

// ───────────────────────── Yakındaki camiler ─────────────────────────

private struct Cami: Identifiable {
    let id: Int
    let ad: String
    let enlem: Double
    let boylam: Double
    /// Metre.
    let uzaklik: Double
}

private enum CamiHatasi: Error { case ulasilamadi }

private func overpassGonder(_ istek: URLRequest) async throws -> Data {
    let (veri, yanit) = try await URLSession.shared.data(for: istek)
    if let h = yanit as? HTTPURLResponse, h.statusCode != 200 { throw AgHatasi.durum(h.statusCode) }
    return veri
}

private func overpassSor(_ sunucu: String, _ govde: Data, _ enlem: Double, _ boylam: Double) async throws -> [Cami] {
    guard let url = URL(string: sunucu) else { throw AgHatasi.bos }
    var hazirlik = URLRequest(url: url, timeoutInterval: 25)
    hazirlik.httpMethod = "POST"
    hazirlik.httpBody = govde
    hazirlik.setValue("application/x-www-form-urlencoded; charset=UTF-8", forHTTPHeaderField: "Content-Type")
    hazirlik.setValue("NamazVakitleri-iOS", forHTTPHeaderField: "User-Agent")
    let istek = hazirlik
    let veri: Data
    do {
        veri = try await overpassGonder(istek)
    } catch {
        // Sunucu doluysa bir kez daha dene.
        try await Task.sleep(nanoseconds: 4_000_000_000)
        veri = try await overpassGonder(istek)
    }
    guard let kok = (try? JSONSerialization.jsonObject(with: veri)) as? [String: Any],
          let ogeler = kok["elements"] as? [[String: Any]] else { throw AgHatasi.bos }
    let ben = CLLocation(latitude: enlem, longitude: boylam)
    let adsiz = c("Cami / Mescit", "Mosque / Prayer room")
    var l: [Cami] = []
    for o in ogeler {
        let merkez = o["center"] as? [String: Any]
        let laHam: Double? = (o["lat"] as? Double) ?? (merkez?["lat"] as? Double)
        let loHam: Double? = (o["lon"] as? Double) ?? (merkez?["lon"] as? Double)
        guard let la = laHam, let lo = loHam else { continue }
        let etiketler = o["tags"] as? [String: Any]
        var ad = (etiketler?["name"] as? String) ?? ""
        if ad.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { ad = adsiz }
        let uzaklik = ben.distance(from: CLLocation(latitude: la, longitude: lo))
        l.append(Cami(id: l.count, ad: ad, enlem: la, boylam: lo, uzaklik: uzaklik))
    }
    return l
}

/// Önce 3 km, bulunamazsa 10 km içinde arar. Sunucular aynı anda sorgulanır; ilk geçerli yanıt kullanılır.
private func camileriGetir(_ enlem: Double, _ boylam: Double) async throws -> [Cami] {
    let sunucular: [String] = [
        "https://overpass-api.de/api/interpreter",
        "https://maps.mail.ru/osm/tools/overpass/api/interpreter",
        "https://overpass.private.coffee/api/interpreter"
    ]
    var izinli = CharacterSet.alphanumerics
    izinli.insert(charactersIn: "-_.*")
    let kmler: [Double] = [3.0, 10.0]
    for km in kmler {
        let dEnlem: Double = km / 111.0
        let kosinus: Double = max(0.2, cos(enlem * Double.pi / 180))
        let dBoylam: Double = km / (111.0 * kosinus)
        let kutu = String(format: "%.5f,%.5f,%.5f,%.5f", enlem - dEnlem, boylam - dBoylam, enlem + dEnlem, boylam + dBoylam)
        let sorgu = "[out:json][timeout:20];nwr[\"amenity\"=\"place_of_worship\"][\"religion\"=\"muslim\"](\(kutu));out center 300;"
        let kodlu = sorgu.addingPercentEncoding(withAllowedCharacters: izinli) ?? ""
        let govde = Data(("data=" + kodlu).utf8)
        let liste: [Cami] = try await withThrowingTaskGroup(of: [Cami].self) { grup -> [Cami] in
            for s in sunucular {
                grup.addTask { try await overpassSor(s, govde, enlem, boylam) }
            }
            var sonuc: [Cami]? = nil
            while let r = await grup.nextResult() {
                if case .success(let gelen) = r {
                    sonuc = gelen
                    break
                }
            }
            grup.cancelAll()
            guard let bulunan = sonuc else { throw CamiHatasi.ulasilamadi }
            return bulunan
        }
        if !liste.isEmpty {
            return Array(liste.sorted { $0.uzaklik < $1.uzaklik }.prefix(40))
        }
    }
    return []
}

private func haritadaCamiAra() {
    let kelime = c("cami", "mosque").addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? "mosque"
    if let u = URL(string: "https://maps.apple.com/?q=" + kelime) { UIApplication.shared.open(u) }
}

private func yolTarifiAc(_ cami: Cami) {
    if let u = URL(string: "https://maps.apple.com/?daddr=\(cami.enlem),\(cami.boylam)&dirflg=w") {
        UIApplication.shared.open(u)
    }
}

struct CamilerEkrani: View {
    let onGeri: () -> Void
    @EnvironmentObject var ayar: Ayar
    @StateObject private var gps = GpsDurumu()
    @State private var camiler: [Cami]? = nil
    @State private var yukleniyor = false
    @State private var agHatasi = false

    init(onGeri: @escaping () -> Void) {
        self.onGeri = onGeri
    }

    private var mesgul: Bool { gps.ariyor || yukleniyor }

    private func bul() {
        gps.bul { l in
            let enlem = l.coordinate.latitude
            let boylam = l.coordinate.longitude
            Task { @MainActor in
                yukleniyor = true
                agHatasi = false
                do {
                    camiler = try await camileriGetir(enlem, boylam)
                } catch {
                    agHatasi = true
                }
                yukleniyor = false
            }
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            KesfetBasligi(baslik: c("Yakındaki camiler", "Nearby mosques"),
                          alt: c("Dokununca Apple Haritalar'da yol tarifi açılır", "Tap to open directions in Apple Maps"), onGeri: onGeri)
            VStack(alignment: .leading, spacing: 0) {
                araDugmesi
                Button { haritadaCamiAra() } label: {
                    Text(c("Camileri Apple Haritalar'da göster", "Show mosques in Apple Maps"))
                        .font(yazi(14, .medium)).foregroundColor(Yesil)
                        .frame(maxWidth: .infinity).padding(.vertical, 12)
                }
                GpsUyarilari(durum: gps)
                if agHatasi {
                    Text(c("Cami listesi şu an alınamadı. Tekrar deneyin ya da camileri Apple Haritalar'da gösterin.",
                           "The mosque list could not be loaded right now. Try again or show mosques in Apple Maps."))
                        .font(yazi(13)).foregroundColor(Color(hex: 0xC0392B)).padding(.top, 8)
                }
                if mesgul {
                    HStack(spacing: 12) {
                        ProgressView().tint(Yesil)
                        Text(gps.ariyor ? c("Konumunuz bulunuyor…", "Finding your location…") : c("Camiler aranıyor…", "Searching for mosques…"))
                            .font(yazi(15)).foregroundColor(Soluk)
                    }
                    .padding(.top, 20)
                }
                if let l = camiler, !mesgul {
                    sonuclar(l)
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 16)
        }
    }

    private var araDugmesi: some View {
        Button(action: bul) {
            HStack(spacing: 8) {
                Image(systemName: "location.fill").font(.system(size: 15))
                Text(camiler == nil ? c("Yakınımdaki camileri bul", "Find mosques near me") : c("Yeniden ara", "Search again"))
                    .font(yazi(15, .semibold))
            }
            .foregroundColor(.white)
            .frame(maxWidth: .infinity).padding(.vertical, 12)
            .background(Yesil.opacity(mesgul ? 0.5 : 1))
            .clipShape(Capsule())
        }
        .buttonStyle(.plain)
        .disabled(mesgul)
    }

    private func uzaklikYazisi(_ m: Double) -> String {
        if m < 1000 { return "\(Int(m)) m" }
        return String(format: "%.1f km", locale: TR_YEREL, m / 1000)
    }

    private func sonuclar(_ l: [Cami]) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Spacer().frame(height: 12)
            if l.isEmpty {
                Text(c("10 km içinde kayıtlı cami bulunamadı.", "No mosque found within 10 km.")).font(yazi(15)).foregroundColor(Soluk)
            }
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 8) {
                    ForEach(l) { cami in
                        camiSatiri(cami)
                    }
                    Text(c("Veriler: OpenStreetMap katkıcıları", "Data: OpenStreetMap contributors"))
                        .font(yazi(11)).foregroundColor(Soluk).padding(.vertical, 8)
                }
            }
        }
    }

    private func camiSatiri(_ cami: Cami) -> some View {
        Button { yolTarifiAc(cami) } label: {
            Kart {
                HStack(spacing: 12) {
                    Image(systemName: "mappin.and.ellipse").font(.system(size: 20)).foregroundColor(Yesil)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(cami.ad).font(yazi(16, .medium)).foregroundColor(Metin).multilineTextAlignment(.leading)
                        Text(uzaklikYazisi(cami.uzaklik)).font(yazi(13)).foregroundColor(Soluk)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    Text(c("Yol tarifi", "Directions")).font(yazi(14, .bold)).foregroundColor(Yesil)
                }
                .padding(14)
            }
        }
        .buttonStyle(.plain)
    }
}

// ───────────────────────── Radyo ve sesli meal ─────────────────────────

/// Sure sure sesli meal kayıtlarının indirme durumu; ekran kapansa da indirme sürer.
final class HdIndir: NSObject, ObservableObject, URLSessionDownloadDelegate {
    static let s = HdIndir()

    /// İndirilmekte olan sureler: sure sırası (0…113) → yüzde.
    @Published var yuzde: [Int: Int] = [:]
    /// Bir dosya indiğinde ya da silindiğinde artar.
    @Published var surum = 0
    @Published var tumu = false

    private struct Is {
        let sira: Int
        let hedef: URL
        let tumIcin: Bool
    }

    private var isler: [Int: Is] = [:]
    private lazy var oturum: URLSession = {
        let a = URLSessionConfiguration.default
        a.timeoutIntervalForRequest = 30
        return URLSession(configuration: a, delegate: self, delegateQueue: OperationQueue.main)
    }()

    private override init() {
        super.init()
    }

    /// Dile göre kayıt: Türkçede Hamdi Döndüren, diğer dillerde Ibrahim Walk (Saheeh International).
    var en: Bool { Ayar.s.en }
    var on: String { en ? "en" : "hd" }
    var okuyan: String { en ? "Ibrahim Walk" : "Hamdi Döndüren" }
    var mb: Int { en ? EN_MB : 576 }
    func saniye(_ i: Int) -> Int { en ? EN_SANIYE[i] : HD_SANIYE[i] }
    private func ad(_ i: Int) -> String { en ? EN_DOSYA[i] : HD_DOSYA[i] }

    var klasor: URL { VakitDeposu.klasor.appendingPathComponent("sesli", isDirectory: true) }

    func adres(_ i: Int) -> String {
        var izinli = CharacterSet.alphanumerics
        izinli.insert(charactersIn: "-_.!~*'()")
        let kodlu = ad(i).addingPercentEncoding(withAllowedCharacters: izinli) ?? ad(i)
        return "https://archive.org/download/" + (en ? EN_KIMLIK : HD_KIMLIK) + "/" + kodlu
    }

    func dosya(_ i: Int) -> URL {
        let temiz = ad(i).replacingOccurrences(of: "[^0-9A-Za-z.]", with: "_", options: .regularExpression)
        return klasor.appendingPathComponent(on + "_" + temiz)
    }

    func inikMi(_ i: Int) -> Bool { FileManager.default.fileExists(atPath: dosya(i).path) }

    func sil(_ i: Int) {
        try? FileManager.default.removeItem(at: dosya(i))
        surum += 1
    }

    private func klasoruHazirla() {
        var k = klasor
        try? FileManager.default.createDirectory(at: k, withIntermediateDirectories: true)
        // İndirilen sesler iCloud yedeğine girmesin.
        var deger = URLResourceValues()
        deger.isExcludedFromBackup = true
        try? k.setResourceValues(deger)
    }

    /// İndirmeyi başlatır; dosya zaten varsa ya da adres bozuksa false döner.
    private func baslat(_ i: Int, tumIcin: Bool) -> Bool {
        let hedef = dosya(i)
        if FileManager.default.fileExists(atPath: hedef.path) { return false }
        guard let url = URL(string: adres(i)) else { return false }
        yuzde[i] = 0
        var istek = URLRequest(url: url)
        istek.setValue("NamazVakitleri-iOS", forHTTPHeaderField: "User-Agent")
        let gorev = oturum.downloadTask(with: istek)
        isler[gorev.taskIdentifier] = Is(sira: i, hedef: hedef, tumIcin: tumIcin)
        gorev.resume()
        return true
    }

    func indir(_ i: Int) {
        if yuzde[i] != nil { return }
        _ = baslat(i, tumIcin: false)
    }

    func tumunuIndir() {
        if tumu { return }
        tumu = true
        tumSira(0)
    }

    /// Sıradaki inmemiş sureyi başlatır; hepsi bittiyse ya da durdurulduysa biter.
    private func tumSira(_ bas: Int) {
        var i = bas
        while i < 114 {
            if !tumu { return }
            if yuzde[i] == nil && baslat(i, tumIcin: true) { return }
            i += 1
        }
        tumu = false
    }

    // URLSessionDownloadDelegate — çağrılar ana kuyruğa gelir.

    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didWriteData bytesWritten: Int64,
                    totalBytesWritten: Int64, totalBytesExpectedToWrite: Int64) {
        guard let is_ = isler[downloadTask.taskIdentifier], totalBytesExpectedToWrite > 0 else { return }
        let y = Int(totalBytesWritten * 100 / totalBytesExpectedToWrite)
        if yuzde[is_.sira] != y { yuzde[is_.sira] = y }
    }

    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didFinishDownloadingTo location: URL) {
        guard let is_ = isler[downloadTask.taskIdentifier] else { return }
        if let h = downloadTask.response as? HTTPURLResponse, h.statusCode != 200 { return }
        klasoruHazirla()
        try? FileManager.default.removeItem(at: is_.hedef)
        try? FileManager.default.moveItem(at: location, to: is_.hedef)
    }

    func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        guard let is_ = isler.removeValue(forKey: task.taskIdentifier) else { return }
        yuzde[is_.sira] = nil
        surum += 1
        if is_.tumIcin {
            if FileManager.default.fileExists(atPath: is_.hedef.path) {
                tumSira(is_.sira + 1)
            } else {
                tumu = false
            }
        }
    }
}

private func sureYazisi(_ ms: Int) -> String {
    let sn = max(0, ms) / 1000
    if sn >= 3600 { return String(format: "%d:%02d:%02d", sn / 3600, sn % 3600 / 60, sn % 60) }
    return String(format: "%d:%02d", sn / 60, sn % 60)
}

/// Alt sekme çubuğunun üstündeki küçük oynatıcı; bir şey çalmıyorsa görünmez.
struct OynaticiCubugu: View {
    @ObservedObject private var o = Oynatici.s
    @State private var surukle: Double? = nil

    init() {}

    private var kayit: Bool {
        o.sureMs > 0 && (o.durum == .caliyor || o.durum == .durakladi)
    }

    private var durumYazisi: String {
        switch o.durum {
        case .yukleniyor: return c("Bağlanıyor…", "Connecting…")
        case .caliyor: return c("Çalıyor", "Playing")
        case .durakladi: return c("Duraklatıldı", "Paused")
        case .hata: return c("Yayın açılamadı. Daha sonra tekrar deneyin.", "Could not open the stream. Try again later.")
        default: return ""
        }
    }

    var body: some View {
        if o.durum == .bos {
            EmptyView()
        } else {
            VStack(spacing: 0) {
                ustSatir
                if kayit { konumSatiri }
            }
            .padding(.leading, 16).padding(.trailing, 4).padding(.vertical, 2)
            .frame(maxWidth: .infinity)
            .background(Yesil)
        }
    }

    private func dugme(_ ikon: String, _ aciklama: String, _ eylem: @escaping () -> Void) -> some View {
        Button(action: eylem) {
            Image(systemName: ikon).font(.system(size: 18, weight: .semibold)).foregroundColor(.white)
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(aciklama)
    }

    private var ustSatir: some View {
        let durakli = o.durum == .durakladi
        return HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 1) {
                Text(o.baslik).font(yazi(14, .bold)).foregroundColor(.white).lineLimit(1)
                Text(durumYazisi).font(yazi(12)).foregroundColor(Color.white.opacity(0.85)).lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if kayit {
                dugme("gobackward.30", c("30 saniye geri", "Back 30 seconds")) { o.git(o.konumMs - 30000) }
            }
            if o.durum == .caliyor || o.durum == .durakladi {
                dugme(durakli ? "play.fill" : "pause.fill", durakli ? c("Devam et", "Resume") : c("Duraklat", "Pause")) {
                    o.duraklatDevam()
                }
            }
            if kayit {
                dugme("goforward.30", c("30 saniye ileri", "Forward 30 seconds")) { o.git(o.konumMs + 30000) }
            }
            dugme("xmark", c("Kapat", "Close")) { o.durdur() }
        }
    }

    private var konumSatiri: some View {
        let toplam = Double(max(o.sureMs, 1))
        let konum = min(max(surukle ?? Double(o.konumMs), 0), toplam)
        let bag = Binding<Double>(get: { konum }, set: { surukle = $0 })
        return HStack(spacing: 8) {
            Text(sureYazisi(Int(konum))).font(yazi(12)).monospacedDigit().foregroundColor(.white)
            Slider(value: bag, in: 0...toplam, onEditingChanged: { duzenleniyor in
                if duzenleniyor { return }
                if let s = surukle { o.git(Int(s)) }
                surukle = nil
            })
            .tint(.white)
            Text(sureYazisi(Int(toplam))).font(yazi(12)).monospacedDigit().foregroundColor(.white)
        }
        .padding(.trailing, 12)
        .frame(height: 30)
    }
}

/// Çalınabilir liste satırı: dokununca çalar, çalıyorsa durdurur. `son` satırın sağındaki ek düğmedir.
private struct CalSatiri<Son: View>: View {
    let baslik: String
    let alt: String?
    let anahtar: String
    let onCal: () -> Void
    let son: Son
    @ObservedObject private var o = Oynatici.s

    init(baslik: String, alt: String?, anahtar: String, onCal: @escaping () -> Void, @ViewBuilder son: () -> Son) {
        self.baslik = baslik
        self.alt = alt
        self.anahtar = anahtar
        self.onCal = onCal
        self.son = son()
    }

    private var secili: Bool {
        o.adres == anahtar && o.durum != .bos && o.durum != .hata
    }

    var body: some View {
        let sec = secili
        return HStack(spacing: 0) {
            Button {
                if sec { o.durdur() } else { onCal() }
            } label: {
                HStack(spacing: 14) {
                    simge(sec)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(baslik).font(yazi(16, .medium)).foregroundColor(Metin).multilineTextAlignment(.leading)
                        if let alt { Text(alt).font(yazi(13)).foregroundColor(Soluk).multilineTextAlignment(.leading) }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(.leading, 16).padding(.vertical, 12)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(baslik + ", " + (sec ? c("Durdur", "Stop") : c("Çal", "Play")))
            son.padding(.trailing, 8)
        }
        .background(sec ? YesilAcik : Color.clear)
    }

    @ViewBuilder
    private func simge(_ sec: Bool) -> some View {
        ZStack {
            Circle().fill(sec ? Yesil : IkonZemin)
            if sec && o.durum == .yukleniyor {
                ProgressView().tint(.white)
            } else {
                Image(systemName: sec ? "stop.fill" : "play.fill").font(.system(size: 15))
                    .foregroundColor(sec ? Color.white : Yesil)
            }
        }
        .frame(width: 40, height: 40)
    }
}

struct RadyoEkrani: View {
    let onGeri: () -> Void
    @EnvironmentObject var ayar: Ayar

    var body: some View {
        let liste = radyolar()
        return VStack(spacing: 0) {
            KesfetBasligi(baslik: c("Kur'an radyoları", "Qur'an radio"),
                          alt: c("Canlı yayın · internet gerekir", "Live stream · internet required"), onGeri: onGeri)
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    Kart {
                        ForEach(0..<liste.count, id: \.self) { i in
                            if i > 0 { Ayirici() }
                            radyoSatiri(liste[i])
                        }
                    }
                    Text(c("Yayınlar ilgili radyoların kendi sunucularından dinlenir; yayın adresleri zamanla değişebilir.",
                           "Streams come from the stations' own servers; stream addresses may change over time."))
                        .font(yazi(12)).foregroundColor(Soluk)
                        .padding(.vertical, 12).padding(.horizontal, 4)
                }
                .padding(.horizontal, 16)
            }
        }
    }

    private func radyoSatiri(_ r: Radyo) -> some View {
        CalSatiri(baslik: r.ad, alt: r.aciklama, anahtar: r.adres, onCal: { Oynatici.s.cal(r.adres, r.ad) }) {
            EmptyView()
        }
    }
}

struct SesliMealEkrani: View {
    let onGeri: () -> Void
    @EnvironmentObject var ayar: Ayar
    @ObservedObject private var indirme = HdIndir.s
    @State private var inik: [Bool] = Array(repeating: false, count: 114)

    init(onGeri: @escaping () -> Void) {
        self.onGeri = onGeri
    }

    private func yenile() {
        var l: [Bool] = []
        for i in 0..<114 { l.append(indirme.inikMi(i)) }
        inik = l
    }

    /// Eski sürümlerden kalan başka kayıtlar yer kaplamasın.
    private func eskileriSil() {
        let klasor = indirme.klasor
        guard let adlar = try? FileManager.default.contentsOfDirectory(atPath: klasor.path) else { return }
        for ad in adlar where !ad.hasPrefix("hd_") && !ad.hasPrefix("en_") {
            try? FileManager.default.removeItem(at: klasor.appendingPathComponent(ad))
        }
    }

    private func sureAdi(_ adlar: [String], _ i: Int) -> String {
        sureBaslik(i < adlar.count ? adlar[i] : "\(i + 1)")
    }

    private func sureMetni(_ sn: Int) -> String {
        if sn >= 3600 {
            let sa = sn / 3600
            let dk = sn % 3600 / 60
            return c("\(sa) sa \(dk) dk", "\(sa) h \(dk) min")
        }
        if sn >= 60 {
            let dk = sn / 60
            let kalan = sn % 60
            return c("\(dk) dk \(kalan) sn", "\(dk) min \(kalan) s")
        }
        return c("\(sn) sn", "\(sn) s")
    }

    private func cal(_ i: Int, _ ad: String) {
        let yerel = indirme.dosya(i)
        let kaynak = FileManager.default.fileExists(atPath: yerel.path) ? yerel.path : indirme.adres(i)
        let soyad = indirme.okuyan.split(separator: " ").dropFirst().joined(separator: " ")
        Oynatici.s.cal(kaynak, ad + " · " + soyad, anahtar: "\(indirme.on):\(i + 1)")
    }

    private func sil(_ i: Int) {
        if Oynatici.s.adres == "\(indirme.on):\(i + 1)" { Oynatici.s.durdur() }
        indirme.sil(i)
    }

    var body: some View {
        let adlar: [String] = SURE_ADLARI
        return VStack(spacing: 0) {
            KesfetBasligi(baslik: c("Sesli meal", "Audio translation"),
                          alt: c("Hamdi Döndüren · sure sure", "Ibrahim Walk · Saheeh International"), onGeri: onGeri)
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    ozetSatiri
                    ForEach(0..<114, id: \.self) { i in
                        satir(i, sureAdi(adlar, i))
                        Ayirici().padding(.horizontal, 16)
                    }
                    Text(c("Seslendiren: Prof. Dr. Hamdi Döndüren. Her sure ayrı kayıttır; sure bitince çalma durur. Dokununca internetten çalar; indirirseniz internetsiz dinlenir.",
                           "Read by Ibrahim Walk (Saheeh International translation, English only). Each surah is a separate recording and playback stops when it ends. Tap to stream; download to listen offline."))
                        .font(yazi(12)).foregroundColor(Soluk).padding(16)
                }
            }
        }
        .onAppear {
            eskileriSil()
            yenile()
        }
        .onChange(of: indirme.surum) { _ in yenile() }
        .onChange(of: ayar.dil) { _ in yenile() }
    }

    private var ozetSatiri: some View {
        let inenSayi = inik.filter { $0 }.count
        let ozet = indirme.tumu
            ? c("Tümü indiriliyor… \(inenSayi) / 114", "Downloading all… \(inenSayi) / 114")
            : c("İndirilen: \(inenSayi) / 114 sure", "Downloaded: \(inenSayi) / 114 surahs")
        return HStack(spacing: 8) {
            Text(ozet).font(yazi(13)).foregroundColor(Soluk)
                .frame(maxWidth: .infinity, alignment: .leading)
            if indirme.tumu {
                Button { indirme.tumu = false } label: {
                    Text(c("Durdur", "Stop")).font(yazi(14, .medium)).foregroundColor(Yesil).padding(.vertical, 10)
                }
            } else if inenSayi < 114 {
                Button { indirme.tumunuIndir() } label: {
                    Text(c("Tümünü indir (\(indirme.mb) MB)", "Download all (\(indirme.mb) MB)"))
                        .font(yazi(14, .medium)).foregroundColor(Yesil).padding(.vertical, 10)
                }
            }
        }
        .padding(.horizontal, 16).padding(.vertical, 4)
    }

    private func satir(_ i: Int, _ ad: String) -> some View {
        let indi = inik[i]
        let alt = sureMetni(indirme.saniye(i)) + (indi ? c(" · indirildi", " · downloaded") : "")
        return CalSatiri(baslik: "\(i + 1). " + ad, alt: alt, anahtar: "\(indirme.on):\(i + 1)", onCal: { cal(i, ad) }) {
            sonDugme(i, indi)
        }
    }

    @ViewBuilder
    private func sonDugme(_ i: Int, _ indi: Bool) -> some View {
        if let y = indirme.yuzde[i] {
            Text(verbatim: "%\(y)").font(yazi(13, .bold)).foregroundColor(Yesil).padding(.horizontal, 12)
        } else if indi {
            Button { sil(i) } label: {
                Image(systemName: "xmark").font(.system(size: 15, weight: .semibold)).foregroundColor(Soluk)
                    .frame(width: 44, height: 44).contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(c("İndirileni sil", "Delete download"))
        } else {
            Button { indirme.indir(i) } label: {
                Image(systemName: "arrow.down.circle").font(.system(size: 21)).foregroundColor(Yesil)
                    .frame(width: 44, height: 44).contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(c("İndir", "Download"))
        }
    }
}

// ───────────────────────── Hicri takvim ─────────────────────────

/// Diyanet takvimine göre 1 Ramazan ve ayın gün sayısı (hicri yıla göre).
private let RAMAZAN_BASI: [Int: Date] = [1448: tarihYap(2027, 2, 8)]
private let RAMAZAN_UZUNLUGU: [Int: Int] = [1448: 29]

/// Ümmü'l-Kurâ hesabı; Diyanet'in bildirdiği hicri tarihlere göre gün kaydırması uygulanır.
final class HicriHesap {
    private let takvim: Calendar
    /// Ay anahtarı (yıl*12 + ay-1) -> Diyanet'in ay başı ile hesabın ay başı arasındaki gün farkı.
    /// Diyanet'te bir ay 30, hesapta 29 çekebildiği için kaydırma ay ay tutulur.
    private var kaymalar: [Int: Int] = [:]

    init(_ diyanetBugun: String?, _ gunler: [Gun] = []) {
        var t = Calendar(identifier: .islamicUmmAlQura)
        t.timeZone = TimeZone.current
        takvim = t
        ekle(diyanetBugun, gunBasi())
        for g in gunler { ekle(g.hicriKisa, g.tarih) }
    }

    private func ekle(_ hicri: String?, _ tarih: Date) {
        guard let h = hicri else { return }
        let p = h.split(separator: ".").compactMap { Int($0.trimmingCharacters(in: .whitespaces)) }
        if p.count != 3 || p[0] < 1 || p[0] > 30 || p[1] < 1 || p[1] > 12 { return }
        // Diyanet'e göre bu ayın ilk günü.
        let ayBasi = gunEkle(gunBasi(tarih), -(p[0] - 1))
        let fark = gunFarki(hamAyBasi(p[2], p[1]), ayBasi)
        if fark >= -2 && fark <= 2 { kaymalar[p[2] * 12 + p[1] - 1] = fark }
    }

    /// Bilinen en yakın ayın kaydırması.
    private func kayma(_ yil: Int, _ ay: Int) -> Int {
        let k = yil * 12 + ay - 1
        if let v = kaymalar[k] { return v }
        var enYakin = Int.max
        var sonuc = 0
        for (anahtar, deger) in kaymalar {
            let uzaklik = abs(anahtar - k)
            if uzaklik < enYakin || (uzaklik == enYakin && anahtar < k) {
                enYakin = uzaklik
                sonuc = deger
            }
        }
        return sonuc
    }

    private func hamAyBasi(_ yil: Int, _ ay: Int) -> Date {
        let b = DateComponents(year: yil, month: ay, day: 1, hour: 12)
        guard let d = takvim.date(from: b) else { return gunBasi() }
        return gunBasi(d)
    }

    private func ayBasi(_ yil: Int, _ ay: Int) -> Date {
        // Diyanet'in ilan ettiği Ramazan başlangıçları (hesap bir gün şaşabildiği için elle).
        if ay == 9, let r = RAMAZAN_BASI[yil] { return r }
        if ay == 10, let r = RAMAZAN_BASI[yil], let u = RAMAZAN_UZUNLUGU[yil] { return gunEkle(r, u) }
        return gunEkle(hamAyBasi(yil, ay), kayma(yil, ay))
    }

    /// Hicri tarihin miladi günü (gün başı).
    func miladi(_ yil: Int, _ ay: Int, _ gun: Int) -> Date {
        gunEkle(ayBasi(yil, ay), gun - 1)
    }

    /// (yıl, ay 1-12, gün). Ay başlarından bulunur; böylece miladi() ile her zaman tutarlıdır.
    func hicri(_ tarih: Date) -> (Int, Int, Int) {
        let gun = gunBasi(tarih)
        let b = takvim.dateComponents([.year, .month], from: gun.addingTimeInterval(12 * 3600))
        var yil = b.year ?? 0
        var ay = b.month ?? 1
        for _ in 0..<4 {
            let bas = ayBasi(yil, ay)
            if gun < bas {
                if ay == 1 { yil -= 1; ay = 12 } else { ay -= 1 }
                continue
            }
            let sy = ay == 12 ? yil + 1 : yil
            let sa = ay == 12 ? 1 : ay + 1
            if gun >= ayBasi(sy, sa) {
                yil = sy; ay = sa
                continue
            }
            return (yil, ay, gunFarki(bas, gun) + 1)
        }
        return (yil, ay, max(1, min(30, gunFarki(ayBasi(yil, ay), gun) + 1)))
    }

    func ayUzunlugu(_ yil: Int, _ ay: Int) -> Int {
        let sonraki = ay == 12 ? miladi(yil + 1, 1, 1) : miladi(yil, ay + 1, 1)
        return min(30, max(29, gunFarki(miladi(yil, ay, 1), sonraki)))
    }
}

private struct DiniGun {
    let adTr: String
    let adEn: String
    let tarih: Date
    let gece: Bool
}

private func diniGunler(_ h: HicriHesap, _ yil: Int) -> [DiniGun] {
    var l: [DiniGun] = []
    func gun(_ tr: String, _ en: String, _ ay: Int, _ g: Int) {
        l.append(DiniGun(adTr: tr, adEn: en, tarih: h.miladi(yil, ay, g), gece: false))
    }
    func gece(_ tr: String, _ en: String, _ ay: Int, _ g: Int) {
        l.append(DiniGun(adTr: tr, adEn: en, tarih: gunEkle(h.miladi(yil, ay, g), -1), gece: true))
    }
    gun("Hicri yılbaşı (1 Muharrem)", "Islamic New Year (1 Muharram)", 1, 1)
    gun("Aşure günü", "Day of Ashura", 1, 10)
    gece("Mevlid Kandili", "Mawlid (Prophet's birthday)", 3, 12)
    var cuma = h.miladi(yil, 7, 1)
    var deneme = 0
    while TAKVIM.component(.weekday, from: cuma) != 6 && deneme < 7 {
        cuma = gunEkle(cuma, 1)
        deneme += 1
    }
    l.append(DiniGun(adTr: "Regaib Kandili", adEn: "Laylat al-Raghaib", tarih: gunEkle(cuma, -1), gece: true))
    gece("Miraç Kandili", "Isra and Mi'raj", 7, 27)
    gece("Berat Kandili", "Mid-Sha'ban (Nisfu Sha'ban)", 8, 15)
    gun("Ramazan başlangıcı", "Start of Ramadan", 9, 1)
    gece("Kadir Gecesi", "Laylat al-Qadr", 9, 27)
    gun("Ramazan Bayramı", "Eid al-Fitr", 10, 1)
    gun("Arefe günü", "Day of Arafah", 12, 9)
    gun("Kurban Bayramı", "Eid al-Adha", 12, 10)
    return l
}

private struct HicriVeri {
    let hesap: HicriHesap
    let bugun: Date
    let yil: Int
    let ay: Int
    let gun: Int
    let diniGunler: [DiniGun]
}

struct HicriTakvimEkrani: View {
    let konum: Konum
    let onGeri: () -> Void
    @EnvironmentObject var ayar: Ayar
    @State private var veri: HicriVeri? = nil
    @State private var yil = 0
    @State private var ay = 1

    init(konum: Konum, onGeri: @escaping () -> Void) {
        self.konum = konum
        self.onGeri = onGeri
    }

    private func yukle() {
        let bugun = gunBasi()
        let kayitli = VakitDeposu.kayitli(konum.ilceId)
        let hesap = HicriHesap(kayitli.first { $0.tarih == bugun }?.hicriKisa, kayitli)
        let h = hesap.hicri(bugun)
        let hepsi = diniGunler(hesap, h.0) + diniGunler(hesap, h.0 + 1)
        let yaklasan = hepsi.filter { $0.tarih >= bugun }.sorted { $0.tarih < $1.tarih }.prefix(11)
        yil = h.0
        ay = min(12, max(1, h.1))
        veri = HicriVeri(hesap: hesap, bugun: bugun, yil: h.0, ay: min(12, max(1, h.1)), gun: h.2, diniGunler: Array(yaklasan))
    }

    private var altYazi: String? {
        guard let v = veri else { return nil }
        let ayAdi = HICRI_AYLAR[v.ay - 1]
        return c("Bugün: \(v.gun) \(ayAdi) \(v.yil)", "Today: \(v.gun) \(ayAdi) \(v.yil)")
    }

    var body: some View {
        VStack(spacing: 0) {
            KesfetBasligi(baslik: c("Hicri takvim", "Hijri calendar"), alt: altYazi, onGeri: onGeri)
            if let v = veri {
                ScrollView {
                    icerik(v).padding(.horizontal, 16)
                }
            } else {
                Spacer(minLength: 0)
            }
        }
        .task(id: konum.ilceId) { yukle() }
    }

    private func icerik(_ v: HicriVeri) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            takvimKarti(v)
            if yil != v.yil || ay != v.ay {
                Button {
                    yil = v.yil
                    ay = v.ay
                } label: {
                    Text(c("Bugüne dön", "Back to today")).font(yazi(14, .medium)).foregroundColor(Yesil)
                        .padding(.horizontal, 12).padding(.vertical, 10)
                }
            }
            KucukBaslik(ad: c("YAKLAŞAN DİNİ GÜNLER", "UPCOMING RELIGIOUS DAYS"))
            Kart {
                ForEach(0..<v.diniGunler.count, id: \.self) { i in
                    if i > 0 { Ayirici() }
                    diniGunSatiri(v.diniGunler[i], v.bugun)
                }
            }
            Text(c("Tarihler astronomik hesaba dayanır ve bugünkü Diyanet hicri tarihine göre ayarlanır; ilan edilen resmî takvimden bir gün farklı olabilir.",
                   "Dates are calculated astronomically and aligned with today's official hijri date; they may differ by one day from the announced official calendar."))
                .font(yazi(12)).foregroundColor(Soluk)
                .padding(.vertical, 12).padding(.horizontal, 4)
        }
    }

    private func oncekiAy() {
        if ay == 1 {
            ay = 12
            yil -= 1
        } else {
            ay -= 1
        }
    }

    private func sonrakiAy() {
        if ay == 12 {
            ay = 1
            yil += 1
        } else {
            ay += 1
        }
    }

    private func okDugmesi(_ isaret: String, _ eylem: @escaping () -> Void) -> some View {
        Button(action: eylem) {
            Text(isaret).font(.system(size: 26)).foregroundColor(Yesil)
                .frame(width: 48, height: 44).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func gunAdlari() -> [String] {
        if ayar.dil == "tr" { return ["Pzt", "Sal", "Çar", "Per", "Cum", "Cmt", "Paz"] }
        let f = DateFormatter()
        f.locale = yerel()
        let s: [String] = f.shortWeekdaySymbols ?? []
        if s.count != 7 { return ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"] }
        return Array(s[1...6]) + [s[0]]
    }

    private func takvimKarti(_ v: HicriVeri) -> some View {
        let ilk = v.hesap.miladi(yil, ay, 1)
        let uzunluk = v.hesap.ayUzunlugu(yil, ay)
        let son = gunEkle(ilk, uzunluk - 1)
        let ayniAy = TAKVIM.component(.month, from: ilk) == TAKVIM.component(.month, from: son)
        let ilkYazi = tarihBicim(ilk, "MMMM yyyy")
        let miladiYazi = ayniAy ? ilkYazi : ilkYazi + " – " + tarihBicim(son, "MMMM yyyy")
        // Pazartesi 0 … Pazar 6
        let bosluk = (TAKVIM.component(.weekday, from: ilk) + 5) % 7
        let satirSayisi = (bosluk + uzunluk + 6) / 7
        let adlar = gunAdlari()
        return Kart {
            HStack(spacing: 0) {
                okDugmesi("‹", oncekiAy)
                VStack(spacing: 1) {
                    Text(verbatim: "\(HICRI_AYLAR[ay - 1]) \(String(yil))").font(yazi(19, .bold)).foregroundColor(Metin)
                    Text(miladiYazi).font(yazi(12)).foregroundColor(Soluk)
                }
                .frame(maxWidth: .infinity)
                okDugmesi("›", sonrakiAy)
            }
            .padding(.horizontal, 4).padding(.vertical, 6)
            HStack(spacing: 0) {
                ForEach(0..<adlar.count, id: \.self) { i in
                    Text(adlar[i]).font(yazi(12, .bold)).foregroundColor(adlar[i] == "Cum" ? Yesil : Soluk)
                        .lineLimit(1).frame(maxWidth: .infinity)
                }
            }
            .padding(.horizontal, 6)
            VStack(spacing: 0) {
                ForEach(0..<satirSayisi, id: \.self) { satir in
                    HStack(spacing: 0) {
                        ForEach(0..<7, id: \.self) { sutun in
                            hucre(satir * 7 + sutun - bosluk + 1, uzunluk, ilk, v.bugun)
                        }
                    }
                }
            }
            .padding(6)
        }
    }

    private func hucre(_ g: Int, _ uzunluk: Int, _ ilk: Date, _ bugun: Date) -> some View {
        Color.clear
            .aspectRatio(0.95, contentMode: .fit)
            .overlay {
                if g >= 1 && g <= uzunluk {
                    gunKutusu(g, gunEkle(ilk, g - 1), bugun)
                }
            }
    }

    private func gunKutusu(_ g: Int, _ m: Date, _ bugun: Date) -> some View {
        let buGun = m == bugun
        return VStack(spacing: 0) {
            Text(verbatim: "\(g)").font(yazi(17, .bold)).foregroundColor(buGun ? Color.white : Metin)
            Text(tarihBicim(m, "d MMM")).font(yazi(9)).foregroundColor(buGun ? Color.white : Soluk)
                .lineLimit(1).minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(buGun ? Yesil : Color.clear)
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        .padding(2)
    }

    private func diniGunSatiri(_ d: DiniGun, _ bugun: Date) -> some View {
        let bicim = ayar.en ? "EEEE, d MMMM yyyy" : "d MMMM yyyy EEEE"
        let tarih = tarihBicim(d.tarih, bicim) + (d.gece ? c(" akşamı", " (evening)") : "")
        let kalan = gunFarki(bugun, d.tarih)
        let kalanYazisi = kalan == 0 ? c("Bugün", "Today") : c("\(kalan) gün", "\(kalan) days")
        return HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 1) {
                Text(c(d.adTr, d.adEn)).font(yazi(16, .medium)).foregroundColor(Metin)
                Text(tarih).font(yazi(13)).foregroundColor(Soluk)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Text(kalanYazisi).font(yazi(13, .bold)).foregroundColor(Yesil)
        }
        .padding(.horizontal, 16).padding(.vertical, 11)
    }
}
