import SwiftUI

struct VakitlerEkrani: View {
    let konum: Konum
    let onKonum: () -> Void
    @EnvironmentObject var ayar: Ayar
    @State private var gunler: [Gun] = []
    @State private var hata = false
    @State private var yukleniyor = false
    @State private var deneme = 0

    private let ikonlar = ["cloud", "sun.max", "sun.max", "cloud", "cloud", "moon"]

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { zaman in
            Sigdir { icerik(zaman.date) }
        }
        .task(id: konum.ilceId + "#\(deneme)") { await yukle() }
    }

    private func yukle() async {
        gunler = VakitDeposu.kayitli(konum.ilceId)
        if VakitDeposu.kalanGun(gunler) < 7 {
            yukleniyor = true
            do {
                gunler = try await VakitDeposu.indir(konum.ilceId)
                hata = false
            } catch {
                hata = true
            }
            yukleniyor = false
        }
        Zamanlayici.kur()
    }

    @ViewBuilder
    private func icerik(_ simdi: Date) -> some View {
        let durum = durumHesapla(gunler, simdi)
        VStack(alignment: .leading, spacing: 0) {
            Button(action: onKonum) {
                HStack(spacing: 6) {
                    Image(systemName: "mappin.and.ellipse").font(.system(size: 19)).foregroundColor(Yesil)
                    Text(konum.baslik).font(yazi(22, .bold)).foregroundColor(Metin).lineLimit(1).minimumScaleFactor(0.6)
                    Image(systemName: "chevron.down").font(.system(size: 14, weight: .semibold)).foregroundColor(Metin)
                }
                .padding(.vertical, 6).padding(.horizontal, 4)
            }
            .accessibilityLabel(konum.baslik + ", " + c("Konumu değiştir", "Change location"))
            Text(tarihYazi(simdi)).font(yazi(15)).foregroundColor(Metin).padding(.leading, 4).padding(.top, 2)
            if let d = durum, !hicriYazi(d.bugun).trimmingCharacters(in: .whitespaces).isEmpty {
                Text(hicriYazi(d.bugun)).font(yazi(13)).foregroundColor(Soluk).padding(.leading, 4)
            }
            Spacer().frame(height: 16)

            if let d = durum {
                sayacKarti(d, simdi)
                Spacer().frame(height: 16)
                vakitListesi(d)
                if hata {
                    Text(c("Çevrimdışı: kayıtlı vakitler gösteriliyor.", "Offline: showing saved times."))
                        .font(yazi(12)).foregroundColor(Soluk).padding(.top, 10).padding(.leading, 4)
                }
                Text("Ali ÇOLAKEL").font(yazi(12)).foregroundColor(Soluk)
                    .frame(maxWidth: .infinity).padding(.top, 14).padding(.bottom, 4)
            } else {
                Kart {
                    VStack(spacing: 12) {
                        if yukleniyor || !hata {
                            ProgressView().tint(Yesil)
                            Text(c("Vakitler yükleniyor…", "Loading prayer times…")).font(yazi(15)).foregroundColor(Soluk)
                        } else {
                            Text(c("Vakitler alınamadı. İnternet bağlantınızı kontrol edip tekrar deneyin.", "Prayer times could not be loaded. Check your internet connection and try again."))
                                .font(yazi(15)).foregroundColor(Metin).multilineTextAlignment(.center)
                            AnaDugme(ad: c("Tekrar dene", "Try again")) { deneme += 1 }
                        }
                    }
                    .frame(maxWidth: .infinity).padding(28)
                }
            }
        }
        .padding(.horizontal, 16).padding(.vertical, 12)
    }

    private func sayacKarti(_ d: Durum, _ simdi: Date) -> some View {
        let kalan = Int(d.siradakiZaman.timeIntervalSince(simdi).rounded(.up))
        let ad = VAKIT_ADLARI[d.siradaki]
        return VStack(alignment: .leading, spacing: 0) {
            if Tema.p.besmele {
                Text(BESMELE).font(.system(size: 22)).foregroundColor(.white)
                    .frame(maxWidth: .infinity).padding(.bottom, 10)
            }
            Text(kalanBaslik(ad)).font(yazi(16)).foregroundColor(.white.opacity(0.9))
            Text(sayacYazi(kalan)).font(.system(size: 54, weight: .bold, design: Tema.p.serif ? .serif : .default))
                .monospacedDigit().kerning(2).foregroundColor(.white).padding(.vertical, 4)
                .lineLimit(1).minimumScaleFactor(0.6)
            HStack(spacing: 6) {
                Image(systemName: "clock").font(.system(size: 13, weight: .medium))
                Text("\(ad) · \(saatYazi(d.siradakiZaman))").font(yazi(14, .medium))
            }
            .foregroundColor(.white)
            .padding(.horizontal, 12).padding(.vertical, 5)
            .background(Color.white.opacity(0.18)).clipShape(Capsule())
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 24).padding(.vertical, 22)
        .background(ZStack { Yesil; Desen(tur: Tema.p.desen, renk: .white.opacity(0.10)) })
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    private func vakitListesi(_ d: Durum) -> some View {
        Kart {
            ForEach(0..<6, id: \.self) { i in
                let simdiki = i == d.simdiki
                let siradaki = i == d.siradaki
                let zil = ayar.hatirlat(i)
                if i > 0 { Ayirici() }
                HStack(spacing: 0) {
                    Image(systemName: ikonlar[i] + (simdiki ? ".fill" : "")).font(.system(size: 19))
                        .foregroundColor(simdiki ? .white : Metin)
                        .frame(width: 42, height: 42)
                        .background(simdiki ? Yesil : IkonZemin).clipShape(Circle())
                    VStack(alignment: .leading, spacing: 1) {
                        Text(VAKIT_ADLARI[i]).font(yazi(19, simdiki ? .bold : .medium)).foregroundColor(Metin)
                        if simdiki {
                            Text(c("Şu anki vakit", "Current")).font(yazi(12)).foregroundColor(Soluk)
                        } else if siradaki {
                            Text(c("Sıradaki vakit", "Next")).font(yazi(12)).foregroundColor(Soluk)
                        }
                    }
                    .padding(.leading, 14)
                    Spacer(minLength: 8)
                    Text(saatYazi(d.bugun.vakitler[i])).font(yazi(22, .bold)).monospacedDigit().foregroundColor(Metin)
                    Button {
                        ayar.hatirlatAyarla(i, !zil)
                        if !zil { Zamanlayici.izinIste() }
                        Zamanlayici.kur()
                    } label: {
                        Image(systemName: zil ? "bell.fill" : "bell.slash").font(.system(size: 19))
                            .foregroundColor(zil ? Yesil : Soluk).frame(width: 46, height: 46)
                    }
                    .accessibilityLabel(zil ? c("\(VAKIT_ADLARI[i]) hatırlatıcısı açık", "\(VAKIT_ADLARI[i]) reminder on")
                                            : c("\(VAKIT_ADLARI[i]) hatırlatıcısı kapalı", "\(VAKIT_ADLARI[i]) reminder off"))
                }
                .padding(.leading, 16).padding(.trailing, 6).padding(.vertical, 10)
                .background(simdiki ? YesilAcik : Color.clear)
            }
        }
    }
}

