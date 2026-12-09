import SwiftUI
import UIKit

// ───────────────────────── Mushaf verisi ─────────────────────────

/// Arapça mushaf: Medine mushafı düzeninde 604 sayfa, uygulamaya gömülü metin.
enum Mushaf {
    final class Veri: @unchecked Sendable {
        let sure: [Int]
        let ayet: [Int]
        let cuz: [Int]
        let metin: [String]
        /// sayfaIlk[s]: s. sayfanın ilk ayetinin sırası; sayfaIlk[605] toplam ayet sayısı.
        let sayfaIlk: [Int]
        let sureSayfa: [Int]
        let cuzSayfa: [Int]
        let adlar: [String]
        /// 0: Medine hattı ve imlası, 1: Türkiye'de basılan mushafların imlası.
        let hat: Int
        /// Sure başlarında yazılan besmele (Fâtiha'nın ilk ayeti, numarasız).
        let besmele: String

        init(sure: [Int], ayet: [Int], cuz: [Int], metin: [String], sayfaIlk: [Int],
             sureSayfa: [Int], cuzSayfa: [Int], adlar: [String], hat: Int = 0) {
            self.sure = sure
            self.ayet = ayet
            self.cuz = cuz
            self.metin = metin
            self.sayfaIlk = sayfaIlk
            self.sureSayfa = sureSayfa
            self.cuzSayfa = cuzSayfa
            self.adlar = adlar
            self.hat = hat
            var b = Array((metin.first ?? "").unicodeScalars)
            while let son = b.last, Veri.sonEk(son.value) || son.value == 0xA0 || son.properties.isWhitespace {
                b.removeLast()
            }
            var g = String.UnicodeScalarView()
            g.append(contentsOf: b)
            besmele = String(g)
        }

        /// Ayet sonu işareti ya da Arap rakamı mı?
        static func sonEk(_ k: UInt32) -> Bool { (k >= 0x0660 && k <= 0x0669) || k == 0xFD3E || k == 0xFD3F }

        var bos: Bool { sure.isEmpty }
        var yaziAdi: String { hat == 1 ? "ShaikhHamdullahMushaf" : "KFGQPCHAFSUthmanicScript-Regula" }
        /// Satır aralığının yazı boyutuna oranı; nesih yazı tipi daha yüksek olduğu için farklı.
        var satir: CGFloat { hat == 1 ? 1.9 : 1.85 }

        func uiYazi(_ boyut: CGFloat) -> UIFont { UIFont(name: yaziAdi, size: boyut) ?? UIFont.systemFont(ofSize: boyut) }

        func sureAdi(_ s: Int) -> String { s >= 1 && s <= adlar.count ? adlar[s - 1] : "" }

        /// Sayfanın ilk ayetinin sırası (sınırlar içinde).
        func ilk(_ sayfa: Int) -> Int {
            let p = min(max(sayfa, 1), MUSHAF_SAYFA)
            return min(max(sayfaIlk[p], 0), max(sure.count - 1, 0))
        }

        /// Ayetin metin dizisindeki sırası; bulunamazsa -1.
        func sira(_ s: Int, _ a: Int) -> Int {
            if s < 1 || s > 114 || bos { return -1 }
            var i = ilk(sureSayfa[s])
            while i < sure.count && sure[i] != s { i += 1 }
            let k = i + a - 1
            return (k >= 0 && k < sure.count && sure[k] == s && ayet[k] == a) ? k : -1
        }

        /// Verilen sıradaki ayetin mushaf sayfası.
        func sayfa(_ sira: Int) -> Int {
            var p = 1
            while p < MUSHAF_SAYFA && sayfaIlk[p + 1] <= sira { p += 1 }
            return p
        }
    }

    private static var medine: Veri?
    private static var turk: Veri?
    private static let kilit = NSLock()

    private static func satirlar(_ ad: String) -> [Substring] {
        guard let yol = Bundle.main.url(forResource: ad, withExtension: "txt"),
              let ham = try? String(contentsOf: yol, encoding: .utf8) else { return [] }
        let temiz = ham.contains("\r") ? ham.replacingOccurrences(of: "\r", with: "") : ham
        return temiz.split(separator: "\n", omittingEmptySubsequences: true)
    }

