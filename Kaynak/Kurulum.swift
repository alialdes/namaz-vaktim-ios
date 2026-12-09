import SwiftUI

/// Seçilebilir kutu (tema, meal vb.).
struct Secenek: View {
    let ad: String
    var alt: String? = nil
    let secili: Bool
    let eylem: () -> Void

    var body: some View {
        Button(action: eylem) {
            VStack(alignment: .leading, spacing: 2) {
                Text(ad).font(yazi(16, secili ? .bold : .medium)).foregroundColor(Metin)
                if let alt { Text(alt).font(yazi(12)).foregroundColor(Soluk) }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 14).padding(.vertical, 12)
            .background(secili ? YesilAcik : KartRengi)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(secili ? Yesil : Cizgi, lineWidth: secili ? 2 : 1))
        }
        .buttonStyle(.plain)
    }
}

/// Bölüm başlığı (küçük, büyük harfli).
struct KucukBaslik: View {
    let ad: String
    var body: some View {
        Text(ad.uppercased(with: yerel())).font(yazi(12, .bold)).kerning(1).foregroundColor(Soluk)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.leading, 4).padding(.top, 18).padding(.bottom, 8)
    }
}

/// Açılır liste görünümlü alan.
struct AcilirAlan: View {
    let yaziMetni: String
    var alt: String? = nil

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(yaziMetni).font(yazi(16, .medium)).foregroundColor(Metin)
                if let alt { Text(alt).font(yazi(12)).foregroundColor(Soluk) }
            }
            Spacer(minLength: 8)
            Image(systemName: "chevron.down").font(.system(size: 13, weight: .bold)).foregroundColor(Yesil)
        }
        .padding(.horizontal, 14).padding(.vertical, 12)
        .background(KartRengi)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Cizgi, lineWidth: 1))
        .contentShape(Rectangle())
    }
}

/// Kısa listeler için açılır liste (dil, okuyucu).
struct AcilirSecim: View {
    let secili: String
    let secenekler: [(String, String)]
    let onSec: (String) -> Void

    var body: some View {
        Menu {
            ForEach(secenekler, id: \.0) { kod, ad in
                Button {
                    if kod != secili { onSec(kod) }
                } label: {
                    if kod == secili { Label(ad, systemImage: "checkmark") } else { Text(ad) }
                }
            }
        } label: {
            AcilirAlan(yaziMetni: secenekler.first { $0.0 == secili }?.1 ?? secili)
        }
    }
}

/// Ülke seçimi: aramalı liste.
struct UlkePenceresi: View {
    let onKapat: () -> Void
    let onSec: (Ulke) -> Void
    @EnvironmentObject var ayar: Ayar
    @State private var arama = ""
    @State private var hepsi: [Ulke] = []

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(c("Ülke seçin", "Select country")).font(yazi(20, .bold)).foregroundColor(Metin)
                Spacer()
                Button(c("Kapat", "Close"), action: onKapat).font(yazi(15, .bold)).foregroundColor(Yesil)
            }
            AramaKutusu(metin: $arama)
            let q = sadelestir(arama.trimmingCharacters(in: .whitespaces))
            let liste = q.isEmpty ? hepsi : hepsi.filter { sadelestir($0.adTr).contains(q) || sadelestir($0.adEn).contains(q) }
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(liste) { u in
                        Button { onSec(u) } label: {
                            Text(u.ad).font(yazi(16, u.id == ayar.ulkeId ? .bold : .regular))
                                .foregroundColor(u.id == ayar.ulkeId ? Yesil : Metin)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.horizontal, 6).padding(.vertical, 13)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        Ayirici()
                    }
                }
            }
        }
        .padding(18)
        .background(Zemin.ignoresSafeArea())
        .onAppear { hepsi = VakitDeposu.ulkeler() }
    }
}