/// İl ve ilçe seçimi (iki adım).
struct KonumSecici: View {
    let kapatilabilir: Bool
    let onSec: (Konum) -> Void
    let onKapat: () -> Void
    @EnvironmentObject var ayar: Ayar
    @State private var sehir: Yer? = nil
    @State private var liste: [Yer]? = nil
    @State private var hata = false
    @State private var arama = ""
    @State private var deneme = 0

    var body: some View {
        let geriVar = sehir != nil || kapatilabilir
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                if geriVar {
                    Button { if sehir != nil { sehir = nil } else { onKapat() } } label: {
                        Image(systemName: "chevron.left").font(.system(size: 20, weight: .semibold)).foregroundColor(Metin)
                            .frame(width: 44, height: 44)
                    }
                    .accessibilityLabel(c("Geri", "Back"))
                } else {
                    Spacer().frame(width: 12)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(baslik).font(yazi(22, .bold)).foregroundColor(Metin)
                    Text(sehir?.ad ?? (ayar.ulkeAd + " · " + c("Namaz vakitleri seçtiğiniz konuma göre gösterilir", "Prayer times are shown for the location you choose")))
                        .font(yazi(13)).foregroundColor(Soluk)
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 8).padding(.vertical, 8)
            AramaKutusu(metin: $arama).padding(.horizontal, 16).padding(.bottom, 8)

            if hata {
                VStack(spacing: 12) {
                    Text(c("Liste alınamadı. İnternet bağlantınızı kontrol edin.", "The list could not be loaded. Check your internet connection."))
                        .font(yazi(15)).foregroundColor(Metin).multilineTextAlignment(.center)
                    AnaDugme(ad: c("Tekrar dene", "Try again")) { deneme += 1 }
                }
                .padding(32)
                Spacer()
            } else if let l = liste {
                let q = sadelestir(arama.trimmingCharacters(in: .whitespaces))
                let suzulmus = q.isEmpty ? l : l.filter { sadelestir($0.ad).contains(q) }
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(suzulmus) { yer in
                            Button {
                                if let s = sehir { onSec(Konum(sehirId: s.id, sehir: s.ad, ilceId: yer.id, ilce: yer.ad)) }
                                else { sehir = yer }
                            } label: {
                                Text(yer.ad).font(yazi(17)).foregroundColor(Metin)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(.horizontal, 24).padding(.vertical, 15)
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            Ayirici().padding(.horizontal, 16)
                        }
                    }
                }
            } else {
                ProgressView().tint(Yesil).padding(40)
                Spacer()
            }
        }
        .background(Zemin.ignoresSafeArea())
        .task(id: (sehir?.id ?? "-") + "#\(deneme)") { await yukle() }
    }

    private var baslik: String {
        if sehir == nil { return ayar.trUlke ? c("İl seçin", "Select province") : c("Şehir / eyalet seçin", "Select city / state") }
        return ayar.trUlke ? c("İlçe seçin", "Select district") : c("Şehir seçin", "Select city")
    }

    private func yukle() async {
        liste = nil
        hata = false
        arama = ""
        do {
            if let s = sehir {
                let l = try await VakitDeposu.ilceler(s.id)
                // Tek bölgesi olan şehirlerde ikinci adım atlanır.
                if l.count == 1 { onSec(Konum(sehirId: s.id, sehir: s.ad, ilceId: l[0].id, ilce: l[0].ad)); return }
                liste = l
            } else {
                liste = try await VakitDeposu.sehirler()
            }
        } catch {
            if !Task.isCancelled { hata = true }
        }
    }
}