    /// Seçilen hatta göre veri: 1 ise Türk imlalı metin, değilse Medine. Ana iş parçacığı dışında çağrılmalıdır.
    static func yukle(_ hat: Int) -> Veri {
        kilit.lock(); defer { kilit.unlock() }
        let m = medineYukle()
        if hat != 1 { return m }
        if let t = turk { return t }
        var metin = [String](repeating: "", count: m.metin.count)
        var i = 0
        for s in satirlar("mushaf_tr") {
            if i >= metin.count { break }
            // Ayet sonu işareti ve numarası (Arap rakamlarıyla) eklenir.
            var no = ""
            for r in String(m.ayet[i]).unicodeScalars {
                if let k = Unicode.Scalar(0x0660 + (r.value - 48)) { no.unicodeScalars.append(k) }
            }
            metin[i] = String(s) + "\u{00A0}\u{FD3F}" + no + "\u{FD3E}"
            i += 1
        }
        let adlar = satirlar("sure_tr").filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }.map { "سُورَةُ " + String($0) }
        let t = Veri(sure: m.sure, ayet: m.ayet, cuz: m.cuz, metin: metin, sayfaIlk: m.sayfaIlk,
                     sureSayfa: m.sureSayfa, cuzSayfa: m.cuzSayfa, adlar: adlar, hat: 1)
        turk = t
        return t
    }

    /// Kilit tutulurken çağrılır.
    private static func medineYukle() -> Veri {
        if let v = medine { return v }
        var sure: [Int] = []
        var ayet: [Int] = []
        var cuz: [Int] = []
        var metin: [String] = []
        sure.reserveCapacity(6236); ayet.reserveCapacity(6236); cuz.reserveCapacity(6236); metin.reserveCapacity(6236)
        var sayfaIlk = [Int](repeating: -1, count: MUSHAF_SAYFA + 2)
        var sureSayfa = [Int](repeating: 0, count: 115)
        var cuzSayfa = [Int](repeating: 0, count: 31)
        for s in satirlar("mushaf") {
            let p = s.split(separator: "\t", maxSplits: 4, omittingEmptySubsequences: false)
            if p.count < 5 { continue }
            guard let su = Int(p[0]), let ay = Int(p[1]), let sayfa = Int(p[2]), let cu = Int(p[3]) else { continue }
            if su < 1 || su > 114 || cu < 1 || cu > 30 || sayfa < 1 || sayfa > MUSHAF_SAYFA { continue }
            let i = sure.count
            sure.append(su); ayet.append(ay); cuz.append(cu); metin.append(String(p[4]))
            if sayfaIlk[sayfa] < 0 { sayfaIlk[sayfa] = i }
            if sureSayfa[su] == 0 { sureSayfa[su] = sayfa }
            if cuzSayfa[cu] == 0 { cuzSayfa[cu] = sayfa }
        }
        sayfaIlk[MUSHAF_SAYFA + 1] = sure.count
        // Verisi olmayan sayfa kalırsa (beklenmez) boş aralık olarak işaretlenir.
        var p = MUSHAF_SAYFA
        while p >= 0 {
            if sayfaIlk[p] < 0 { sayfaIlk[p] = sayfaIlk[p + 1] }
            p -= 1
        }
        let adlar = satirlar("sure_ar").filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }.map { String($0) }
        let v = Veri(sure: sure, ayet: ayet, cuz: cuz, metin: metin, sayfaIlk: sayfaIlk,
                     sureSayfa: sureSayfa, cuzSayfa: cuzSayfa, adlar: adlar, hat: 0)
        medine = v
        return v
    }
}

/// Kayıtlı Arapça yazı seçimi: 1 Türk imlası (varsayılan), 0 Medine hattı.
func mushafHatSecimi() -> Int { Ayar.s.sayi("mushafHat", 1) == 1 ? 1 : 0 }

// ───────────────────────── Sayfa metni (UIKit) ─────────────────────────

private func skalerMetin(_ s: ArraySlice<Unicode.Scalar>) -> String {
    var g = String.UnicodeScalarView()
    g.append(contentsOf: s)
    return String(g)
}

/// Sayfanın biçimli metni ve ayet aralıkları: (başlangıç, bitiş, ayet sırası) — UTF-16 konumlarıyla.
private func mushafSayfaMetni(_ v: Mushaf.Veri, _ sayfa: Int, boyut: CGFloat, renk: UIColor, vurgu: UIColor)
    -> (NSMutableAttributedString, [(Int, Int, Int)]) {
    var araliklar: [(Int, Int, Int)] = []
    let b = NSMutableAttributedString()
    if v.bos || sayfa < 1 || sayfa > MUSHAF_SAYFA { return (b, araliklar) }
    let font = v.uiYazi(boyut)
    let satirBoyu = boyut * v.satir

    let govde = NSMutableParagraphStyle()
    govde.alignment = .justified
    govde.baseWritingDirection = .rightToLeft
    govde.minimumLineHeight = satirBoyu
    govde.maximumLineHeight = satirBoyu

    let orta = NSMutableParagraphStyle()
    orta.alignment = .center
    orta.baseWritingDirection = .rightToLeft
    orta.minimumLineHeight = satirBoyu
    orta.maximumLineHeight = satirBoyu

    let duz: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: renk, .paragraphStyle: govde]
    let isaret: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: vurgu, .paragraphStyle: govde]
    let ortaDuz: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: renk, .paragraphStyle: orta]
    let baslik: [NSAttributedString.Key: Any] = [
        .font: font, .foregroundColor: vurgu, .paragraphStyle: orta,
        .strokeColor: vurgu, .strokeWidth: NSNumber(value: -2.0)
    ]

    var govdeAcik = false
    let bas0 = max(v.sayfaIlk[sayfa], 0)
    let son0 = min(v.sayfaIlk[sayfa + 1], v.sure.count)
    if bas0 >= son0 { return (b, araliklar) }
    for i in bas0..<son0 {
        if v.ayet[i] == 1 {
            if govdeAcik {
                b.append(NSAttributedString(string: "\n", attributes: duz))
                govdeAcik = false
            }
            let ad = v.sureAdi(v.sure[i])
            let adMetni = v.hat == 1 ? ad : "۞ " + ad + " ۞"
            b.append(NSAttributedString(string: adMetni + "\n", attributes: baslik))
            if v.sure[i] != 1 && v.sure[i] != 9 {
                b.append(NSAttributedString(string: v.besmele + "\n", attributes: ortaDuz))
            }
        }
        if !govdeAcik {
            govdeAcik = true
        } else {
            b.append(NSAttributedString(string: " ", attributes: duz))
        }
        let bas = b.length
        let skalerler = Array(v.metin[i].unicodeScalars)
        var k = skalerler.count
        while k > 0 && Mushaf.Veri.sonEk(skalerler[k - 1].value) { k -= 1 }
        b.append(NSAttributedString(string: skalerMetin(skalerler[0..<k]), attributes: duz))
        if k < skalerler.count {
            b.append(NSAttributedString(string: skalerMetin(skalerler[k..<skalerler.count]), attributes: isaret))
        }
        araliklar.append((bas, b.length, i))
    }
    return (b, araliklar)
}

