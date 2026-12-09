import SwiftUI
import UIKit

/// Hısnul Müslim (Said b. Ali el-Kahtânî): bölümler ve dualar; uygulama paketindeki hisn.json içinden okunur.
enum Hisn {
    struct Dua {
        let ar: String
        let sayi: Int
        let tr: String
        let en: String
        let okuTr: String
        let okuEn: String

        var anlam: String {
            switch Ayar.s.dil {
            case "tr": return tr
            case "ar": return ""
            default: return en
            }
        }

        var okunus: String {
            switch Ayar.s.dil {
            case "tr": return okuTr
            case "ar": return ""
            default: return okuEn
            }
        }
    }

    struct Bolum {
        let no: Int
        let ar: String
        let tr: String
        let en: String
        let dualar: [Dua]

        var ad: String {
            switch Ayar.s.dil {
            case "tr": return tr
            case "ar": return ar
            default: return en
            }
        }
    }

    private static var veri: [Bolum]? = nil
    private static let kilit = NSLock()

    static func yukle() -> [Bolum] {
        kilit.lock()
        defer { kilit.unlock() }
        if let v = veri { return v }
        var l: [Bolum] = []
        if let yol = Bundle.main.url(forResource: "hisn", withExtension: "json"),
           let d = try? Data(contentsOf: yol),
           let a = (try? JSONSerialization.jsonObject(with: d)) as? [[String: Any]] {
            for b in a {
                let ham = (b["d"] as? [[String: Any]]) ?? []
                let dualar: [Dua] = ham.map { o in
                    Dua(ar: (o["ar"] as? String) ?? "", sayi: (o["n"] as? Int) ?? 1,
                        tr: (o["tr"] as? String) ?? "", en: (o["en"] as? String) ?? "",
                        okuTr: (o["ot"] as? String) ?? "", okuEn: (o["oe"] as? String) ?? "")
                }
                l.append(Bolum(no: (b["c"] as? Int) ?? 0, ar: (b["ar"] as? String) ?? "",
                               tr: (b["tr"] as? String) ?? "", en: (b["en"] as? String) ?? "", dualar: dualar))
            }
        }
        veri = l
        return l
    }
}

struct DualarEkrani: View {
    let onGeri: () -> Void
    @EnvironmentObject var ayar: Ayar
    @State private var bolumler: [Hisn.Bolum]? = nil
    @State private var secili = -1
    @State private var arama = ""

    var body: some View {
        Group {
            if let l = bolumler {
                if secili >= 0 && secili < l.count {
                    DuaBolumEkrani(b: l[secili]) { secili = -1 }
                        .id(l[secili].no)
                } else {
                    liste(l)
                }
            } else {
                ProgressView().tint(Yesil)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .task {
            if bolumler != nil { return }
            let l = await Task.detached(priority: .userInitiated) { Hisn.yukle() }.value
            bolumler = l
        }
    }

    private func suz(_ l: [Hisn.Bolum]) -> [Int] {
        let ham = arama.trimmingCharacters(in: .whitespaces)
        let q = sadelestir(ham)
        if q.isEmpty { return Array(l.indices) }
        return l.indices.filter { i in
            sadelestir(l[i].tr).contains(q) || sadelestir(l[i].en).contains(q) || l[i].ar.contains(ham)
        }
    }

    private func altYazi(_ l: [Hisn.Bolum]) -> String {
        let dua = l.reduce(0) { $0 + $1.dualar.count }
        return c("Hısnul Müslim · \(l.count) bölüm · \(dua) dua", "Hisnul Muslim · \(l.count) chapters · \(dua) duas")
    }

    private func liste(_ l: [Hisn.Bolum]) -> some View {
        let sira = suz(l)
        return VStack(spacing: 0) {
            KesfetBasligi(baslik: c("Dualar ve Zikirler", "Duas and Dhikr"), alt: altYazi(l), onGeri: onGeri)
            AramaKutusu(metin: $arama, ipucu: c("Bölüm ara", "Search chapters"))
                .padding(.horizontal, 16)
            Spacer().frame(height: 8)
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(sira, id: \.self) { i in
                        satir(l[i], i)
                        Ayirici()
                    }
                }
                .padding(.horizontal, 16).padding(.bottom, 16)
            }
        }
    }

