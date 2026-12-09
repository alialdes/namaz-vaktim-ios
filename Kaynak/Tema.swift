import SwiftUI

extension Color {
    /// 0xRRGGBB ya da 0xAARRGGBB
    init(hex: UInt32) {
        let a = hex > 0xFFFFFF ? Double((hex >> 24) & 0xFF) / 255 : 1
        self.init(.sRGB, red: Double((hex >> 16) & 0xFF) / 255, green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255, opacity: a)
    }
}

struct Palet {
    let ad: String
    let aciklama: String
    let ana: Color
    let anaAcik: Color
    let zemin: Color
    let kart: Color
    let cizgi: Color
    let metin: Color
    let soluk: Color
    let ikonZemin: Color
    var vurgu = Color(hex: 0xFFE9A8)
    var koyu = false
    var desen = 0
    var serif = false
    var besmele = false
}

enum Tema {
    static let liste: [Palet] = [
        Palet(ad: "Sade Açık", aciklama: "Ferah, beyaz ve yeşil",
              ana: Color(hex: 0x4A6B55), anaAcik: Color(hex: 0xD9E5DA), zemin: Color(hex: 0xF6F7F4), kart: Color(hex: 0xFFFFFF),
              cizgi: Color(hex: 0xE4E7E1), metin: Color(hex: 0x1C1F1C), soluk: Color(hex: 0x757B75), ikonZemin: Color(hex: 0xEEF0EA)),
        Palet(ad: "Sade Koyu", aciklama: "Gece kullanımı için koyu",
              ana: Color(hex: 0x5F8F6F), anaAcik: Color(hex: 0x2A3B30), zemin: Color(hex: 0x111411), kart: Color(hex: 0x1B201C),
              cizgi: Color(hex: 0x2C332D), metin: Color(hex: 0xECEFEA), soluk: Color(hex: 0x9AA39B), ikonZemin: Color(hex: 0x262D27),
              vurgu: Color(hex: 0x6B5A16), koyu: true),
        Palet(ad: "Çini", aciklama: "Turkuaz, geometrik yıldız desenli",
              ana: Color(hex: 0x0E7C86), anaAcik: Color(hex: 0xCDEBEE), zemin: Color(hex: 0xF1F9F9), kart: Color(hex: 0xFFFFFF),
              cizgi: Color(hex: 0xD5E8EA), metin: Color(hex: 0x12292C), soluk: Color(hex: 0x5E7B7F), ikonZemin: Color(hex: 0xE3F2F3), desen: 1),
        Palet(ad: "Kaligrafik", aciklama: "Krem kâğıt, mürekkep ve besmele",
              ana: Color(hex: 0x7A4B2A), anaAcik: Color(hex: 0xEBDCC2), zemin: Color(hex: 0xF7F0E1), kart: Color(hex: 0xFFFAF0),
              cizgi: Color(hex: 0xE6D9C0), metin: Color(hex: 0x2B1D12), soluk: Color(hex: 0x7D6A58), ikonZemin: Color(hex: 0xEFE4CE),
              serif: true, besmele: true),
        Palet(ad: "Osmanlı", aciklama: "Bordo, çintemani desenli",
              ana: Color(hex: 0x8E1B2C), anaAcik: Color(hex: 0xF1D9D2), zemin: Color(hex: 0xFBF4EA), kart: Color(hex: 0xFFFDF8),
              cizgi: Color(hex: 0xEADBC8), metin: Color(hex: 0x2A1416), soluk: Color(hex: 0x80676A), ikonZemin: Color(hex: 0xF3E7D9),
              desen: 2, serif: true, besmele: true),
        Palet(ad: "Arap", aciklama: "Gece mavisi, zümrüt ve arabesk",
              ana: Color(hex: 0x1E7F68), anaAcik: Color(hex: 0x1D3A3A), zemin: Color(hex: 0x0E1A2B), kart: Color(hex: 0x152438),
              cizgi: Color(hex: 0x24364F), metin: Color(hex: 0xF1EAD8), soluk: Color(hex: 0xA9A58F), ikonZemin: Color(hex: 0x1C2E47),
              vurgu: Color(hex: 0x6B5A16), koyu: true, desen: 3, besmele: true)
    ]
    /// Temaların ana rengi (widget için).
    static let anaHex: [UInt32] = [0x4A6B55, 0x5F8F6F, 0x0E7C86, 0x7A4B2A, 0x8E1B2C, 0x1E7F68]
    static var p: Palet { liste[min(max(Ayar.s.tema, 0), liste.count - 1)] }
}

