import SwiftUI

private func kisaTarih(_ iso: String) -> String {
    if let t = isoCoz(iso) { return tarihYazi(t) }
    return iso
}

/// Hatim takibi: birden çok hatim, ilerleme ve tahmini bitiş.
struct HatimEkrani: View {
    let onGeri: () -> Void
    @EnvironmentObject var ayar: Ayar
    @State private var yeniAcik = false
    @State private var yeniAd = ""
    @State private var sayfaGir: Hatim? = nil
    @State private var sayfaGirdi = ""
    @State private var silinecek: Hatim? = nil

    // Liste her seferinde ayarlardan okunur; mushafta ilerleyen hatim böylece güncel görünür.
    private var liste: [Hatim] { ayar.hatimler }

    private func sayfaYaz(_ h: Hatim, _ yeni: Int) {
        let s = min(max(yeni, 0), MUSHAF_SAYFA)
        var l = liste
        guard let i = l.firstIndex(where: { $0.id == h.id }) else { return }
        l[i].sayfa = s
        if s >= MUSHAF_SAYFA {
            if l[i].bitis.isEmpty { l[i].bitis = isoTarih() }
        } else {
            l[i].bitis = ""
        }
        ayar.hatimler = l
    }

    private func yenidenBaslat(_ h: Hatim) {
        var l = liste
        guard let i = l.firstIndex(where: { $0.id == h.id }) else { return }
        l[i].sayfa = 0
        l[i].baslangic = isoTarih()
        l[i].bitis = ""
        ayar.hatimler = l
    }

    private func mushaftaOku(_ h: Hatim) {
        let p = min(max(h.sayfa, 1), MUSHAF_SAYFA)
        Ayar.s.hatimAktif = h.id
        Ayar.s.sayiYaz("mushafSayfa", p)
        Ayar.s.mantikYaz("kuranArapca", true)
        Gezinti.s.mushafSayfa = p
        Gezinti.s.sekme = 2
    }

