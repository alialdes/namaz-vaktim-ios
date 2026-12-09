import SwiftUI
import AVFoundation
import MediaPlayer
import CoreLocation

// ───────────────────────── Ses oynatıcı (radyo, sesli meal) ─────────────────────────

/// Arka planda da çalan tek ses oynatıcı. Görünümler `@ObservedObject var o = Oynatici.s` ile dinler.
final class Oynatici: ObservableObject {
    static let s = Oynatici()
    enum Durum { case bos, yukleniyor, caliyor, hata, durakladi }

    /// Çalan satırı tanıtan anahtar (adres ya da "hd:12" gibi).
    @Published var adres: String? = nil
    @Published var baslik = ""
    @Published var durum: Durum = .bos
    @Published var konumMs = 0
    @Published var sureMs = 0

    /// Bittiğinde sırayla çalınacaklar: (adres, başlık).
    var kuyruk: [(String, String)] = []
    /// Sure dinlerken durulacak yer: bu adres çalarken bu konuma gelince biter.
    var bitisAdres: String? = nil
    var bitisMs = 0

    private var calar: AVPlayer?
    private var zamanGozlem: Any?
    private var durumGozlem: NSKeyValueObservation?
    private var ogeGozlem: NSKeyValueObservation?
    private var bitisGozlem: NSObjectProtocol?
    private var simdikiAdres = ""
    private var komutlarKuruldu = false

    /// `adres` bir internet adresi ya da cihazdaki dosya yolu olabilir.
    func cal(_ adres: String, _ baslik: String, anahtar: String? = nil, baslangicMs: Int = 0,
             kuyruk: [(String, String)] = [], bitisAdres: String? = nil, bitisMs: Int = 0) {
        self.bitisAdres = bitisAdres
        self.bitisMs = bitisMs
        self.adres = anahtar ?? adres
        self.baslik = baslik
        self.kuyruk = kuyruk
        baslat(adres, baslangicMs)
    }