var Yesil: Color { Tema.p.ana }
var YesilAcik: Color { Tema.p.anaAcik }
var Zemin: Color { Tema.p.zemin }
var KartRengi: Color { Tema.p.kart }
var Cizgi: Color { Tema.p.cizgi }
var Metin: Color { Tema.p.metin }
var Soluk: Color { Tema.p.soluk }
var IkonZemin: Color { Tema.p.ikonZemin }
var Vurgu: Color { Tema.p.vurgu }

let BESMELE = "بِسْمِ ٱللَّٰهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ"

/// Uygulama yazı tipi: serif temalarda tırnaklı.
func yazi(_ boyut: CGFloat, _ kalinlik: Font.Weight = .regular) -> Font {
    .system(size: boyut, weight: kalinlik, design: Tema.p.serif ? .serif : .default)
}

/// Mushaf (Arapça) yazı tipi: 1 Türk imlası (Şeyh Hamdullah), 0 Medine hattı.
func arapcaYazi(_ boyut: CGFloat, hat: Int = 1) -> Font {
    .custom(hat == 1 ? "ShaikhHamdullahMushaf" : "KFGQPCHAFSUthmanicScript-Regula", fixedSize: boyut)
}

func temaYazi(_ s: String) -> String {
    switch s {
    case "Sade Açık": return c(s, "Plain Light")
    case "Sade Koyu": return c(s, "Plain Dark")
    case "Çini": return c(s, "Tile")
    case "Kaligrafik": return c(s, "Calligraphic")
    case "Osmanlı": return c(s, "Ottoman")
    case "Arap": return c(s, "Arabian")
    case "Ferah, beyaz ve yeşil": return c(s, "Airy, white and green")
    case "Gece kullanımı için koyu": return c(s, "Dark, for night use")
    case "Turkuaz, geometrik yıldız desenli": return c(s, "Turquoise with geometric stars")
    case "Krem kâğıt, mürekkep ve besmele": return c(s, "Cream paper, ink and basmala")
    case "Bordo, çintemani desenli": return c(s, "Burgundy with chintamani pattern")
    case "Gece mavisi, zümrüt ve arabesk": return c(s, "Midnight blue, emerald and arabesque")
    default: return s
    }
}

/// Tema deseni: 1 = sekiz köşeli yıldız, 2 = çintemani, 3 = arabesk kafes.
struct Desen: View {
    let tur: Int
    let renk: Color

    var body: some View {
        Canvas { ctx, boyut in
            if tur == 0 { return }
            let k: CGFloat = 58
            var satir = 0
            var y = k / 2
            while y < boyut.height + k {
                var x = (tur == 2 && satir % 2 == 1) ? k : k / 2
                while x < boyut.width + k {
                    switch tur {
                    case 1:
                        let r = k * 0.34
                        for bas in [0.0, Double.pi / 4] {
                            var yol = Path()
                            for i in 0..<4 {
                                let a = bas + Double(i) * Double.pi / 2
                                let n = CGPoint(x: x + r * CGFloat(cos(a)), y: y + r * CGFloat(sin(a)))
                                if i == 0 { yol.move(to: n) } else { yol.addLine(to: n) }
                            }
                            yol.closeSubpath()
                            ctx.stroke(yol, with: .color(renk), lineWidth: 1.2)
                        }
                        let d = k * 0.06
                        ctx.fill(Path(ellipseIn: CGRect(x: x + k / 2 - d, y: y + k / 2 - d, width: d * 2, height: d * 2)), with: .color(renk))
                    case 2:
                        let r = k * 0.105
                        for (dx, dy) in [(0.0, -0.15), (-0.15, 0.1), (0.15, 0.1)] {
                            let m = CGPoint(x: x + k * CGFloat(dx), y: y + k * CGFloat(dy))
                            ctx.stroke(Path(ellipseIn: CGRect(x: m.x - r, y: m.y - r, width: r * 2, height: r * 2)), with: .color(renk), lineWidth: 2.2)
                        }
                    default:
                        let h = k / 2
                        var yol = Path()
                        yol.move(to: CGPoint(x: x, y: y - h)); yol.addLine(to: CGPoint(x: x + h, y: y))
                        yol.addLine(to: CGPoint(x: x, y: y + h)); yol.addLine(to: CGPoint(x: x - h, y: y))
                        yol.closeSubpath()
                        ctx.stroke(yol, with: .color(renk), lineWidth: 1.2)
                        let r = k * 0.16
                        ctx.stroke(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)), with: .color(renk), lineWidth: 1.2)
                        let d = k * 0.05
                        ctx.fill(Path(ellipseIn: CGRect(x: x + h - d, y: y + h - d, width: d * 2, height: d * 2)), with: .color(renk))
                    }
                    x += k
                }
                y += tur == 2 ? k * 0.8 : k
                satir += 1
            }
        }
        .allowsHitTesting(false)
    }
}