/// Metnin verilen genişlikte kapladığı yükseklik (UITextView ile aynı TextKit düzeni).
private func mushafMetinBoyu(_ m: NSAttributedString, _ en: CGFloat) -> CGFloat {
    let depo = NSTextStorage(attributedString: m)
    let duzen = NSLayoutManager()
    let kap = NSTextContainer(size: CGSize(width: en, height: CGFloat.greatestFiniteMagnitude))
    kap.lineFragmentPadding = 0
    duzen.addTextContainer(kap)
    depo.addLayoutManager(duzen)
    duzen.ensureLayout(for: kap)
    return ceil(duzen.usedRect(for: kap).height)
}

/// Bir mushaf sayfasını çizen görünüm: iki yana yaslı, sayfaya sığacak boyutta; dokunulan ayeti bildirir.
private final class MushafSayfaKutusu: UIView {
    var onAyet: ((Int) -> Void)?
    var onOlcek: ((CGFloat) -> Void)?

    private let metinGorunumu = UITextView(usingTextLayoutManager: false)
    private var veri: Mushaf.Veri?
    private var sayfa = 0
    private var buyut: CGFloat = 1
    private var calan = -1
    private var tema = -1
    private var renk = UIColor.label
    private var vurgu = UIColor.systemGreen
    private var calanZemin = UIColor.clear

    private var araliklar: [(Int, Int, Int)] = []
    private var sigmaImza = ""
    private var sigan: CGFloat = 17
    private var metinImza = ""
    private var calanIsli = -1

    private let ustBosluk: CGFloat = 6
    private let altBosluk: CGFloat = 2

    override init(frame: CGRect) {
        super.init(frame: frame)
        kur()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        kur()
    }