    private func satir(_ x: Hisn.Bolum, _ i: Int) -> some View {
        let ilk = i == 0
        return Button { secili = i } label: {
            HStack(spacing: 0) {
                Text(verbatim: "\(x.no)").font(yazi(13, .bold)).foregroundColor(ilk ? Color.white : Yesil)
                    .frame(width: 34, height: 34)
                    .background(ilk ? Yesil : IkonZemin)
                    .clipShape(Circle())
                VStack(alignment: .leading, spacing: 1) {
                    Text(x.ad).font(yazi(16, ilk ? .bold : .medium)).foregroundColor(Metin)
                        .multilineTextAlignment(.leading)
                    if ayar.dil != "ar" {
                        Text(x.ar).font(.system(size: 14)).foregroundColor(Soluk).lineLimit(1)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.leading, 12)
                Text(verbatim: "\(x.dualar.count)").font(yazi(13)).foregroundColor(Soluk)
                Image(systemName: "chevron.right").font(.system(size: 13, weight: .semibold)).foregroundColor(Soluk)
                    .padding(.leading, 6)
            }
            .padding(.vertical, 13).padding(.horizontal, 4)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

private struct DuaBolumEkrani: View {
    let b: Hisn.Bolum
    let onGeri: () -> Void
    @EnvironmentObject var ayar: Ayar
    @State private var sayilar: [Int: Int] = [:]

    var body: some View {
        VStack(spacing: 0) {
            KesfetBasligi(baslik: b.ad, alt: c("\(b.dualar.count) dua", "\(b.dualar.count) duas"), onGeri: onGeri)
            ScrollView {
                LazyVStack(spacing: 12) {
                    ForEach(0..<b.dualar.count, id: \.self) { i in
                        kart(i, b.dualar[i])
                    }
                }
                .padding(.horizontal, 16).padding(.bottom, 16)
            }
        }
    }

    private func dokun(_ i: Int, _ d: Hisn.Dua) {
        let okunan = sayilar[i] ?? 0
        if okunan < d.sayi {
            sayilar[i] = okunan + 1
            if okunan + 1 == d.sayi {
                UINotificationFeedbackGenerator().notificationOccurred(.success)
            } else {
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
            }
        } else {
            sayilar[i] = 0
        }
    }

    private func sayacYazisi(_ okunan: Int, _ d: Hisn.Dua, _ bitti: Bool) -> String {
        if bitti { return c("✓ Tamamlandı", "✓ Done") }
        return c("\(okunan) / \(d.sayi) · saymak için dokunun", "\(okunan) / \(d.sayi) · tap to count")
    }

    @ViewBuilder
    private func kart(_ i: Int, _ d: Hisn.Dua) -> some View {
        let okunan = sayilar[i] ?? 0
        let bitti = d.sayi > 1 && okunan >= d.sayi
        let sekil = RoundedRectangle(cornerRadius: 18, style: .continuous)
        let govde = icerik(i, d, okunan, bitti)
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(bitti ? YesilAcik : KartRengi)
            .clipShape(sekil)
            .overlay(sekil.stroke(bitti ? Yesil : Cizgi, lineWidth: 1))
        if d.sayi > 1 {
            govde
                .contentShape(Rectangle())
                .onTapGesture { dokun(i, d) }
        } else {
            govde
        }
    }

    private func icerik(_ i: Int, _ d: Hisn.Dua, _ okunan: Int, _ bitti: Bool) -> some View {
        let okunus = d.okunus.trimmingCharacters(in: .whitespacesAndNewlines)
        let anlam = d.anlam.trimmingCharacters(in: .whitespacesAndNewlines)
        return VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text(verbatim: "\(i + 1) / \(b.dualar.count)").font(yazi(12, .bold)).foregroundColor(Soluk)
                Spacer(minLength: 8)
                if d.sayi > 1 {
                    Text(sayacYazisi(okunan, d, bitti)).font(yazi(12, .bold)).foregroundColor(Yesil)
                        .padding(.horizontal, 8).padding(.vertical, 4)
                        .background(IkonZemin)
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                }
            }
            Text(d.ar).font(.system(size: 23)).foregroundColor(Metin).lineSpacing(12)
                .multilineTextAlignment(.trailing)
                .frame(maxWidth: .infinity, alignment: .trailing)
                .padding(.top, 10)
            if !okunus.isEmpty {
                Text(c("OKUNUŞU", "PRONUNCIATION")).font(yazi(11, .bold)).kerning(1).foregroundColor(Soluk)
                    .padding(.top, 12).padding(.bottom, 2)
                Text(d.okunus).font(yazi(15).italic()).foregroundColor(Metin).lineSpacing(4)
            }
            if !anlam.isEmpty {
                Text(c("ANLAMI", "MEANING")).font(yazi(11, .bold)).kerning(1).foregroundColor(Soluk)
                    .padding(.top, 12).padding(.bottom, 2)
                Text(d.anlam).font(yazi(16)).foregroundColor(Metin).lineSpacing(4)
            }
        }
    }
}