/// İlk açılışta ülke ve dil seçimi.
struct BolgeKurulumu: View {
    let onBitti: () -> Void
    @EnvironmentObject var ayar: Ayar
    @State private var ulkeAcik = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Spacer().frame(height: 24)
                Text("Namaz Vaktim").font(yazi(28, .bold)).foregroundColor(Metin)
                Text(c("Ülkenizi ve dilinizi seçin. Sonradan Ayarlar'dan değiştirebilirsiniz.", "Choose your country and language. You can change them later in Settings."))
                    .font(yazi(14)).foregroundColor(Soluk).padding(.top, 6)
                KucukBaslik(ad: c("Ülke", "Country"))
                Button { ulkeAcik = true } label: {
                    AcilirAlan(yaziMetni: ayar.ulkeAd, alt: c("Diyanet vakitleri; şehirler internetten alınır", "Diyanet times; cities are loaded from the internet"))
                }
                .buttonStyle(.plain)
                KucukBaslik(ad: c("Dil", "Language"))
                AcilirSecim(secili: ayar.dil, secenekler: DILLER) { ayar.dil = $0 }
                Spacer().frame(height: 28)
                Button {
                    ayar.mantikYaz("secildi", true)
                    onBitti()
                } label: {
                    Text(c("Devam", "Continue")).font(yazi(16, .semibold)).foregroundColor(.white)
                        .frame(maxWidth: .infinity).frame(height: 52)
                        .background(Yesil).clipShape(Capsule())
                }
            }
            .padding(20)
        }
        .background(Zemin.ignoresSafeArea())
        .sheet(isPresented: $ulkeAcik) {
            UlkePenceresi(onKapat: { ulkeAcik = false }) { u in
                ulkeAcik = false
                if u.id != ayar.ulkeId { ayar.ulkeKaydet(u) }
            }
            .environmentObject(ayar)
        }
        .onAppear {
            // İlk açılışta ülke, telefonun bölge ayarından tahmin edilir.
            if ayar.yazi("ulkeId") == nil, let kod = Locale.current.region?.identifier,
               let ad = Locale(identifier: "en_US").localizedString(forRegionCode: kod),
               let u = VakitDeposu.ulkeler().first(where: { $0.adEn.caseInsensitiveCompare(ad) == .orderedSame }) {
                ayar.ulkeKaydet(u)
            }
        }
    }
}

/// Ayarlar'da açılıp kapanan bölüm. `onDogrudan` verilirse başlığa dokunmak doğrudan o işi yapar.
struct AcilirBolum<Icerik: View>: View {
    let ikon: String
    let ad: String
    var ozet: String? = nil
    var onDogrudan: (() -> Void)? = nil
    @ViewBuilder var icerik: () -> Icerik
    @State private var acik = false

    var body: some View {
        VStack(spacing: 0) {
            Button {
                if let d = onDogrudan { d() } else { withAnimation(.easeInOut(duration: 0.2)) { acik.toggle() } }
            } label: {
                HStack(spacing: 0) {
                    Image(systemName: ikon).font(.system(size: 18, weight: .medium)).foregroundColor(.white)
                        .frame(width: 40, height: 40).background(Yesil)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    Text(ad).font(yazi(16, .bold)).foregroundColor(Metin).padding(.leading, 12).lineLimit(1)
                        .layoutPriority(1)
                    Text(ozet ?? "").font(yazi(14, .bold)).foregroundColor(Yesil).lineLimit(1).truncationMode(.tail)
                        .frame(maxWidth: .infinity, alignment: .trailing).padding(.leading, 12).padding(.trailing, 8)
                    Image(systemName: onDogrudan != nil ? "chevron.right" : (acik ? "chevron.up" : "chevron.down"))
                        .font(.system(size: 13, weight: .bold)).foregroundColor(Yesil)
                }
                .padding(.horizontal, 14).padding(.vertical, 12)
                .background(YesilAcik.opacity(0.45))
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            if acik {
                VStack(alignment: .leading, spacing: 0) { icerik() }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 10).padding(.vertical, 12)
            }
        }
        .background(KartRengi)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(acik ? Yesil : Yesil.opacity(0.35), lineWidth: 1.5))
        .padding(.bottom, 10)
    }
}

extension AcilirBolum where Icerik == EmptyView {
    init(ikon: String, ad: String, ozet: String? = nil, onDogrudan: @escaping () -> Void) {
        self.init(ikon: ikon, ad: ad, ozet: ozet, onDogrudan: onDogrudan) { EmptyView() }
    }
}
