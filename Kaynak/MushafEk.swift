import SwiftUI
import AVFoundation
import Combine

// ───────────────────────── Ayet sesi ─────────────────────────

/// Arapça sayfayı ayet ayet seslendirir (everyayah.com, seçili okuyucu). Yalnızca mushaf ekranı açıkken çalar.
final class AyetCalar: ObservableObject {
    static let s = AyetCalar()

    /// Çalan ayetin sırası; çalmıyorsa -1.
    @Published var sira: Int = -1
    @Published var hata: Bool = false

    private var calar: AVQueuePlayer?
    private var veri: Mushaf.Veri?
    private var klasor = OKUYUCULAR[0].0
    private var ogeSira: [ObjectIdentifier: Int] = [:]
    private var ogeGozlem: [ObjectIdentifier: NSKeyValueObservation] = [:]
    private var bitisGozlem: NSObjectProtocol?
    private var hataGozlem: NSObjectProtocol?
    private var radyoGozlem: AnyCancellable?

    private init() {
        // Radyo ya da sesli meal başlarsa ayet sesi susar.
        radyoGozlem = Oynatici.s.$durum.sink { [weak self] d in
            guard let s = self, s.sira >= 0 else { return }
            if d == .yukleniyor || d == .caliyor {
                s.birak()
                s.sira = -1
            }
        }
    }

    func baslat(_ v: Mushaf.Veri, _ i: Int) {
        veri = v
        klasor = Ayar.s.okuyucu
        if Oynatici.s.durum != .bos { Oynatici.s.durdur() }
        cal(i)
    }

    func durdur() {
        let caliyordu = calar != nil
        birak()
        if sira != -1 { sira = -1 }
        if caliyordu && Oynatici.s.durum == .bos {
            try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        }
    }

    private func cal(_ i: Int) {
        birak()
        guard let v = veri, i >= 0, i < v.sure.count, let ilk = oge(v, i) else {
            if sira != -1 { sira = -1 }
            return
        }
        sira = i
        hata = false
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .default)
        try? AVAudioSession.sharedInstance().setActive(true)
        let p = AVQueuePlayer(items: [ilk])
        calar = p
        sirayaEkle(v, i + 1)
        bitisGozlem = NotificationCenter.default.addObserver(forName: .AVPlayerItemDidPlayToEndTime, object: nil, queue: .main) { [weak self] n in
            guard let s = self, let o = n.object as? AVPlayerItem, let k = s.ogeSira[ObjectIdentifier(o)] else { return }
            s.bitti(o, k)
        }
        hataGozlem = NotificationCenter.default.addObserver(forName: .AVPlayerItemFailedToPlayToEndTime, object: nil, queue: .main) { [weak self] n in
            guard let s = self, let o = n.object as? AVPlayerItem, s.ogeSira[ObjectIdentifier(o)] != nil else { return }
            s.hataVer()
        }
        p.play()
    }

    /// Ayetin ses öğesi; durumu izlenir (açılamazsa hata verilir).
    private func oge(_ v: Mushaf.Veri, _ i: Int) -> AVPlayerItem? {
        let adres = String(format: "https://everyayah.com/data/%@/%03d%03d.mp3", klasor, v.sure[i], v.ayet[i])
        guard let url = URL(string: adres) else { return nil }
        let o = AVPlayerItem(url: url)
        let kimlik = ObjectIdentifier(o)
        ogeSira[kimlik] = i
        ogeGozlem[kimlik] = o.observe(\.status) { [weak self] oge, _ in
            if oge.status != .failed { return }
            DispatchQueue.main.async {
                guard let s = self, s.ogeSira[ObjectIdentifier(oge)] != nil else { return }
                s.hataVer()
            }
        }
        return o
    }

    /// Sıradaki ayeti önceden kuyruğa koyar; ayetler arasında bekleme olmaz.
    private func sirayaEkle(_ v: Mushaf.Veri, _ i: Int) {
        guard let p = calar, i >= 0, i < v.sure.count, let o = oge(v, i) else { return }
        if p.canInsert(o, after: nil) {
            p.insert(o, after: nil)
        } else {
            unut(o)
        }
    }

    private func unut(_ o: AVPlayerItem) {
        let kimlik = ObjectIdentifier(o)
        ogeGozlem[kimlik]?.invalidate()
        ogeGozlem[kimlik] = nil
        ogeSira[kimlik] = nil
    }

    private func bitti(_ o: AVPlayerItem, _ k: Int) {
        unut(o)
        guard let v = veri, calar != nil else { return }
        let yeni = k + 1
        if yeni >= v.sure.count {
            durdur()
            return
        }
        sira = yeni
        sirayaEkle(v, yeni + 1)
    }

    private func hataVer() {
        durdur()
        hata = true
    }

    private func birak() {
        if let b = bitisGozlem { NotificationCenter.default.removeObserver(b) }
        bitisGozlem = nil
        if let h = hataGozlem { NotificationCenter.default.removeObserver(h) }
        hataGozlem = nil
        for g in ogeGozlem.values { g.invalidate() }
        ogeGozlem = [:]
        ogeSira = [:]
        calar?.pause()
        calar?.removeAllItems()
        calar = nil
    }
}

