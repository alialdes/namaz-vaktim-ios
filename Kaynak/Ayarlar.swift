import SwiftUI
import UserNotifications

/// Widget arka plan renkleri: Türkçe ad, İngilizce ad, renk (0 = tema rengi).
let WIDGET_RENKLERI: [(String, String, UInt32)] = [
    ("Tema rengi", "Theme colour", 0),
    ("Yeşil", "Green", 0xFF4A6B55),
    ("Koyu yeşil", "Dark green", 0xFF1F3A2D),
    ("Zümrüt", "Emerald", 0xFF0F6B4F),
    ("Turkuaz", "Teal", 0xFF0F5C63),
    ("Lacivert", "Navy", 0xFF1D3550),
    ("Gece mavisi", "Midnight blue", 0xFF14243A),
    ("Mavi", "Blue", 0xFF2B5C9E),
    ("Mor", "Purple", 0xFF4B3F72),
    ("Bordo", "Burgundy", 0xFF6B2D3A),
    ("Kiremit", "Terracotta", 0xFF9A4B32),
    ("Kahve", "Brown", 0xFF5A4634),
    ("Altın", "Gold", 0xFF8A6A1F),
    ("Gri", "Grey", 0xFF4A4F57),
    ("Siyah", "Black", 0xFF111111),
    ("Yarı saydam", "Translucent", 0x99000000)
]

struct AyarlarEkrani: View {
    let konum: Konum
    let onKonum: () -> Void
    @EnvironmentObject var ayar: Ayar
    @State private var ulkeAcik = false
    @State private var bildirimKapali = false