    private func kur() {
        backgroundColor = .clear
        metinGorunumu.backgroundColor = .clear
        metinGorunumu.isEditable = false
        metinGorunumu.isSelectable = false
        metinGorunumu.isScrollEnabled = true
        metinGorunumu.alwaysBounceVertical = false
        metinGorunumu.showsVerticalScrollIndicator = false
        metinGorunumu.showsHorizontalScrollIndicator = false
        metinGorunumu.contentInsetAdjustmentBehavior = .never
        metinGorunumu.adjustsFontForContentSizeCategory = false
        metinGorunumu.textContainerInset = UIEdgeInsets(top: ustBosluk, left: 0, bottom: altBosluk, right: 0)
        metinGorunumu.textContainer.lineFragmentPadding = 0
        metinGorunumu.clipsToBounds = false
        metinGorunumu.accessibilityTraits = .staticText
        addSubview(metinGorunumu)
        let dokunma = UITapGestureRecognizer(target: self, action: #selector(dokundu(_:)))
        metinGorunumu.addGestureRecognizer(dokunma)
        let tutam = UIPinchGestureRecognizer(target: self, action: #selector(tutamDegisti(_:)))
        addGestureRecognizer(tutam)
    }

    func ayarla(_ v: Mushaf.Veri, sayfa: Int, buyut: CGFloat, calan: Int, tema: Int,
                renk: UIColor, vurgu: UIColor, calanZemin: UIColor) {
        self.veri = v
        self.sayfa = sayfa
        self.buyut = buyut
        self.calan = calan
        self.tema = tema
        self.renk = renk
        self.vurgu = vurgu
        self.calanZemin = calanZemin
        guncelle()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        if metinGorunumu.frame != bounds { metinGorunumu.frame = bounds }
        guncelle()
    }

    private func guncelle() {
        guard let v = veri, !v.bos, sayfa >= 1, sayfa <= MUSHAF_SAYFA else { return }
        let en = bounds.width
        let boy = bounds.height - ustBosluk - altBosluk
        if en < 40 || boy < 40 { return }
        let sKey = "\(v.hat)|\(sayfa)|\(Int(en * 2))|\(Int(boy * 2))"
        if sKey != sigmaImza {
            sigan = sigdir(v, en, boy)
            sigmaImza = sKey
        }
        let mKey = sKey + "|\(Int(buyut * 1000))|\(tema)"
        if mKey != metinImza {
            metinImza = mKey
            let eskiBoy = max(metinGorunumu.contentSize.height, 1)
            let oran = max(0, metinGorunumu.contentOffset.y) / eskiBoy
            let sonuc = mushafSayfaMetni(v, sayfa, boyut: sigan * buyut, renk: renk, vurgu: vurgu)
            araliklar = sonuc.1
            metinGorunumu.attributedText = sonuc.0
            calanIsli = -1
            hizala(oran)
        }
        if calan != calanIsli { calanBoya() }
    }

    /// Sayfaya sığan en büyük yazı boyutu (yarım puan adımlarla, 10–30 puan).
    private func sigdir(_ v: Mushaf.Veri, _ en: CGFloat, _ boy: CGFloat) -> CGFloat {
        var alt = 20
        var ust = 60
        while alt < ust {
            let o = (alt + ust + 1) / 2
            let m = mushafSayfaMetni(v, sayfa, boyut: CGFloat(o) / 2, renk: renk, vurgu: vurgu).0
            if mushafMetinBoyu(m, en) <= boy {
                alt = o
            } else {
                ust = o - 1
            }
        }
        return CGFloat(alt) / 2
    }

    /// Sayfa görünümden kısaysa dikeyde ortalar; büyütülmüşse kaydırma konumunu korur.
    private func hizala(_ oran: CGFloat) {
        let duzen = metinGorunumu.layoutManager
        let kap = metinGorunumu.textContainer
        duzen.ensureLayout(for: kap)
        let h = ceil(duzen.usedRect(for: kap).height) + ustBosluk + altBosluk
        let bosluk = max(0, (bounds.height - h) / 2)
        metinGorunumu.contentInset = UIEdgeInsets(top: bosluk, left: 0, bottom: 0, right: 0)
        let azami = max(0, h - bounds.height)
        let y = bosluk > 0 ? -bosluk : min(azami, oran * h)
        metinGorunumu.contentOffset = CGPoint(x: 0, y: y)
    }

    /// Çalan ayetin zeminini boyar.
    private func calanBoya() {
        let depo = metinGorunumu.textStorage
        let tum = NSRange(location: 0, length: depo.length)
        depo.beginEditing()
        depo.removeAttribute(.backgroundColor, range: tum)
        if calan >= 0, let a = araliklar.first(where: { $0.2 == calan }), a.1 <= depo.length, a.1 > a.0 {
            depo.addAttribute(.backgroundColor, value: calanZemin, range: NSRange(location: a.0, length: a.1 - a.0))
        }
        depo.endEditing()
        calanIsli = calan
    }

    @objc private func dokundu(_ g: UITapGestureRecognizer) {
        if g.state != .ended { return }
        var p = g.location(in: metinGorunumu)
        p.x -= metinGorunumu.textContainerInset.left
        p.y -= metinGorunumu.textContainerInset.top
        let duzen = metinGorunumu.layoutManager
        let kap = metinGorunumu.textContainer
        let kullanilan = duzen.usedRect(for: kap)
        if p.y < -6 || p.y > kullanilan.maxY + 6 { return }
        var kesir: CGFloat = 0
        let konum = duzen.characterIndex(for: p, in: kap, fractionOfDistanceBetweenInsertionPoints: &kesir)
        if let a = araliklar.first(where: { konum >= $0.0 && konum < $0.1 }) {
            onAyet?(a.2)
        }
    }

    @objc private func tutamDegisti(_ g: UIPinchGestureRecognizer) {
        if g.state == .changed {
            let z = g.scale
            g.scale = 1
            if z > 0 && z != 1 { onOlcek?(z) }
        }
    }
}

private struct MushafSayfaGorunumu: UIViewRepresentable {
    let veri: Mushaf.Veri
    let sayfa: Int
    let buyut: CGFloat
    let calan: Int
    let tema: Int
    let onAyet: (Int) -> Void
    let onOlcek: (CGFloat) -> Void

    func makeUIView(context: Context) -> MushafSayfaKutusu {
        MushafSayfaKutusu(frame: .zero)
    }

    func updateUIView(_ kutu: MushafSayfaKutusu, context: Context) {
        kutu.onAyet = onAyet
        kutu.onOlcek = onOlcek
        kutu.ayarla(veri, sayfa: sayfa, buyut: buyut, calan: calan, tema: tema,
                    renk: UIColor(Metin), vurgu: UIColor(Yesil), calanZemin: UIColor(YesilAcik))
    }
}

/// Çerçeveli mushaf sayfası.
private struct MushafSayfasi: View {
    let veri: Mushaf.Veri
    let sayfa: Int
    let buyut: CGFloat
    let calan: Int
    let tema: Int
    let onAyet: (Int) -> Void
    let onOlcek: (CGFloat) -> Void

    var body: some View {
        MushafSayfaGorunumu(veri: veri, sayfa: sayfa, buyut: buyut, calan: calan, tema: tema, onAyet: onAyet, onOlcek: onOlcek)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding(.horizontal, 14).padding(.vertical, 10)
            .background(KartRengi)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Cizgi, lineWidth: 1))
            .padding(.horizontal, 2)
    }
}

// ───────────────────────── Küçük ortak parçalar ─────────────────────────

/// Pencere içindeki kaydırılan bölümün en fazla yüksekliği: küçük ekranlarda pencere taşmasın diye kısılır.
func kuranPencereBoyu(_ azami: CGFloat, diger: CGFloat) -> CGFloat {
    max(120, min(azami, UIScreen.main.bounds.height - diger))
}