// ───────────────────────── Bugün okunan ─────────────────────────

/// Bugün sırayla çevrilen mushaf sayfası sayısı.
func kuranBugunOkunan() -> Int {
    let ud = Ayar.s.ud
    return ud.string(forKey: "okunanGun") == isoTarih() ? ud.integer(forKey: "okunanSayi") : 0
}

func kuranBugunOkunanArtir() {
    let n = kuranBugunOkunan() + 1
    Ayar.s.ud.set(isoTarih(), forKey: "okunanGun")
    Ayar.s.sayiYaz("okunanSayi", n)
}

// ───────────────────────── Kelime kelime anlam ─────────────────────────

struct KelimeAnlami: Hashable {
    let arapca: String
    let anlam: String
}

/// Kelime kelime anlam: quran.com'dan ayet açıldığında indirilir (internet gerekir).
enum KelimeDeposu {
    private static var onbellek: [String: [KelimeAnlami]] = [:]
    /// quran.com'un Türkçe çevirisinde eksik kalıp İngilizce gelen kelimelerin Türkçesi ("sure:ayet:sıra").
    private static var trEk: [String: String]? = nil
    private static let kilit = NSLock()

    static func hazirla() {
        kilit.lock(); defer { kilit.unlock() }
        if trEk != nil { return }
        var m: [String: String] = [:]
        if let yol = Bundle.main.url(forResource: "kelime_tr", withExtension: "txt"),
           let ham = try? String(contentsOf: yol, encoding: .utf8) {
            let temiz = ham.contains("\r") ? ham.replacingOccurrences(of: "\r", with: "") : ham
            m.reserveCapacity(9000)
            for satir in temiz.split(separator: "\n", omittingEmptySubsequences: true) {
                let p = satir.split(separator: "\t", maxSplits: 1, omittingEmptySubsequences: false)
                if p.count == 2 && !p[0].isEmpty { m[String(p[0])] = String(p[1]) }
            }
        }
        trEk = m
    }

    private static func onbellekOku(_ anahtar: String) -> [KelimeAnlami]? {
        kilit.lock(); defer { kilit.unlock() }
        return onbellek[anahtar]
    }

    private static func onbellekYaz(_ anahtar: String, _ l: [KelimeAnlami]) {
        kilit.lock(); defer { kilit.unlock() }
        onbellek[anahtar] = l
    }

    private static func trEkOku(_ anahtar: String) -> String? {
        kilit.lock(); defer { kilit.unlock() }
        return trEk?[anahtar]
    }

    static func getir(_ sure: Int, _ ayet: Int) async throws -> [KelimeAnlami] {
        let uygDil = Ayar.s.dil
        let dil = uygDil == "ar" ? "en" : uygDil
        let anahtar = "\(dil):\(sure):\(ayet)"
        if let o = onbellekOku(anahtar) { return o }
        hazirla()
        let govde = try await httpGet("https://api.quran.com/api/v4/verses/by_key/\(sure):\(ayet)?words=true&language=\(dil)&word_fields=text_qpc_hafs")
        guard let kok = (try? JSONSerialization.jsonObject(with: govde)) as? [String: Any],
              let verse = kok["verse"] as? [String: Any],
              let dizi = verse["words"] as? [[String: Any]] else { throw AgHatasi.bos }
        var l: [KelimeAnlami] = []
        for w in dizi {
            if (w["char_type_name"] as? String) != "word" { continue }
            let ceviri = w["translation"] as? [String: Any]
            var anlam = (ceviri?["text"] as? String) ?? ""
            if dil == "tr" && (ceviri?["language_name"] as? String) != "turkish" {
                anlam = trEkOku("\(sure):\(ayet):\(l.count)") ?? anlam
            }
            l.append(KelimeAnlami(arapca: (w["text_qpc_hafs"] as? String) ?? "", anlam: anlam))
        }
        onbellekYaz(anahtar, l)
        return l
    }
}

