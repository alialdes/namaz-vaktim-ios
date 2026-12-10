import SwiftUI
import UIKit

// ───────────────────────── Kaza takibi ─────────────────────────

/// Sıra: beş vakit, vitir, oruç. Kalan sayı "kaza_<i>", eda edilen "kazaKilinan_<i>" anahtarında tutulur.
private let KAZA_ORUC = 6

private func kazaAdi(_ i: Int) -> String {
    switch i {
    case 0: return c("Sabah", "Fajr")
    case 1: return c("Öğle", "Dhuhr")
    case 2: return c("İkindi", "Asr")
    case 3: return c("Akşam", "Maghrib")
    case 4: return c("Yatsı", "Isha")
    case 5: return c("Vitir", "Witr")
    default: return c("Oruç", "Fast")
    }
}

struct KazaEkrani: View {
    let onGeri: () -> Void
    @EnvironmentObject var ayar: Ayar
    @State private var kalan: [Int] = (0...KAZA_ORUC).map { Ayar.s.sayi("kaza_\($0)", 0) }
    @State private var kilinan: [Int] = (0...KAZA_ORUC).map { Ayar.s.sayi("kazaKilinan_\($0)", 0) }
    /// Sayısı elle girilen satır; -1 kapalı, -2 toplu ekleme.
    @State private var giris = -1
    @State private var girilen = ""

    private func kalanYaz(_ i: Int, _ deger: Int) {
        kalan[i] = min(max(deger, 0), 99_999)
        Ayar.s.sayiYaz("kaza_\(i)", kalan[i])
    }

    private func edaEt(_ i: Int) {
        if kalan[i] <= 0 { return }
        kalanYaz(i, kalan[i] - 1)
        kilinan[i] += 1
        Ayar.s.sayiYaz("kazaKilinan_\(i)", kilinan[i])
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    private func klavyeyiKapat() {
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }

    var body: some View {
        VStack(spacing: 0) {
            KesfetBasligi(baslik: c("Kaza takibi", "Qada tracker"),
                          alt: c("Kılınacak kaza namazları ve oruçlar", "Missed prayers and fasts to make up"), onGeri: onGeri)
            ScrollView {
                VStack(spacing: 12) {
                    ozet
                    Kart {
                        ForEach(0...KAZA_ORUC, id: \.self) { i in
                            if i > 0 { Ayirici() }
                            satir(i)
                        }
                    }
                    Text(c("Kıldığınız her kaza için \"Kıldım\"a dokunun; kalan sayı bir azalır. Sayıları \"Gir\" ile doğrudan da yazabilirsiniz.",
                           "Tap \"Prayed\" for each prayer you make up; the remaining count goes down by one. You can also type the counts with \"Set\"."))
                        .font(yazi(12.5)).foregroundColor(Soluk).lineSpacing(2)
                        .frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 4)
                }
                .padding(.horizontal, 16).padding(.bottom, 20)
            }
        }
        .overlay { if giris != -1 { pencere } }
    }

    private var ozet: some View {
        let namazKalan = kalan[0..<KAZA_ORUC].reduce(0, +)
        let namazKilinan = kilinan[0..<KAZA_ORUC].reduce(0, +)
        return VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 0) {
                ozetSayi(c("Kalan namaz", "Prayers left"), namazKalan)
                ozetSayi(c("Kılınan", "Made up"), namazKilinan)
                ozetSayi(c("Kalan oruç", "Fasts left"), kalan[KAZA_ORUC])
            }
            Button {
                girilen = ""
                giris = -2
            } label: {
                Text(c("Toplu ekle", "Add in bulk")).font(yazi(15, .bold)).foregroundColor(Yesil)
                    .frame(maxWidth: .infinity).padding(.vertical, 10)
                    .background(Color.white.opacity(0.92))
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
            .buttonStyle(.plain)
        }
        .padding(16)
        .background(Yesil)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private func ozetSayi(_ ad: String, _ sayi: Int) -> some View {
        VStack(spacing: 2) {
            Text("\(sayi)").font(yazi(26, .bold)).foregroundColor(.white).lineLimit(1).minimumScaleFactor(0.6)
            Text(ad).font(yazi(12.5)).foregroundColor(.white.opacity(0.85)).lineLimit(1).minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity)
    }