/// İçerik `azami` yükseklikten kısaysa olduğu gibi, uzunsa kaydırılarak gösterilir.
struct KuranSinirliKaydir<Icerik: View>: View {
    let azami: CGFloat
    let icerik: () -> Icerik

    init(azami: CGFloat, @ViewBuilder icerik: @escaping () -> Icerik) {
        self.azami = azami
        self.icerik = icerik
    }

    var body: some View {
        ViewThatFits(in: .vertical) {
            icerik()
            ScrollView { icerik() }
        }
        .frame(maxHeight: azami)
    }
}

/// İnce ilerleme çubuğu.
struct KuranIlerleme: View {
    let oran: Double
    var yukseklik: CGFloat = 3

    init(oran: Double, yukseklik: CGFloat = 3) {
        self.oran = oran
        self.yukseklik = yukseklik
    }

    var body: some View {
        GeometryReader { g in
            ZStack(alignment: .leading) {
                Rectangle().fill(Cizgi)
                Rectangle().fill(Yesil).frame(width: g.size.width * CGFloat(min(max(oran, 0), 1)))
            }
        }
        .frame(height: yukseklik)
        .clipShape(Capsule())
    }
}

/// Pencerelerin "Kapat" yazı düğmesi.
struct KuranKapatDugmesi: View {
    let eylem: () -> Void

    init(eylem: @escaping () -> Void) { self.eylem = eylem }