    private var acikZilSayisi: Int { (0..<6).filter { ayar.hatirlat($0) }.count }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                EkranBasligi(baslik: c("Ayarlar", "Settings"))
                bolgeBolumleri
                AcilirBolum(ikon: "mappin.and.ellipse", ad: c("Konum", "Location"), ozet: konum.baslik, onDogrudan: onKonum)
                hatirlaticiBolumu
                widgetBolumu
                temaBolumu
                AcilirBolum(ikon: "headphones", ad: c("Ayet sesi", "Verse audio"), ozet: OKUYUCULAR.first { $0.0 == ayar.okuyucu }?.1) {
                    Kart {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(c("Okuyucu", "Reciter")).font(yazi(13)).foregroundColor(Soluk).padding(.leading, 4)
                            AcilirSecim(secili: ayar.okuyucu, secenekler: OKUYUCULAR) { k in
                                ayar.okuyucu = k
                                AyetCalar.s.durdur()
                            }
                        }
                        .padding(.horizontal, 16).padding(.vertical, 12)
                    }
                }
                hakkindaBolumu
                Spacer().frame(height: 12)
            }
            .padding(16)
        }
        .sheet(isPresented: $ulkeAcik) {
            UlkePenceresi(onKapat: { ulkeAcik = false }) { u in
                ulkeAcik = false
                if u.id != ayar.ulkeId {
                    ayar.ulkeKaydet(u)
                    Zamanlayici.kur()
                }
            }
            .environmentObject(ayar)
        }
        .task(id: ayar.surum) {
            let d = await UNUserNotificationCenter.current().notificationSettings()
            bildirimKapali = d.authorizationStatus == .denied
        }
    }

    // ───────── Ülke, dil, meal ─────────

    @ViewBuilder
    private var bolgeBolumleri: some View {
        AcilirBolum(ikon: "globe", ad: c("Ülke", "Country"), ozet: ayar.ulkeAd, onDogrudan: { ulkeAcik = true })
        AcilirBolum(ikon: "bubble.left", ad: c("Dil", "Language"), ozet: DILLER.first { $0.0 == ayar.dil }?.1) {
            VStack(spacing: 8) {
                ForEach(DILLER, id: \.0) { kod, ad in
                    Secenek(ad: ad, secili: ayar.dil == kod) {
                        if ayar.dil != kod {
                            ayar.dil = kod
                            Zamanlayici.kur()
                        }
                    }
                }
            }
        }
        AcilirBolum(ikon: "book", ad: c("Yazılı meal", "Written translation"), ozet: mealBilgi(ayar.meal).ad) {
            VStack(spacing: 8) {
                ForEach(MEALLER) { m in
                    Secenek(ad: m.ad, alt: m.kod == "tr" ? "Türkçe" : (m.kod == "en" ? "English" : "Bahasa Melayu"), secili: ayar.meal == m.kod) {
                        ayar.meal = m.kod
                    }
                }
            }
        }
    }

    // ───────── Hatırlatıcılar ─────────

    private func anahtar(_ acik: Bool, _ degis: @escaping (Bool) -> Void) -> some View {
        Toggle("", isOn: Binding(get: { acik }, set: degis)).labelsHidden().tint(Yesil)
    }

    private var hatirlaticiBolumu: some View {
        AcilirBolum(ikon: "bell.fill", ad: c("Vakit hatırlatıcıları", "Prayer reminders"), ozet: "\(acikZilSayisi) / 6") {
            Kart {
                ForEach(0..<6, id: \.self) { i in
                    if i > 0 { Ayirici() }
                    HStack {
                        Text(VAKIT_ADLARI[i]).font(yazi(17)).foregroundColor(Metin)
                        Spacer()
                        anahtar(ayar.hatirlat(i)) { v in
                            ayar.hatirlatAyarla(i, v)
                            if v { Zamanlayici.izinIste() }
                            Zamanlayici.kur()
                        }
                    }
                    .padding(.horizontal, 16).padding(.vertical, 8)
                }
            }
            Spacer().frame(height: 10)
            Kart {
                HStack(alignment: .center) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(c("Vakit girince ezan sesi", "Adhan when the time begins")).font(yazi(17)).foregroundColor(Metin)
                        Text(c("Yukarıda açık olan vakitlerde bildirimle birlikte ezan okunur (güneş doğuşu hariç). iPhone'da bildirim sesi en çok 30 saniye sürer; telefon sessizdeyken çalmaz.",
                               "Plays the adhan with the notification for the prayers enabled above (except sunrise). On iPhone a notification sound lasts at most 30 seconds; silent when the phone is muted."))
                            .font(yazi(13)).foregroundColor(Soluk)
                    }
                    Spacer(minLength: 8)
                    anahtar(ayar.mantik("ezan")) { v in
                        ayar.mantikYaz("ezan", v)
                        if v { Zamanlayici.izinIste() }
                        Zamanlayici.kur()
                    }
                }
                .padding(.horizontal, 16).padding(.vertical, 10)
            }
            Spacer().frame(height: 10)
            Text(c("Ne zaman haber verilsin?", "When should we notify you?")).font(yazi(14)).foregroundColor(Metin)
                .padding(.leading, 4).padding(.bottom, 6)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(HATIRLATMA_SECENEKLERI, id: \.self) { dk in
                        Hap(ad: dk == 0 ? c("Vaktinde", "On time") : c("\(dk) dk önce", "\(dk) min before"), secili: ayar.sayi("once", 0) == dk) {
                            ayar.sayiYaz("once", dk)
                            Zamanlayici.kur()
                        }
                    }
                }
                .padding(.vertical, 1).padding(.horizontal, 1)
            }
            Text(c("Hatırlatıcılar önceden planlanır. Sonraki günlerin de planlanması için uygulamayı birkaç günde bir açın.",
                   "Reminders are scheduled in advance. Open the app every few days so the following days are scheduled too."))
                .font(yazi(12)).foregroundColor(Soluk).padding(.top, 8).padding(.leading, 4)
            if acikZilSayisi > 0 && bildirimKapali {
                HStack {
                    Text(c("Bildirim izni kapalı. Hatırlatıcıların görünmesi için izin verin.", "Notifications are turned off. Allow them so reminders can appear."))
                        .font(yazi(13)).foregroundColor(Metin)
                    Spacer(minLength: 4)
                    Button(c("İzin ver", "Allow")) {
                        if let u = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(u) }
                    }
                    .font(yazi(14, .bold)).foregroundColor(Yesil)
                }
                .padding(.horizontal, 14).padding(.vertical, 10)
                .background(YesilAcik).clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .padding(.top, 10)
            }
        }
    }

    // ───────── Widget ─────────

    private var widgetBolumu: some View {
        let widgetRenk = UInt32(truncatingIfNeeded: ayar.sayi("widgetRenk", 0))
        let secili = WIDGET_RENKLERI.first { $0.2 == widgetRenk } ?? WIDGET_RENKLERI[0]
        return AcilirBolum(ikon: "square.grid.2x2.fill", ad: c("Widget ve kilit ekranı", "Widget and lock screen"), ozet: c(secili.0, secili.1)) {
            Text(c("ANA EKRAN", "HOME SCREEN")).font(yazi(12, .bold)).foregroundColor(Soluk).padding(.leading, 6).padding(.bottom, 6)
            Kart {
                VStack(alignment: .leading, spacing: 0) {
                    Text(c("Sıradaki vakti ve kalan süreyi ana ekranınızda görün. Uygulamayı açmadan vakitleri takip edebilirsiniz.", "See the next prayer and the time left on your home screen, without opening the app."))
                        .font(yazi(14)).foregroundColor(Soluk)
                    Text(c("Eklemek için ana ekranda boş bir yere uzun basın, üstteki Düzenle (+) düğmesine dokunup Namaz Vaktim'i seçin.",
                           "To add it, long-press an empty area of the home screen, tap Edit (+) at the top and choose Namaz Vaktim."))
                        .font(yazi(13)).foregroundColor(Metin).padding(.top, 10)
                    Text(c("Widget arka planı: \(secili.0)", "Widget background: \(secili.1)")).font(yazi(15, .bold)).foregroundColor(Metin)
                        .padding(.top, 14).padding(.bottom, 8)
                    ForEach(0..<2, id: \.self) { satir in
                        HStack(spacing: 8) {
                            ForEach(0..<8, id: \.self) { sutun in
                                renkKutusu(WIDGET_RENKLERI[satir * 8 + sutun].2, widgetRenk)
                            }
                        }
                        .padding(.bottom, 8)
                    }
                }
                .padding(16)
            }
            Spacer().frame(height: 14)
            Text(c("KİLİT EKRANI", "LOCK SCREEN")).font(yazi(12, .bold)).foregroundColor(Soluk).padding(.leading, 6).padding(.bottom, 6)
            Kart {
                VStack(alignment: .leading, spacing: 2) {
                    Text(c("Kilit ekranında geri sayım", "Countdown on the lock screen")).font(yazi(17)).foregroundColor(Metin)
                    Text(c("Kilit ekranına uzun basıp Özelleştir'e dokunun ve widget alanına Namaz Vaktim'i ekleyin. Sıradaki vakit ve kalan süre kilit ekranında görünür.",
                           "Long-press the lock screen, tap Customize and add Namaz Vaktim to the widget area. The next prayer and the time left appear on the lock screen."))
                        .font(yazi(13)).foregroundColor(Soluk)
                }
                .padding(.horizontal, 16).padding(.vertical, 12)
            }
        }
    }

    private func renkKutusu(_ deger: UInt32, _ seciliDeger: UInt32) -> some View {
        let secili = deger == seciliDeger
        return Button {
            ayar.sayiYaz("widgetRenk", Int(deger))
            Zamanlayici.kur()
        } label: {
            ZStack {
                RoundedRectangle(cornerRadius: 10, style: .continuous).fill(deger == 0 ? Yesil : Color(hex: deger))
                RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(secili ? Metin : Cizgi, lineWidth: secili ? 3 : 1)
                Text(secili ? "✓" : (deger == 0 ? "T" : "")).font(.system(size: 14, weight: .bold)).foregroundColor(.white)
            }
            .frame(maxWidth: .infinity).frame(height: 34)
        }
        .buttonStyle(.plain)
    }

    // ───────── Tema ─────────

    private var temaBolumu: some View {
        AcilirBolum(ikon: "paintpalette.fill", ad: c("Tema", "Theme"), ozet: temaYazi(Tema.p.ad)) {
            Kart {
                ForEach(0..<Tema.liste.count, id: \.self) { i in
                    let p = Tema.liste[i]
                    let secili = ayar.tema == i
                    if i > 0 { Ayirici() }
                    Button {
                        ayar.tema = i
                        Zamanlayici.kur()
                    } label: {
                        HStack(spacing: 14) {
                            ZStack {
                                Circle().fill(p.zemin).frame(width: 40, height: 40)
                                Circle().stroke(Cizgi, lineWidth: 1).frame(width: 40, height: 40)
                                Circle().fill(p.ana).frame(width: 24, height: 24)
                            }
                            VStack(alignment: .leading, spacing: 1) {
                                Text(temaYazi(p.ad)).font(yazi(17, secili ? .bold : .regular)).foregroundColor(Metin)
                                Text(temaYazi(p.aciklama)).font(yazi(13)).foregroundColor(Soluk)
                            }
                            Spacer(minLength: 4)
                            if secili { Text(c("Seçili", "Selected")).font(yazi(14, .bold)).foregroundColor(Yesil) }
                        }
                        .padding(.horizontal, 16).padding(.vertical, 12)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    // ───────── Hakkında ─────────

    private var hakkindaBolumu: some View {
        let surum = (Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String) ?? ""
        let kaynaklarTr: String = "Vakitler: Diyanet İşleri Başkanlığı (bütün ülkeler, ezanvakti.emushaf.net üzerinden). Veriler cihazda saklanır.\n\nMealler: Diyanet Vakfı, Saheeh International, Abdullah Basmeih (quran-api açık veri deposundan indirilir).\n\nAyet sesi: everyayah.com. Kelime anlamları: quran.com, quranwbw.com. Yer koordinatları: Open-Meteo. Yakındaki camiler: OpenStreetMap verileri."
        let kaynaklarEn: String = "Prayer times: Diyanet (all countries, via ezanvakti.emushaf.net). Data is stored on the device.\n\nTranslations: Diyanet Vakfı, Saheeh International, Abdullah Basmeih (downloaded from the open quran-api repository).\n\nVerse audio: everyayah.com. Word meanings: quran.com, quranwbw.com. Place coordinates: Open-Meteo. Nearby mosques: OpenStreetMap data."
        let kaynaklar = c(kaynaklarTr, kaynaklarEn)
        return AcilirBolum(ikon: "info.circle", ad: c("Hakkında", "About"), ozet: c("Sürüm \(surum)", "Version \(surum)")) {
            Kart {
                VStack(alignment: .leading, spacing: 0) {
                    Text("Namaz Vaktim").font(yazi(17, .bold)).foregroundColor(Metin)
                    Text(c("Hazırlayan: Ali ÇOLAKEL", "Created by Ali ÇOLAKEL")).font(yazi(15, .medium)).foregroundColor(Yesil)
                    Text(c("Bu uygulama sadece Sadaka-i cariye için yapılmıştır", "This app was made solely as sadaqah jariyah (ongoing charity)"))
                        .font(yazi(14)).foregroundColor(Metin).padding(.top, 4)
                    Text(kaynaklar)
                        .font(yazi(13)).foregroundColor(Soluk).padding(.top, 16)
                    Text(c("Dualar: Hısnul Müslim (Said b. Ali el-Kahtânî); anlamlar ve okunuşlar bu uygulama için hazırlanmıştır. Türk hattı Kur'an metni: alperenugus/Kuran (CC BY 4.0).",
                           "Duas: Hisnul Muslim (Sa'id b. Ali al-Qahtani); meanings and transliterations were prepared for this app. Turkish-script Qur'an text: alperenugus/Kuran (CC BY 4.0)."))
                        .font(yazi(13)).foregroundColor(Soluk).padding(.top, 16)
                }
                .padding(16)
            }
        }
    }
}