    private func baslat(_ adres: String, _ baslangicMs: Int) {
        birak()
        simdikiAdres = adres
        durum = .yukleniyor
        konumMs = baslangicMs
        sureMs = 0
        let url: URL? = adres.hasPrefix("http") ? URL(string: adres) : URL(fileURLWithPath: adres)
        guard let url else { durum = .hata; return }
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .default)
        try? AVAudioSession.sharedInstance().setActive(true)
        let oge = AVPlayerItem(url: url)
        let p = AVPlayer(playerItem: oge)
        calar = p
        if baslangicMs > 0 { p.seek(to: CMTime(value: Int64(baslangicMs), timescale: 1000)) }
        ogeGozlem = oge.observe(\.status) { [weak self] o, _ in
            DispatchQueue.main.async {
                guard let s = self, s.calar?.currentItem === o, o.status == .failed else { return }
                s.bitir(.hata)
            }
        }
        durumGozlem = p.observe(\.timeControlStatus) { [weak self] p, _ in
            DispatchQueue.main.async {
                guard let s = self, s.calar === p, s.durum != .hata, s.durum != .bos else { return }
                switch p.timeControlStatus {
                case .playing: s.durum = .caliyor
                case .paused: if s.durum == .caliyor { s.durum = .durakladi }
                default: if s.durum == .caliyor { s.durum = .yukleniyor }
                }
                s.bilgiGuncelle()
            }
        }
        zamanGozlem = p.addPeriodicTimeObserver(forInterval: CMTime(value: 1, timescale: 2), queue: .main) { [weak self] t in
            guard let s = self else { return }
            let sn = t.seconds
            if sn.isFinite { s.konumMs = Int(sn * 1000) }
            if let d = s.calar?.currentItem?.duration.seconds, d.isFinite, d > 0 { s.sureMs = Int(d * 1000) }
            if s.bitisAdres == s.simdikiAdres, s.bitisMs > 0, s.konumMs >= s.bitisMs { s.bitir(.bos) }
        }
        bitisGozlem = NotificationCenter.default.addObserver(forName: .AVPlayerItemDidPlayToEndTime, object: oge, queue: .main) { [weak self] _ in
            guard let s = self else { return }
            if let ilk = s.kuyruk.first, s.simdikiAdres != s.bitisAdres {
                s.kuyruk.removeFirst()
                s.baslik = ilk.1
                s.baslat(ilk.0, 0)
            } else {
                s.bitir(.bos)
            }
        }
        komutlariKur()
        p.play()
        bilgiGuncelle()
    }

    func git(_ ms: Int) {
        guard let p = calar else { return }
        let hedef = max(0, sureMs > 0 ? min(ms, sureMs - 1000) : ms)
        konumMs = hedef
        p.seek(to: CMTime(value: Int64(hedef), timescale: 1000))
    }

    func duraklatDevam() {
        guard let p = calar else { return }
        if durum == .caliyor || durum == .yukleniyor {
            p.pause()
            durum = .durakladi
        } else if durum == .durakladi {
            durum = .yukleniyor
            p.play()
        }
        bilgiGuncelle()
    }

    func durdur() {
        bitir(.bos)
    }

    private func bitir(_ son: Durum) {
        birak()
        kuyruk = []
        bitisAdres = nil
        sureMs = 0
        durum = son
        if son == .bos { adres = nil }
        MPNowPlayingInfoCenter.default().nowPlayingInfo = nil
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    private func birak() {
        if let z = zamanGozlem { calar?.removeTimeObserver(z) }
        zamanGozlem = nil
        durumGozlem?.invalidate(); durumGozlem = nil
        ogeGozlem?.invalidate(); ogeGozlem = nil
        if let b = bitisGozlem { NotificationCenter.default.removeObserver(b) }
        bitisGozlem = nil
        calar?.pause()
        calar = nil
    }

    /// Kilit ekranı ve kulaklık düğmeleri.
    private func komutlariKur() {
        if komutlarKuruldu { return }
        komutlarKuruldu = true
        let m = MPRemoteCommandCenter.shared()
        m.playCommand.addTarget { [weak self] _ in
            if self?.durum == .durakladi { self?.duraklatDevam() }
            return .success
        }
        m.pauseCommand.addTarget { [weak self] _ in
            if self?.durum == .caliyor { self?.duraklatDevam() }
            return .success
        }
        m.togglePlayPauseCommand.addTarget { [weak self] _ in
            self?.duraklatDevam()
            return .success
        }
    }

    private func bilgiGuncelle() {
        var b: [String: Any] = [MPMediaItemPropertyTitle: baslik, MPMediaItemPropertyArtist: "Namaz Vaktim"]
        b[MPNowPlayingInfoPropertyElapsedPlaybackTime] = Double(konumMs) / 1000
        if sureMs > 0 { b[MPMediaItemPropertyPlaybackDuration] = Double(sureMs) / 1000 }
        b[MPNowPlayingInfoPropertyPlaybackRate] = durum == .caliyor ? 1.0 : 0.0
        MPNowPlayingInfoCenter.default().nowPlayingInfo = b
    }
}

// ───────────────────────── Konum (GPS) ─────────────────────────

/// Tek seferlik konum bulucu. `bul` çağrılınca gerekirse izin ister, sonucu `onKonum` ile verir.
final class GpsDurumu: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published var ariyor = false
    @Published var hata: String? = nil
    /// Telefonun konum servisleri kapalı ya da uygulamaya izin verilmemiş.
    @Published var konumKapali = false
    @Published var konum: CLLocation? = nil

    private let yonetici = CLLocationManager()
    private var onKonum: ((CLLocation) -> Void)?
    private var bekleyen = false
    private var zamanAsimi: DispatchWorkItem?

    override init() {
        super.init()
        yonetici.delegate = self
        yonetici.desiredAccuracy = kCLLocationAccuracyHundredMeters
    }

    func bul(_ onKonum: @escaping (CLLocation) -> Void) {
        self.onKonum = onKonum
        hata = nil
        konumKapali = false
        switch yonetici.authorizationStatus {
        case .notDetermined:
            bekleyen = true
            yonetici.requestWhenInUseAuthorization()
        case .denied, .restricted:
            konumKapali = true
        default:
            basla()
        }
    }

    private func basla() {
        ariyor = true
        yonetici.requestLocation()
        zamanAsimi?.cancel()
        let is_ = DispatchWorkItem { [weak self] in
            guard let s = self, s.ariyor else { return }
            s.ariyor = false
            s.hata = c("Konum bulunamadı. Açık havada tekrar deneyin.", "Location not found. Try again outdoors.")
        }
        zamanAsimi = is_
        DispatchQueue.main.asyncAfter(deadline: .now() + 25, execute: is_)
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        guard bekleyen else { return }
        switch manager.authorizationStatus {
        case .authorizedWhenInUse, .authorizedAlways:
            bekleyen = false
            basla()
        case .denied, .restricted:
            bekleyen = false
            hata = c("Konum izni verilmedi.", "Location permission was not granted.")
        default: break
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let l = locations.last, ariyor else { return }
        zamanAsimi?.cancel()
        ariyor = false
        konum = l
        onKonum?(l)
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        guard ariyor else { return }
        zamanAsimi?.cancel()
        ariyor = false
        hata = c("Konum bulunamadı. Açık havada tekrar deneyin.", "Location not found. Try again outdoors.")
    }
}