    var body: some View {
        Button(action: eylem) {
            Text(c("Kapat", "Close")).font(yazi(14, .bold)).foregroundColor(Yesil)
                .padding(.horizontal, 12).padding(.vertical, 10)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

/// İki seçenekli küçük geçiş düğmesinin bir parçası.
private struct GecisParcasi: View {
    let ad: String
    let secili: Bool
    let boyut: CGFloat
    let yatay: CGFloat
    let dikey: CGFloat
    let kose: CGFloat
    let eylem: () -> Void

    var body: some View {
        Button(action: eylem) {
            Text(ad).font(yazi(boyut, secili ? .bold : .medium)).foregroundColor(secili ? Color.white : Metin).lineLimit(1)
                .padding(.horizontal, yatay).padding(.vertical, dikey)
                .background(secili ? Yesil : Color.clear)
                .clipShape(RoundedRectangle(cornerRadius: kose, style: .continuous))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

/// Arapça yazı seçimi: Türkiye'de alışılan imla ya da Medine hattı.
struct HatSecici: View {
    let hat: Int
    let onDegis: (Int) -> Void

    init(hat: Int, onDegis: @escaping (Int) -> Void) {
        self.hat = hat
        self.onDegis = onDegis
    }

    var body: some View {
        HStack(spacing: 0) {
            GecisParcasi(ad: c("Türk", "Turkish"), secili: hat == 1, boyut: 13, yatay: 12, dikey: 6, kose: 8) {
                if hat != 1 { onDegis(1) }
            }
            GecisParcasi(ad: c("Medine", "Madinah"), secili: hat != 1, boyut: 13, yatay: 12, dikey: 6, kose: 8) {
                if hat == 1 { onDegis(0) }
            }
        }
        .padding(3)
        .background(IkonZemin)
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
    }
}

/// Meal / Arapça geçiş düğmesi.
struct KuranModSecici: View {
    let arapca: Bool
    var dar: Bool = false
    let onDegis: (Bool) -> Void

    init(arapca: Bool, dar: Bool = false, onDegis: @escaping (Bool) -> Void) {
        self.arapca = arapca
        self.dar = dar
        self.onDegis = onDegis
    }

    var body: some View {
        HStack(spacing: 0) {
            GecisParcasi(ad: c("Meal", "Translation"), secili: !arapca, boyut: 14, yatay: dar ? 12 : 18, dikey: 8, kose: 10) {
                if arapca { onDegis(false) }
            }
            GecisParcasi(ad: c("Arapça", "Arabic"), secili: arapca, boyut: 14, yatay: dar ? 12 : 18, dikey: 8, kose: 10) {
                if !arapca { onDegis(true) }
            }
        }
        .padding(3)
        .background(IkonZemin)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

// ───────────────────────── Mushaf ekranı ─────────────────────────

struct MushafEkrani: View {
    let onMeal: () -> Void

    @EnvironmentObject var ayar: Ayar
    @EnvironmentObject var gezinti: Gezinti
    @ObservedObject private var calar = AyetCalar.s
    @State private var veri: Mushaf.Veri? = nil
    @State private var sayfa: Int
    @State private var buyut: CGFloat
    @State private var gitAcik = false
    @State private var imAcik = false
    @State private var seciliAyet = -1

    init(onMeal: @escaping () -> Void) {
        self.onMeal = onMeal
        let istek = Gezinti.s.mushafSayfa
        let ilk = istek > 0 ? istek : Ayar.s.sayi("mushafSayfa", 1)
        _sayfa = State(initialValue: min(max(ilk, 1), MUSHAF_SAYFA))
        let ud = Ayar.s.ud
        let kayitli = ud.object(forKey: "mushafBuyut") == nil ? 1.0 : ud.double(forKey: "mushafBuyut")
        _buyut = State(initialValue: CGFloat(min(max(kayitli, 1.0), 3.0)))
    }

    private var hat: Int { ayar.sayi("mushafHat", 1) == 1 ? 1 : 0 }
    private var tam: Bool { gezinti.tamEkran }

    var body: some View {
        VStack(spacing: 0) {
            ustBolum
            if let v = veri, !v.bos {
                sayfaAlani(v)
            } else {
                ProgressView().tint(Yesil).frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .padding(.horizontal, 12).padding(.top, tam ? 4 : 12)
        .overlay { pencereler }
        .task(id: hat) {
            let h = hat
            let v = await Task.detached { Mushaf.yukle(h) }.value
            veri = v
        }
        .task(id: buyut) {
            let b = buyut
            try? await Task.sleep(nanoseconds: 400_000_000)
            if Task.isCancelled { return }
            Ayar.s.ud.set(Double(b), forKey: "mushafBuyut")
        }
        .onAppear {
            istekIsle()
            sayfaDegisti(sayfa)
        }
        .onChange(of: gezinti.mushafSayfa) { _ in istekIsle() }
        .onChange(of: sayfa) { p in sayfaDegisti(p) }
        .onChange(of: calar.sira) { s in calanIzle(s) }
        .onChange(of: gezinti.sekme) { s in
            if s != 2 { calar.durdur() }
        }
        .onDisappear {
            calar.durdur()
            if gezinti.tamEkran { gezinti.tamEkran = false }
        }
    }

    // Olaylar

    /// Hatim ekranından istenen sayfaya gider.
    private func istekIsle() {
        let istek = gezinti.mushafSayfa
        if istek <= 0 { return }
        let hedef = min(max(istek, 1), MUSHAF_SAYFA)
        if hedef != sayfa { sayfa = hedef }
        DispatchQueue.main.async { Gezinti.s.mushafSayfa = 0 }
    }

    private func sayfaDegisti(_ p: Int) {
        let onceki = ayar.sayi("mushafSayfa", 1)
        if p != onceki { ayar.ud.set(p, forKey: "mushafSayfa") }
        // Sırayla çevrilen her sayfa bugünkü okumaya ve hatme sayılır.
        if p == onceki + 1 { kuranBugunOkunanArtir() }
        if p == ayar.hatimSayfa + 1 { ayar.hatimSayfa = p }
    }

    private func calanIzle(_ s: Int) {
        guard s >= 0, let v = veri, !v.bos else { return }
        let hedef = v.sayfa(s)
        if hedef != sayfa {
            withAnimation { sayfa = hedef }
        }
    }

    private func git(_ hedef: Int) {
        let h = min(max(hedef, 1), MUSHAF_SAYFA)
        if h != sayfa { sayfa = h }
    }

    private func calDurdur(_ v: Mushaf.Veri) {
        if calar.sira >= 0 {
            calar.durdur()
        } else {
            calar.baslat(v, v.ilk(sayfa))
        }
    }

    private func olcekle(_ z: CGFloat) {
        let yeni = min(max(buyut * z, 1), 3)
        if abs(yeni - buyut) > 0.001 { buyut = yeni }
    }

    // Üst bölüm

    @ViewBuilder
    private var ustBolum: some View {
        if tam {
            tamSatir
        } else {
            ustSatir
            if let v = veri, !v.bos {
                bilgiSatiri(v)
                KuranIlerleme(oran: Double(ayar.hatimSayfa) / Double(MUSHAF_SAYFA))
                    .padding(.horizontal, 6).padding(.bottom, 6)
            }
        }
    }

    private var ustSatir: some View {
        HStack(spacing: 6) {
            KuranModSecici(arapca: true, dar: true) { _ in onMeal() }
            Spacer(minLength: 0)
            buyutEtiketi
            tamDugmesi
            Button { gitAcik = true } label: {
                Text(c("Sureye / sayfaya git", "Go to surah / page"))
                    .font(yazi(16, .bold)).foregroundColor(.white).lineLimit(1).minimumScaleFactor(0.6)
                    .padding(.horizontal, 14).padding(.vertical, 11)
                    .background(Yesil)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
            .buttonStyle(.plain)
        }
    }

    @ViewBuilder
    private var buyutEtiketi: some View {
        if buyut > 1.001 {
            let etiket: String = "%" + String(Int(buyut * 100))
            Button { buyut = 1 } label: {
                Text(etiket).font(yazi(13, .bold)).foregroundColor(Yesil).lineLimit(1)
                    .padding(.horizontal, 6).padding(.vertical, 8)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
    }

    /// Tam ekran okuma: alt sekme çubuğu gizlenir, başlık tek satıra iner.
    private var tamDugmesi: some View {
        Button { gezinti.tamEkran.toggle() } label: {
            Image(systemName: tam ? "arrow.down.right.and.arrow.up.left" : "arrow.up.left.and.arrow.down.right")
                .font(.system(size: 16, weight: .semibold)).foregroundColor(Yesil)
                .frame(width: 36, height: 40)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(c("Tam ekran", "Full screen"))
    }

    private func konumYazisi(_ v: Mushaf.Veri) -> String {
        let i = v.ilk(sayfa)
        return c("Cüz \(v.cuz[i]) · Sayfa \(sayfa)", "Juz \(v.cuz[i]) · Page \(sayfa)")
    }

    private func sureYazisi(_ v: Mushaf.Veri) -> String {
        sureBaslik(SURE_ADLARI[v.sure[v.ilk(sayfa)] - 1])
    }

    private func bilgiSatiri(_ v: Mushaf.Veri) -> some View {
        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 0) {
                Text(sureYazisi(v)).font(yazi(13)).foregroundColor(Soluk).lineLimit(1).minimumScaleFactor(0.7)
                Text(konumYazisi(v)).font(yazi(13)).foregroundColor(Soluk).lineLimit(1).minimumScaleFactor(0.7)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            dugmeler(v)
            HatSecici(hat: hat) { yeni in ayar.sayiYaz("mushafHat", yeni) }
        }
        .padding(.horizontal, 6).padding(.vertical, 6)
    }

    /// Tam ekranda tek satır: konum, dinleme ve yer imi.
    private var tamSatir: some View {
        HStack(spacing: 0) {
            tamDugmesi
            if let v = veri, !v.bos {
                Text(sureYazisi(v) + " · " + konumYazisi(v))
                    .font(yazi(13)).foregroundColor(Soluk).lineLimit(1).minimumScaleFactor(0.7)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 6)
                buyutEtiketi
                dugmeler(v)
            } else {
                Spacer(minLength: 0)
            }
        }
        .padding(.bottom, 4)
    }

    private func dugmeler(_ v: Mushaf.Veri) -> some View {
        let caliyor = calar.sira >= 0
        let imli = ayar.yerImleri.contains(sayfa)
        return HStack(spacing: 0) {
            YuvarlakDugme(ikon: caliyor ? "stop.fill" : "play.fill",
                          aciklama: caliyor ? c("Durdur", "Stop") : c("Sayfayı dinle", "Listen to page")) {
                calDurdur(v)
            }
            Spacer().frame(width: 6)
            YuvarlakDugme(ikon: imli ? "star.fill" : "star", aciklama: c("Hatim ve yer imleri", "Khatm and bookmarks"), dolu: false) {
                imAcik = true
            }
            Spacer().frame(width: 8)
        }
    }

    // Sayfalar

    private func calanSira(_ v: Mushaf.Veri, _ p: Int) -> Int {
        let s = calar.sira
        return (s >= v.sayfaIlk[p] && s < v.sayfaIlk[p + 1]) ? s : -1
    }

    /// Mushaf sağdan sola çevrilir: sonraki sayfa solda. Sayfalayıcı ve sayfalar yatayda aynalanır.
    private func sayfalar(_ v: Mushaf.Veri) -> some View {
        let temaNo = ayar.tema
        let b = buyut
        return TabView(selection: $sayfa) {
            ForEach(1...MUSHAF_SAYFA, id: \.self) { p in
                MushafSayfasi(veri: v, sayfa: p, buyut: b, calan: calanSira(v, p), tema: temaNo,
                              onAyet: { seciliAyet = $0 }, onOlcek: { olcekle($0) })
                    .scaleEffect(x: -1, y: 1)
                    .tag(p)
            }
        }
        .tabViewStyle(.page(indexDisplayMode: .never))
        .scaleEffect(x: -1, y: 1)
    }

    private func sayfaAlani(_ v: Mushaf.Veri) -> some View {
        sayfalar(v)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .overlay(alignment: .bottomLeading) { sesHatasi }
            .padding(.bottom, tam ? 4 : 8)
    }

    @ViewBuilder
    private var sesHatasi: some View {
        if calar.hata {
            Text(c("Ses açılamadı; internet bağlantınızı kontrol edin.", "Could not play audio; check your internet connection."))
                .font(yazi(12)).foregroundColor(.white)
                .padding(.horizontal, 8).padding(.vertical, 4)
                .background(Color.black.opacity(0.8))
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                .padding(10)
        }
    }

    // Pencereler

    @ViewBuilder
    private var pencereler: some View {
        if let v = veri, !v.bos {
            if gitAcik {
                GitPenceresi(v: v, simdiki: sayfa, onKapat: { gitAcik = false }, onGit: { hedef in
                    gitAcik = false
                    git(hedef)
                })
            }
            if seciliAyet >= 0 {
                AyetPenceresi(v: v, sira: seciliAyet, onKapat: { seciliAyet = -1 })
            }
            if imAcik {
                YerImiPenceresi(v: v, sayfa: sayfa, hatim: ayar.hatimSayfa,
                                onHatim: { ayar.hatimSayfa = $0 },
                                onKapat: { imAcik = false },
                                onGit: { hedef in
                                    imAcik = false
                                    git(hedef)
                                })
            }
        }
    }
}

// ───────────────────────── Git penceresi ─────────────────────────

struct GitPenceresi: View {
    let v: Mushaf.Veri
    let simdiki: Int
    let onKapat: () -> Void
    let onGit: (Int) -> Void
    @State private var girdi = ""

    init(v: Mushaf.Veri, simdiki: Int, onKapat: @escaping () -> Void, onGit: @escaping (Int) -> Void) {
        self.v = v
        self.simdiki = simdiki
        self.onKapat = onKapat
        self.onGit = onGit
    }

    var body: some View {
        Pencere(onKapat: onKapat) {
            Text(c("Git", "Go to")).font(yazi(18, .bold)).foregroundColor(Metin)
            sayfaSatiri.padding(.top, 10)
            Text(c("CÜZ", "JUZ")).font(yazi(12, .bold)).foregroundColor(Soluk).padding(.top, 12)
            cuzSatiri.padding(.top, 6)
            Text(c("SURE", "SURAH")).font(yazi(12, .bold)).foregroundColor(Soluk).padding(.top, 12)
            sureListesi
        }
    }

    private var sayfaSatiri: some View {
        HStack(spacing: 8) {
            TextField("", text: $girdi,
                      prompt: Text(c("Sayfa (1–604) · şimdi \(simdiki)", "Page (1–604) · now \(simdiki)")).foregroundColor(Soluk))
                .font(yazi(15)).foregroundColor(Metin)
                .keyboardType(.numberPad)
                .padding(.horizontal, 12).padding(.vertical, 12)
                .background(KartRengi)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(Cizgi, lineWidth: 1))
                .onChange(of: girdi) { yeni in
                    let temiz = String(yeni.filter { $0.isASCII && $0.isNumber }.prefix(3))
                    if temiz != yeni { girdi = temiz }
                }
            AnaDugme(ad: c("Git", "Go")) {
                if let n = Int(girdi), n >= 1, n <= MUSHAF_SAYFA { onGit(n) }
            }
        }
    }

    private var cuzSatiri: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                ForEach(1...30, id: \.self) { cuz in
                    Button { onGit(v.cuzSayfa[cuz]) } label: {
                        Text("\(cuz)").font(yazi(14, .bold)).foregroundColor(Yesil)
                            .frame(width: 40, height: 40).background(IkonZemin).clipShape(Circle())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var sureListesi: some View {
        ScrollView {
            LazyVStack(spacing: 0) {
                ForEach(1...114, id: \.self) { s in
                    sureSatiri(s)
                }
            }
        }
        .frame(height: kuranPencereBoyu(340, diger: 470))
    }

    private func sureSatiri(_ s: Int) -> some View {
        VStack(spacing: 0) {
            Button { onGit(v.sureSayfa[s]) } label: {
                HStack(spacing: 0) {
                    Text("\(s)").font(yazi(13, .bold)).foregroundColor(Yesil).frame(width: 34, alignment: .leading)
                    Text(sureBaslik(SURE_ADLARI[s - 1])).font(yazi(16)).foregroundColor(Metin).lineLimit(1)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Text(c("s. \(v.sureSayfa[s])", "p. \(v.sureSayfa[s])")).font(yazi(13)).foregroundColor(Soluk)
                }
                .padding(.horizontal, 4).padding(.vertical, 10)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            Ayirici()
        }
    }
}

// ───────────────────────── Meal okurken Arapça ayet ─────────────────────────

/// Sağdan sola, mushaf yazısıyla Arapça metin.
struct MushafArapcaMetin: View {
    let metin: String
    let boyut: CGFloat
    let hat: Int

    init(_ metin: String, boyut: CGFloat, hat: Int) {
        self.metin = metin
        self.boyut = boyut
        self.hat = hat
    }

    var body: some View {
        Text(metin).font(arapcaYazi(boyut, hat: hat)).foregroundColor(Metin)
            .lineSpacing(boyut * 0.3)
            .multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, alignment: .leading)
            .environment(\.layoutDirection, .rightToLeft)
    }
}

/// Meal okurken bir ayete basılı tutulunca açılır: ayetin Arapçası ve mushafta açma seçeneği.
struct ArapcaAyetPenceresi: View {
    let sure: Int
    let ayet: Int
    let onKapat: () -> Void
    let onMushaf: (Int) -> Void
    @State private var veri: Mushaf.Veri? = nil

    init(sure: Int, ayet: Int, onKapat: @escaping () -> Void, onMushaf: @escaping (Int) -> Void) {
        self.sure = sure
        self.ayet = ayet
        self.onKapat = onKapat
        self.onMushaf = onMushaf
    }

    private var sira: Int { veri?.sira(sure, ayet) ?? -1 }

    var body: some View {
        Pencere(onKapat: onKapat) {
            Text(sureBaslik(SURE_ADLARI[sure - 1]) + " · \(sure):\(ayet)").font(yazi(14, .bold)).foregroundColor(Yesil)
            metinBolumu.padding(.top, 10)
            altSatir.padding(.top, 14)
        }
        .task {
            let h = mushafHatSecimi()
            let v = await Task.detached { Mushaf.yukle(h) }.value
            veri = v
        }
    }

    @ViewBuilder
    private var metinBolumu: some View {
        if let v = veri {
            if sira >= 0 {
                KuranSinirliKaydir(azami: kuranPencereBoyu(420, diger: 330)) {
                    MushafArapcaMetin(v.metin[sira], boyut: 26, hat: v.hat)
                }
            }
        } else {
            ProgressView().tint(Yesil)
        }
    }

    private var altSatir: some View {
        HStack(spacing: 0) {
            KuranKapatDugmesi(eylem: onKapat)
            Spacer(minLength: 8)
            if let v = veri, sira >= 0 {
                Button { onMushaf(v.sayfa(sira)) } label: {
                    Text(c("Arapça sayfada aç", "Open in Arabic")).font(yazi(15, .bold)).foregroundColor(.white).lineLimit(1)
                        .padding(.horizontal, 14).padding(.vertical, 10)
                        .background(Yesil)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                .buttonStyle(.plain)
            }
        }
    }
}