    private func yeniEkle() {
        let ad = yeniAd.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "\t", with: " ").replacingOccurrences(of: "\n", with: " ")
        let id = Int64(Date().timeIntervalSince1970 * 1000)
        ayar.hatimler = liste + [Hatim(id: id, ad: ad, sayfa: 0, baslangic: isoTarih())]
        yeniAcik = false
    }

    private func sil(_ h: Hatim) {
        let aktif = ayar.hatimAktif
        let kalanlar = liste.filter { $0.id != h.id }
        ayar.hatimler = kalanlar
        if aktif == h.id { ayar.hatimAktif = kalanlar.first?.id ?? 0 }
        silinecek = nil
    }

    var body: some View {
        let l = liste
        let aktif = ayar.hatimAktif
        return VStack(spacing: 0) {
            KesfetBasligi(baslik: c("Hatim takibi", "Khatm tracker"), alt: c("\(l.count) hatim", "\(l.count) khatms"), onGeri: onGeri)
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    Text(c("Aynı anda birden çok hatim yürütebilirsiniz. \"Mushafta oku\" dediğiniz hatim, sayfaları çevirdikçe kendiliğinden ilerler; diğerlerini düğmelerle işaretleyin.",
                           "You can run several khatms at once. The khatm you open with \"Read in mushaf\" advances by itself as you turn pages; mark the others with the buttons."))
                        .font(yazi(13)).foregroundColor(Soluk).lineSpacing(2)
                        .padding(.horizontal, 4).padding(.bottom, 12)
                    ForEach(0..<l.count, id: \.self) { i in
                        hatimKarti(i, l[i], aktif).padding(.bottom, 12)
                    }
                    PencereDugmesi(ad: c("+ Yeni hatim başlat", "+ Start a new khatm"), dolu: true, genis: true) {
                        yeniAd = ""
                        yeniAcik = true
                    }
                    Spacer().frame(height: 24)
                }
                .padding(.horizontal, 16)
            }
        }
        .overlay { pencereler }
    }

    @ViewBuilder
    private var pencereler: some View {
        if yeniAcik {
            yeniPenceresi
        } else if let h = sayfaGir {
            sayfaPenceresi(h)
        } else if let h = silinecek {
            silPenceresi(h)
        }
    }

    // ───────── Kart ─────────

    private func durumYazisi(_ h: Hatim, _ bitti: Bool) -> String {
        if bitti {
            let t = kisaTarih(h.bitis)
            return c("Tamamlandı ✓ · \(t)", "Completed ✓ · \(t)")
        }
        let cuz = hatimCuz(h.sayfa)
        let yuzde = h.sayfa * 100 / MUSHAF_SAYFA
        return c("Sayfa \(h.sayfa) / \(MUSHAF_SAYFA) · \(cuz). cüz · %\(yuzde)",
                 "Page \(h.sayfa) / \(MUSHAF_SAYFA) · Juz \(cuz) · \(yuzde)%")
    }

    private func bilgiYazisi(_ h: Hatim, _ bitti: Bool) -> String {
        let bugun = gunBasi()
        let kalan = MUSHAF_SAYFA - h.sayfa
        let bas = kisaTarih(h.baslangic)
        var s = c("Başlangıç: \(bas)", "Started: \(bas)")
        if !bitti {
            s += " · " + c("Kalan: \(kalan) sayfa", "Left: \(kalan) pages")
        }
        if !bitti && h.sayfa > 0 {
            var gun = 1
            if let b = isoCoz(h.baslangic) { gun = max(1, gunFarki(b, bugun) + 1) }
            let gerekli = Int((Double(kalan * gun) / Double(h.sayfa)).rounded(.up))
            let tahmin = tarihYazi(gunEkle(bugun, gerekli))
            s += "\n" + c("Bu hızla tahmini bitiş: \(tahmin)", "At this pace, finishes: \(tahmin)")
        }
        return s
    }

    private func hatimKarti(_ i: Int, _ h: Hatim, _ aktif: Int64) -> some View {
        let bos = h.ad.trimmingCharacters(in: .whitespaces).isEmpty
        let ad = bos ? c("Hatim \(i + 1)", "Khatm \(i + 1)") : h.ad
        let bitti = h.sayfa >= MUSHAF_SAYFA
        let oran = min(1.0, max(0.0, Double(h.sayfa) / Double(MUSHAF_SAYFA)))
        return Kart {
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 8) {
                    Text(ad).font(yazi(17, .bold)).foregroundColor(Metin)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    if h.id == aktif && !bitti {
                        Text(c("Mushafta ilerliyor", "Advancing in mushaf")).font(yazi(11, .bold)).foregroundColor(.white)
                            .padding(.horizontal, 8).padding(.vertical, 4)
                            .background(Yesil)
                            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    }
                }
                Text(durumYazisi(h, bitti)).font(yazi(14, .semibold)).foregroundColor(Yesil).padding(.top, 4)
                ilerlemeCubugu(oran).padding(.top, 8)
                Text(bilgiYazisi(h, bitti)).font(yazi(12.5)).foregroundColor(Soluk).lineSpacing(2).padding(.top, 8)
                dugmeler(h, bitti)
            }
            .padding(16)
        }
    }

    private func ilerlemeCubugu(_ oran: Double) -> some View {
        GeometryReader { g in
            ZStack(alignment: .leading) {
                Capsule().fill(Cizgi)
                Capsule().fill(Yesil).frame(width: g.size.width * CGFloat(oran))
            }
        }
        .frame(height: 8)
    }

    @ViewBuilder
    private func dugmeler(_ h: Hatim, _ bitti: Bool) -> some View {
        if !bitti {
            HStack(spacing: 8) {
                PencereDugmesi(ad: c("−1", "−1"), genis: true) { sayfaYaz(h, h.sayfa - 1) }
                PencereDugmesi(ad: c("+1 sayfa", "+1 page"), genis: true) { sayfaYaz(h, h.sayfa + 1) }
                PencereDugmesi(ad: c("+1 cüz", "+1 juz"), genis: true) { sayfaYaz(h, h.sayfa + 20) }
                PencereDugmesi(ad: c("Sayfa gir", "Set page"), genis: true) {
                    sayfaGirdi = h.sayfa > 0 ? String(h.sayfa) : ""
                    sayfaGir = h
                }
            }
            .padding(.top, 12)
            HStack(spacing: 8) {
                PencereDugmesi(ad: c("Mushafta oku", "Read in mushaf"), dolu: true, genis: true) { mushaftaOku(h) }
                PencereDugmesi(ad: c("Sil", "Delete")) { silinecek = h }
            }
            .padding(.top, 8)
        } else {
            HStack(spacing: 8) {
                PencereDugmesi(ad: c("Yeniden başlat", "Start again"), genis: true) { yenidenBaslat(h) }
                PencereDugmesi(ad: c("Sil", "Delete"), genis: true) { silinecek = h }
            }
            .padding(.top, 12)
        }
    }

    // ───────── Pencereler ─────────

    private func pencereBasligi(_ ad: String) -> some View {
        Text(ad).font(yazi(18, .bold)).foregroundColor(Metin).padding(.bottom, 12)
    }

    private func girisAlani(_ ipucu: String, _ metin: Binding<String>, sayisal: Bool) -> some View {
        TextField("", text: metin, prompt: Text(ipucu).foregroundColor(Soluk))
            .font(yazi(16)).foregroundColor(Metin)
            .keyboardType(sayisal ? .numberPad : .default)
            .autocorrectionDisabled(true)
            .padding(.horizontal, 12).padding(.vertical, 11)
            .background(KartRengi)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(Cizgi, lineWidth: 1))
    }

    private func klavyeyiKapat() {
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }

    private var yeniPenceresi: some View {
        Pencere(onKapat: { klavyeyiKapat(); yeniAcik = false }) {
            pencereBasligi(c("Yeni hatim", "New khatm"))
            girisAlani(c("Ad (örn. Ramazan hatmi, Annem için)", "Name (e.g. Ramadan khatm)"), $yeniAd, sayisal: false)
                .onChange(of: yeniAd) { v in
                    if v.count > 40 { yeniAd = String(v.prefix(40)) }
                }
            HStack(spacing: 8) {
                PencereDugmesi(ad: c("Vazgeç", "Cancel"), genis: true) { klavyeyiKapat(); yeniAcik = false }
                PencereDugmesi(ad: c("Başlat", "Start"), dolu: true, genis: true) { klavyeyiKapat(); yeniEkle() }
            }
            .padding(.top, 14)
        }
    }

    private func sayfaPenceresi(_ h: Hatim) -> some View {
        Pencere(onKapat: { klavyeyiKapat(); sayfaGir = nil }) {
            pencereBasligi(c("Okuduğunuz son sayfa", "Last page you read"))
            girisAlani(c("Sayfa (0–\(MUSHAF_SAYFA))", "Page (0–\(MUSHAF_SAYFA))"), $sayfaGirdi, sayisal: true)
                .onChange(of: sayfaGirdi) { v in
                    let temiz = String(v.filter { $0.isASCII && $0.isNumber }.prefix(3))
                    if temiz != v { sayfaGirdi = temiz }
                }
            HStack(spacing: 8) {
                PencereDugmesi(ad: c("Vazgeç", "Cancel"), genis: true) { klavyeyiKapat(); sayfaGir = nil }
                PencereDugmesi(ad: c("Kaydet", "Save"), dolu: true, genis: true) {
                    klavyeyiKapat()
                    sayfaYaz(h, Int(sayfaGirdi) ?? h.sayfa)
                    sayfaGir = nil
                }
            }
            .padding(.top, 14)
        }
    }

    private func silPenceresi(_ h: Hatim) -> some View {
        Pencere(onKapat: { silinecek = nil }) {
            pencereBasligi(c("Hatim silinsin mi?", "Delete this khatm?"))
            Text(c("Bu hatmin ilerlemesi silinir, geri alınamaz.", "This khatm's progress will be deleted and cannot be restored."))
                .font(yazi(15)).foregroundColor(Metin)
            HStack(spacing: 8) {
                PencereDugmesi(ad: c("Vazgeç", "Cancel"), genis: true) { silinecek = nil }
                Button { sil(h) } label: {
                    Text(c("Sil", "Delete")).font(yazi(14, .bold)).foregroundColor(.white)
                        .padding(.horizontal, 12).padding(.vertical, 10)
                        .frame(maxWidth: .infinity)
                        .background(Color(hex: 0xB3261E))
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                .buttonStyle(.plain)
            }
            .padding(.top, 14)
        }
    }
}