// ───────────────────────── Hatim ve yer imleri ─────────────────────────

/// Hatim ilerlemesi ve yer imleri.
struct YerImiPenceresi: View {
    let v: Mushaf.Veri
    let sayfa: Int
    let hatim: Int
    let onHatim: (Int) -> Void
    let onKapat: () -> Void
    let onGit: (Int) -> Void

    @EnvironmentObject var ayar: Ayar
    @State private var imler: [Int]
    @State private var hatimSayisi: Int

    init(v: Mushaf.Veri, sayfa: Int, hatim: Int, onHatim: @escaping (Int) -> Void,
         onKapat: @escaping () -> Void, onGit: @escaping (Int) -> Void) {
        self.v = v
        self.sayfa = sayfa
        self.hatim = hatim
        self.onHatim = onHatim
        self.onKapat = onKapat
        self.onGit = onGit
        _imler = State(initialValue: Ayar.s.yerImleri)
        _hatimSayisi = State(initialValue: Ayar.s.sayi("hatimSayisi", 0))
    }

    var body: some View {
        Pencere(onKapat: onKapat) {
            Text(c("Hatim ve yer imleri", "Khatm and bookmarks")).font(yazi(18, .bold)).foregroundColor(Metin)
            hatimBolumu.padding(.top, 10)
            Ayirici().padding(.vertical, 12)
            yerImiBolumu
            HStack {
                Spacer(minLength: 0)
                KuranKapatDugmesi(eylem: onKapat)
            }
            .padding(.top, 8)
        }
    }

    private var hatimOzeti: String {
        if hatim >= MUSHAF_SAYFA { return c("Hatim tamamlandı", "Khatm completed") }
        let yuzde = hatim * 100 / MUSHAF_SAYFA
        return c("Hatim: sayfa \(hatim) / \(MUSHAF_SAYFA) · %\(yuzde)", "Khatm: page \(hatim) / \(MUSHAF_SAYFA) · \(yuzde)%")
    }

    private var okunanOzeti: String {
        let okunan = kuranBugunOkunan()
        return c("Bugün okunan: \(okunan) sayfa · Tamamlanan hatim: \(hatimSayisi)", "Read today: \(okunan) pages · Khatms completed: \(hatimSayisi)")
    }