// ───────────────────────── Ortak bileşenler ─────────────────────────

/// Çerçeveli, yuvarlak köşeli kart.
struct Kart<Icerik: View>: View {
    @ViewBuilder var icerik: () -> Icerik

    var body: some View {
        VStack(alignment: .leading, spacing: 0) { icerik() }
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(KartRengi)
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(Cizgi, lineWidth: 1))
    }
}

struct EkranBasligi: View {
    let baslik: String
    var alt: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(baslik).font(yazi(24, .bold)).foregroundColor(Metin)
            if let alt { Text(alt).font(yazi(14)).foregroundColor(Soluk) }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.leading, 4).padding(.bottom, 12)
    }
}

/// Alt sayfaların üst çubuğu: geri düğmesi ve başlık.
struct GeriBasligi: View {
    let baslik: String
    var alt: String? = nil
    let onGeri: () -> Void

    var body: some View {
        HStack(spacing: 4) {
            Button(action: onGeri) {
                Image(systemName: "chevron.left").font(.system(size: 20, weight: .semibold)).foregroundColor(Metin)
                    .frame(width: 44, height: 44)
            }
            .accessibilityLabel(c("Geri", "Back"))
            VStack(alignment: .leading, spacing: 1) {
                Text(baslik).font(yazi(21, .bold)).foregroundColor(Metin).lineLimit(1).minimumScaleFactor(0.7)
                if let alt { Text(alt).font(yazi(13)).foregroundColor(Soluk).lineLimit(1) }
            }
            Spacer(minLength: 0)
        }
    }
}

struct Ayirici: View {
    var body: some View { Rectangle().fill(Cizgi).frame(height: 1) }
}

/// Dolu ana düğme.
struct AnaDugme: View {
    let ad: String
    var renk: Color? = nil
    let eylem: () -> Void

    var body: some View {
        Button(action: eylem) {
            Text(ad).font(yazi(16, .semibold)).foregroundColor(.white)
                .padding(.horizontal, 20).padding(.vertical, 11)
                .background(renk ?? Yesil).clipShape(Capsule())
        }
    }
}

/// Çerçeveli ikincil düğme.
struct YanDugme: View {
    let ad: String
    let eylem: () -> Void

    var body: some View {
        Button(action: eylem) {
            Text(ad).font(yazi(15, .medium)).foregroundColor(Yesil)
                .padding(.horizontal, 14).padding(.vertical, 8)
                .overlay(Capsule().stroke(Yesil.opacity(0.6), lineWidth: 1))
        }
    }
}

/// Arama kutusu.
struct AramaKutusu: View {
    @Binding var metin: String
    var ipucu: String? = nil

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass").foregroundColor(Soluk)
            TextField("", text: $metin, prompt: Text(ipucu ?? c("Ara", "Search")).foregroundColor(Soluk))
                .font(yazi(17)).foregroundColor(Metin)
                .autocorrectionDisabled(true).textInputAutocapitalization(.never)
            if !metin.isEmpty {
                Button { metin = "" } label: { Image(systemName: "xmark.circle.fill").foregroundColor(Soluk) }
            }
        }
        .padding(.horizontal, 14).padding(.vertical, 12)
        .background(KartRengi)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Cizgi, lineWidth: 1))
    }
}

private struct YukseklikAnahtari: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) { value = max(value, nextValue()) }
}

/// İçerik ekrana sığmıyorsa orantılı küçültür; kaydırma gerekmez.
struct Sigdir<Icerik: View>: View {
    @ViewBuilder var icerik: () -> Icerik
    @State private var olcek: CGFloat = 1

    var body: some View {
        GeometryReader { g in
            icerik()
                .frame(width: g.size.width / olcek)
                .fixedSize(horizontal: false, vertical: true)
                .background(GeometryReader { ic in Color.clear.preference(key: YukseklikAnahtari.self, value: ic.size.height) })
                .scaleEffect(olcek, anchor: .topLeading)
                .frame(width: g.size.width, height: g.size.height, alignment: .topLeading)
                .onPreferenceChange(YukseklikAnahtari.self) { h in
                    if h <= 0 || g.size.height <= 0 { return }
                    let yeni = min(1, max(0.5, (g.size.height - 2) / h))
                    if abs(yeni - olcek) > 0.01 { olcek = yeni }
                }
        }
    }
}