    private func satir(_ i: Int) -> some View {
        HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 1) {
                Text(kazaAdi(i)).font(yazi(17, .medium)).foregroundColor(Metin)
                Text(c("Kılınan", "Made up") + ": \(kilinan[i])").font(yazi(12.5)).foregroundColor(Soluk)
            }
            Spacer(minLength: 4)
            Text("\(kalan[i])").font(yazi(22, .bold)).foregroundColor(kalan[i] > 0 ? Yesil : Soluk)
                .lineLimit(1).minimumScaleFactor(0.6).frame(minWidth: 44, alignment: .trailing)
            PencereDugmesi(ad: i == KAZA_ORUC ? c("Tuttum", "Fasted") : c("Kıldım", "Prayed"), dolu: true) { edaEt(i) }
                .opacity(kalan[i] > 0 ? 1 : 0.4)
            PencereDugmesi(ad: "+1") { kalanYaz(i, kalan[i] + 1) }
            PencereDugmesi(ad: c("Gir", "Set")) {
                girilen = kalan[i] > 0 ? String(kalan[i]) : ""
                giris = i
            }
        }
        .padding(.horizontal, 14).padding(.vertical, 11)
    }

    private var pencere: some View {
        let toplu = giris == -2
        return Pencere(onKapat: { klavyeyiKapat(); giris = -1 }) {
            Text(toplu ? c("Toplu ekle", "Add in bulk") : kazaAdi(giris) + " · " + c("kalan sayı", "remaining count"))
                .font(yazi(18, .bold)).foregroundColor(Metin).padding(.bottom, 8)
            if toplu {
                Text(c("Girdiğiniz gün sayısı beş vakit namaza ve vitre eklenir. Bir yıl 365 gündür.",
                       "The number of days you enter is added to the five daily prayers and witr. One year is 365 days."))
                    .font(yazi(13.5)).foregroundColor(Soluk).lineSpacing(2).padding(.bottom, 10)
            }
            TextField("", text: $girilen, prompt: Text(toplu ? c("Gün sayısı", "Number of days") : c("Sayı", "Count")).foregroundColor(Soluk))
                .font(yazi(16)).foregroundColor(Metin).keyboardType(.numberPad)
                .padding(.horizontal, 12).padding(.vertical, 11)
                .background(KartRengi)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(Cizgi, lineWidth: 1))
                .onChange(of: girilen) { v in
                    let temiz = String(v.filter { $0.isNumber }.prefix(5))
                    if temiz != v { girilen = temiz }
                }
            HStack(spacing: 8) {
                PencereDugmesi(ad: c("Vazgeç", "Cancel"), genis: true) { klavyeyiKapat(); giris = -1 }
                PencereDugmesi(ad: toplu ? c("Ekle", "Add") : c("Kaydet", "Save"), dolu: true, genis: true) {
                    let n = Int(girilen) ?? 0
                    if toplu {
                        if n > 0 { for i in 0..<KAZA_ORUC { kalanYaz(i, kalan[i] + n) } }
                    } else {
                        kalanYaz(giris, n)
                    }
                    klavyeyiKapat()
                    giris = -1
                }
            }
            .padding(.top, 14)
        }
    }
}

// ───────────────────────── Esmaü'l-Hüsna ─────────────────────────

private struct Esma: Identifiable {
    let id: Int
    let arapca: String
    let okunus: String
    let tr: String
    let en: String
    /// Aramada kullanılan sadeleştirilmiş metin.
    let anahtar: String
}

private func esmaSade(_ s: String) -> String {
    s.lowercased(with: Locale(identifier: "tr")).folding(options: .diacriticInsensitive, locale: nil)
        .replacingOccurrences(of: "ı", with: "i").replacingOccurrences(of: "'", with: "").replacingOccurrences(of: "-", with: " ")
}

private let ESMALAR: [Esma] = {
    guard let yol = Bundle.main.url(forResource: "esma", withExtension: "txt"),
          let metin = try? String(contentsOf: yol, encoding: .utf8) else { return [] }
    var liste: [Esma] = []
    for satir in metin.split(separator: "\n") {
        let p = satir.split(separator: "\t", omittingEmptySubsequences: false).map(String.init)
        if p.count < 4 { continue }
        liste.append(Esma(id: liste.count + 1, arapca: p[0], okunus: p[1], tr: p[2], en: p[3],
                          anahtar: esmaSade(p[1] + " " + p[2] + " " + p[3])))
    }
    return liste
}()

struct EsmaEkrani: View {
    let onGeri: () -> Void
    @EnvironmentObject var ayar: Ayar
    @State private var arama = ""

    private var gosterilen: [Esma] {
        let q = esmaSade(arama.trimmingCharacters(in: .whitespaces))
        if q.isEmpty { return ESMALAR }
        return ESMALAR.filter { $0.anahtar.contains(q) || String($0.id) == q }
    }

    var body: some View {
        VStack(spacing: 0) {
            KesfetBasligi(baslik: c("Esmaü'l-Hüsna", "Asma ul-Husna"),
                          alt: c("Allah'ın 99 güzel ismi ve anlamları", "The 99 beautiful names of Allah and their meanings"), onGeri: onGeri)
            AramaKutusu(metin: $arama, ipucu: c("İsim veya anlam ara", "Search a name or meaning"))
                .padding(.horizontal, 16).padding(.bottom, 8)
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(gosterilen) { e in
                        HStack(alignment: .center, spacing: 12) {
                            Text("\(e.id)").font(yazi(13, .bold)).foregroundColor(Yesil)
                                .frame(width: 34, height: 34).background(IkonZemin).clipShape(Circle())
                            VStack(alignment: .leading, spacing: 2) {
                                Text(e.okunus).font(yazi(17, .semibold)).foregroundColor(Metin)
                                Text(c(e.tr, e.en)).font(yazi(13.5)).foregroundColor(Soluk).lineSpacing(2)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            Text(e.arapca).font(.system(size: 26)).foregroundColor(Yesil)
                                .lineLimit(1).minimumScaleFactor(0.5).frame(maxWidth: 130, alignment: .trailing)
                        }
                        .padding(.horizontal, 16).padding(.vertical, 11)
                        Ayirici()
                    }
                    if gosterilen.isEmpty {
                        Text(c("Sonuç bulunamadı.", "No results found.")).font(yazi(15)).foregroundColor(Soluk).padding(.top, 30)
                    }
                }
                .padding(.bottom, 20)
            }
        }
    }
}