    private var hatimBolumu: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(hatimOzeti).font(yazi(15, .bold)).foregroundColor(Metin)
            KuranIlerleme(oran: Double(hatim) / Double(MUSHAF_SAYFA), yukseklik: 6).padding(.vertical, 6)
            Text(okunanOzeti).font(yazi(13)).foregroundColor(Soluk)
            Text(c("Sayfaları sırayla çevirdikçe hatim ilerler.", "The khatm advances as you turn pages in order."))
                .font(yazi(12)).foregroundColor(Soluk)
            HStack(spacing: 8) {
                PencereDugmesi(ad: c("Hatim yerine git", "Go to khatm page"), genis: true) {
                    onGit(min(max(hatim, 1), MUSHAF_SAYFA))
                }
                PencereDugmesi(ad: c("Hatim yerim bu sayfa", "Set khatm here"), genis: true) {
                    onHatim(sayfa)
                }
            }
            .padding(.top, 8)
            PencereDugmesi(ad: hatim >= MUSHAF_SAYFA ? c("Yeni hatim başlat", "Start a new khatm") : c("Hatmi baştan başlat", "Restart khatm"), genis: true) {
                if hatim >= MUSHAF_SAYFA {
                    hatimSayisi += 1
                    ayar.sayiYaz("hatimSayisi", hatimSayisi)
                }
                onHatim(0)
            }
            .padding(.top, 8)
        }
    }

    private var yerImiBolumu: some View {
        let imli = imler.contains(sayfa)
        return VStack(alignment: .leading, spacing: 0) {
            PencereDugmesi(ad: imli ? c("★ Bu sayfanın yer imini kaldır", "★ Remove bookmark from this page") : c("☆ Bu sayfayı yer imlerine ekle", "☆ Bookmark this page"),
                           dolu: !imli, genis: true) {
                imleriYaz(imli ? imler.filter { $0 != sayfa } : (imler + [sayfa]).sorted())
            }
            if imler.isEmpty {
                Text(c("Henüz yer imi yok.", "No bookmarks yet.")).font(yazi(13)).foregroundColor(Soluk).padding(.top, 10)
            } else {
                KuranSinirliKaydir(azami: kuranPencereBoyu(230, diger: 520)) {
                    VStack(spacing: 0) {
                        ForEach(imler, id: \.self) { p in
                            yerImiSatiri(p)
                        }
                    }
                }
            }
        }
    }

    private func imleriYaz(_ yeni: [Int]) {
        imler = yeni
        ayar.yerImleri = yeni
    }

    private func yerImiSatiri(_ p: Int) -> some View {
        let i = v.ilk(p)
        let alt = sureBaslik(SURE_ADLARI[v.sure[i] - 1]) + c(" · Cüz \(v.cuz[i])", " · Juz \(v.cuz[i])")
        return VStack(spacing: 0) {
            HStack(spacing: 0) {
                Button { onGit(p) } label: {
                    VStack(alignment: .leading, spacing: 0) {
                        Text(c("Sayfa \(p)", "Page \(p)")).font(yazi(16)).foregroundColor(Metin)
                        Text(alt).font(yazi(12)).foregroundColor(Soluk).lineLimit(1)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 10)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                Button { imleriYaz(imler.filter { $0 != p }) } label: {
                    Image(systemName: "xmark").font(.system(size: 14, weight: .medium)).foregroundColor(Soluk)
                        .frame(width: 40, height: 40)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(c("Sil", "Delete"))
            }
            Ayirici()
        }
    }
}

// ───────────────────────── Ayet penceresi ─────────────────────────

/// Sağdan sola dizilen, satıra sığmayınca alta geçen kutular (kelime kelime anlam için).
private struct AkisDuzeni: Layout {
    var aralik: CGFloat = 6

    private func olculer(_ en: CGFloat, _ altlar: Subviews) -> [CGSize] {
        let teklif = ProposedViewSize(width: en.isFinite ? en : nil, height: nil)
        var l: [CGSize] = []
        l.reserveCapacity(altlar.count)
        for a in altlar { l.append(a.sizeThatFits(teklif)) }
        return l
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let en = proposal.width ?? CGFloat.infinity
        var x: CGFloat = 0
        var y: CGFloat = 0
        var satirBoyu: CGFloat = 0
        var enGenis: CGFloat = 0
        for o in olculer(en, subviews) {
            if x > 0 && x + o.width > en {
                y += satirBoyu + aralik
                x = 0
                satirBoyu = 0
            }
            x += o.width
            enGenis = max(enGenis, x)
            x += aralik
            satirBoyu = max(satirBoyu, o.height)
        }
        return CGSize(width: en.isFinite ? en : enGenis, height: y + satirBoyu)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let en = bounds.width
        let l = olculer(en, subviews)
        var x: CGFloat = 0
        var y: CGFloat = 0
        var satirBoyu: CGFloat = 0
        for i in 0..<l.count {
            let o = l[i]
            if x > 0 && x + o.width > en {
                y += satirBoyu + aralik
                x = 0
                satirBoyu = 0
            }
            let nokta = CGPoint(x: bounds.maxX - x - o.width, y: bounds.minY + y)
            subviews[i].place(at: nokta, anchor: .topLeading, proposal: ProposedViewSize(width: o.width, height: o.height))
            x += o.width + aralik
            satirBoyu = max(satirBoyu, o.height)
        }
    }
}

/// Ayet sesini okuyan hafız.
private struct AyetOkuyucuSecici: View {
    @EnvironmentObject var ayar: Ayar

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(c("Okuyucu", "Reciter")).font(yazi(13)).foregroundColor(Soluk).padding(.leading, 4)
            AcilirSecim(secili: ayar.okuyucu, secenekler: OKUYUCULAR) { kod in
                ayar.okuyucu = kod
                AyetCalar.s.durdur()
            }
        }
        .padding(.vertical, 6)
    }
}