struct GpsUyarilari: View {
    @ObservedObject var durum: GpsDurumu

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if durum.konumKapali {
                HStack {
                    Text(c("Konum izni kapalı. Ayarlar'dan bu uygulamaya konum izni verin.", "Location access is off. Allow location for this app in Settings."))
                        .font(yazi(13)).foregroundColor(Metin)
                    Spacer(minLength: 4)
                    Button(c("Ayarları aç", "Open Settings")) {
                        if let u = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(u) }
                    }
                    .font(yazi(14, .bold)).foregroundColor(Yesil)
                }
                .padding(.horizontal, 14).padding(.vertical, 10)
                .background(YesilAcik).clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .padding(.top, 10)
            }
            if let h = durum.hata {
                Text(h).font(yazi(13)).foregroundColor(Color(hex: 0xC0392B)).padding(.top, 8)
            }
        }
    }
}

// ───────────────────────── Pencere ve düğmeler ─────────────────────────

/// Ekranın ortasında açılan pencere. Kullanım: `.overlay { if acik { Pencere(onKapat: …) { … } } }`
struct Pencere<Icerik: View>: View {
    let onKapat: () -> Void
    @ViewBuilder var icerik: () -> Icerik

    var body: some View {
        ZStack {
            Color.black.opacity(0.45).ignoresSafeArea().onTapGesture(perform: onKapat)
            VStack(alignment: .leading, spacing: 0) { icerik() }
                .padding(16)
                .frame(maxWidth: 420)
                .background(Zemin)
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(Cizgi, lineWidth: 1))
                .padding(.horizontal, 24)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

struct PencereDugmesi: View {
    let ad: String
    var dolu = false
    var genis = false
    let eylem: () -> Void

    var body: some View {
        Button(action: eylem) {
            Text(ad).font(yazi(14, .bold)).foregroundColor(dolu ? .white : Yesil).multilineTextAlignment(.center)
                .padding(.horizontal, 12).padding(.vertical, 10)
                .frame(maxWidth: genis ? .infinity : nil)
                .background(dolu ? Yesil : IkonZemin)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}

/// Yuvarlak simge düğmesi: `ikon` bir SF Symbol adıdır; yoksa `yaziMetni` gösterilir.
struct YuvarlakDugme: View {
    var ikon: String? = nil
    var yaziMetni: String? = nil
    let aciklama: String
    var dolu = true
    let eylem: () -> Void

    var body: some View {
        Button(action: eylem) {
            Group {
                if let ikon { Image(systemName: ikon).font(.system(size: 18, weight: .semibold)) }
                else { Text(yaziMetni ?? "").font(.system(size: 20)) }
            }
            .foregroundColor(dolu ? .white : Yesil)
            .frame(width: 44, height: 44)
            .background(dolu ? Yesil.opacity(0.92) : IkonZemin.opacity(0.95))
            .clipShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(aciklama)
    }
}

/// Seçim hapı (küçük, yuvarlak kenarlı seçenek).
struct Hap: View {
    let ad: String
    let secili: Bool
    let eylem: () -> Void

    var body: some View {
        Button(action: eylem) {
            Text(ad).font(yazi(14, secili ? .bold : .medium)).foregroundColor(secili ? .white : Metin).lineLimit(1)
                .padding(.horizontal, 14).padding(.vertical, 8)
                .background(secili ? Yesil : KartRengi)
                .clipShape(Capsule())
                .overlay(Capsule().stroke(secili ? Yesil : Cizgi, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }
}

// ───────────────────────── Hatim verisi ─────────────────────────

struct Hatim: Identifiable, Equatable {
    let id: Int64
    var ad: String
    var sayfa: Int
    /// "yyyy-MM-dd"
    var baslangic: String
    var bitis: String = ""
}

func hatimCuz(_ sayfa: Int) -> Int { sayfa <= 1 ? 1 : min(30, (sayfa - 2) / 20 + 1) }

/// Bugünün "yyyy-MM-dd" yazımı.
func isoTarih(_ t: Date = Date()) -> String {
    let b = TAKVIM.dateComponents([.year, .month, .day], from: t)
    return String(format: "%04d-%02d-%02d", b.year ?? 0, b.month ?? 0, b.day ?? 0)
}

func isoCoz(_ s: String) -> Date? {
    let p = s.split(separator: "-").compactMap { Int($0) }
    return p.count == 3 ? tarihYap(p[0], p[1], p[2]) : nil
}

extension Ayar {
    /// Yürütülen hatimler; satır başına "id, sayfa, başlangıç, bitiş, ad" (sekmeyle ayrılmış).
    var hatimler: [Hatim] {
        get {
            guard let ham = ud.string(forKey: "hatimler") else { return [Hatim(id: 1, ad: "", sayfa: 0, baslangic: isoTarih())] }
            return ham.split(separator: "\n").compactMap { satir in
                let p = satir.split(separator: "\t", omittingEmptySubsequences: false).map(String.init)
                guard p.count >= 5, let id = Int64(p[0]) else { return nil }
                return Hatim(id: id, ad: p[4], sayfa: Int(p[1]) ?? 0, baslangic: p[2], bitis: p[3])
            }
        }
        set {
            ud.set(newValue.map { "\($0.id)\t\($0.sayfa)\t\($0.baslangic)\t\($0.bitis)\t\($0.ad)" }.joined(separator: "\n"), forKey: "hatimler")
            surum += 1
        }
    }

    /// Mushafta sayfa çevrildikçe ilerleyen hatim.
    var hatimAktif: Int64 {
        get {
            let id = (ud.object(forKey: "hatimAktif") as? NSNumber)?.int64Value ?? 0
            return id != 0 ? id : (hatimler.first?.id ?? 0)
        }
        set { ud.set(NSNumber(value: newValue), forKey: "hatimAktif"); surum += 1 }
    }

    /// Etkin hatimde sırayla ulaşılan son sayfa (0: başlanmadı).
    var hatimSayfa: Int {
        get { hatimler.first { $0.id == hatimAktif }?.sayfa ?? 0 }
        set {
            let aktif = hatimAktif
            let bugun = isoTarih()
            var l = hatimler
            if let i = l.firstIndex(where: { $0.id == aktif }) {
                l[i].sayfa = newValue
                if newValue == 0 { l[i].baslangic = bugun }
                l[i].bitis = newValue >= MUSHAF_SAYFA ? (l[i].bitis.isEmpty ? bugun : l[i].bitis) : ""
                hatimler = l
            } else {
                let yeni = Hatim(id: Int64(Date().timeIntervalSince1970 * 1000), ad: "", sayfa: newValue, baslangic: bugun)
                hatimler = l + [yeni]
                hatimAktif = yeni.id
            }
        }
    }

    var yerImleri: [Int] {
        get { (ud.string(forKey: "yerImleri") ?? "").split(separator: ",").compactMap { Int($0) } }
        set { ud.set(newValue.map(String.init).joined(separator: ","), forKey: "yerImleri"); surum += 1 }
    }

    /// Ayet sesi okuyucusu (everyayah.com klasör adı).
    var okuyucu: String {
        get {
            let k = ud.string(forKey: "okuyucu") ?? ""
            return OKUYUCULAR.contains { $0.0 == k } ? k : OKUYUCULAR[0].0
        }
        set { ud.set(newValue, forKey: "okuyucu"); surum += 1 }
    }
}