/// Arapça sayfada bir ayete dokununca açılır: ayet, kelime kelime anlam, meal ve buradan dinleme.
struct AyetPenceresi: View {
    let v: Mushaf.Veri
    let sira: Int
    let onKapat: () -> Void

    @EnvironmentObject var ayar: Ayar
    /// nil: yükleniyor, "": meal indirilmemiş
    @State private var meal: String? = nil
    @State private var kelimeler: [KelimeAnlami]? = nil

    init(v: Mushaf.Veri, sira: Int, onKapat: @escaping () -> Void) {
        self.v = v
        self.sira = sira
        self.onKapat = onKapat
    }

    private var sure: Int { v.sure[sira] }
    private var ayet: Int { v.ayet[sira] }

    var body: some View {
        Pencere(onKapat: onKapat) {
            Text(sureBaslik(SURE_ADLARI[sure - 1]) + " · \(sure):\(ayet)").font(yazi(14, .bold)).foregroundColor(Yesil)
            KuranSinirliKaydir(azami: kuranPencereBoyu(470, diger: 420)) { icerik }
                .padding(.top, 10)
            AyetOkuyucuSecici().padding(.top, 12)
            altSatir
        }
        .task(id: "\(sira)#\(ayar.meal)") { await mealYukle() }
        .task(id: "\(sira)#\(ayar.dil)") { await kelimeYukle() }
    }

    @MainActor
    private func mealYukle() async {
        let kod = ayar.meal
        let s = sure
        let a = ayet
        let m = await Task.detached { () -> String in
            let d = MealDeposu.al(kod)
            return d.hazir() ? d.ayetMeali(s, a) : ""
        }.value
        if Task.isCancelled { return }
        meal = m
    }

    @MainActor
    private func kelimeYukle() async {
        let s = sure
        let a = ayet
        let l = (try? await KelimeDeposu.getir(s, a)) ?? []
        if Task.isCancelled { return }
        kelimeler = l
    }

    private var icerik: some View {
        VStack(alignment: .leading, spacing: 0) {
            MushafArapcaMetin(v.metin[sira], boyut: 24, hat: v.hat)
            Text(c("KELİME KELİME", "WORD BY WORD")).font(yazi(12, .bold)).foregroundColor(Soluk)
                .padding(.top, 12).padding(.bottom, 6)
            kelimeBolumu
            mealBolumu.padding(.top, 14)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder
    private var kelimeBolumu: some View {
        if let k = kelimeler {
            if k.isEmpty {
                Text(c("Kelime anlamları için internet bağlantısı gerekir.", "Word meanings need an internet connection."))
                    .font(yazi(13)).foregroundColor(Soluk)
            } else {
                AkisDuzeni(aralik: 6) {
                    ForEach(0..<k.count, id: \.self) { i in
                        kelimeKutusu(k[i])
                    }
                }
                .frame(maxWidth: .infinity)
            }
        } else {
            ProgressView().tint(Yesil)
        }
    }

    private func kelimeKutusu(_ k: KelimeAnlami) -> some View {
        VStack(spacing: 2) {
            Text(k.arapca).font(arapcaYazi(22, hat: 0)).foregroundColor(Metin)
            Text(k.anlam).font(yazi(12)).foregroundColor(Yesil).multilineTextAlignment(.center)
        }
        .padding(.horizontal, 10).padding(.vertical, 6)
        .background(IkonZemin)
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
    }

    @ViewBuilder
    private var mealBolumu: some View {
        if let m = meal {
            if m.isEmpty {
                Text(c("Bu ayetin mealini görmek için Meal bölümünden meali indirin.", "To see the translation of this verse, download it in the Translation section."))
                    .font(yazi(13)).foregroundColor(Soluk)
            } else {
                VStack(alignment: .leading, spacing: 4) {
                    Text(mealBilgi(ayar.meal).ad.uppercased(with: yerel())).font(yazi(12, .bold)).foregroundColor(Soluk)
                    Text(m).font(yazi(16)).foregroundColor(Metin).lineSpacing(5)
                        .multilineTextAlignment(.leading)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
    }

    private var altSatir: some View {
        HStack(spacing: 0) {
            KuranKapatDugmesi(eylem: onKapat)
            Spacer(minLength: 8)
            PencereDugmesi(ad: c("▶ Buradan dinle", "▶ Listen from here"), dolu: true) {
                AyetCalar.s.baslat(v, sira)
                onKapat()
            }
        }
    }
}
