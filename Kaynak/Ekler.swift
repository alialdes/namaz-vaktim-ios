import SwiftUI
import UIKit
import AudioToolbox

// ───────────────────────── Zikirmatik ─────────────────────────

private struct Zikir {
    let arapca: String
    let tr: String
    let en: String
}

private let ZIKIRLER: [Zikir] = [
    Zikir(arapca: "سُبْحَانَ اللّٰهِ", tr: "Sübhanallah", en: "Subhanallah"),
    Zikir(arapca: "اَلْحَمْدُ لِلّٰهِ", tr: "Elhamdülillah", en: "Alhamdulillah"),
    Zikir(arapca: "اَللّٰهُ اَكْبَرُ", tr: "Allahu ekber", en: "Allahu akbar"),
    Zikir(arapca: "لَا اِلٰهَ اِلَّا اللّٰهُ", tr: "Lâ ilâhe illallah", en: "La ilaha illallah"),
    Zikir(arapca: "اَسْتَغْفِرُ اللّٰهَ", tr: "Estağfirullah", en: "Astaghfirullah"),
    Zikir(arapca: "اَللّٰهُمَّ صَلِّ عَلٰى مُحَمَّدٍ", tr: "Salavat", en: "Salawat")
]
private let HEDEFLER: [Int] = [33, 99, 100, 0]

struct ZikirmatikEkrani: View {
    let onGeri: () -> Void
    @EnvironmentObject var ayar: Ayar
    @State private var secili: Int
    @State private var hedef: Int
    @State private var sayac: Int
    @State private var tamamlanan = 0

    init(onGeri: @escaping () -> Void) {
        self.onGeri = onGeri
        let s = min(max(Ayar.s.sayi("zikirSecili", 0), 0), ZIKIRLER.count - 1)
        _secili = State(initialValue: s)
        _hedef = State(initialValue: Ayar.s.sayi("zikirHedef", 33))
        _sayac = State(initialValue: Ayar.s.sayi("zikir_\(s)", 0))
    }

    private func arttir() {
        sayac += 1
        Ayar.s.sayiYaz("zikir_\(secili)", sayac)
        // Hedefe her ulaşıldığında sesli ve titreşimli uyarı, diğerlerinde hafif titreşim.
        if hedef > 0 && sayac % hedef == 0 {
            tamamlanan = sayac
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            AudioServicesPlaySystemSound(1007)
            AudioServicesPlaySystemSound(kSystemSoundID_Vibrate)
        } else {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        }
    }

    private var gosterilen: Int {
        if hedef <= 0 { return sayac }
        if sayac > 0 && sayac % hedef == 0 { return hedef }
        return sayac % hedef
    }

    private var toplamYazisi: String {
        if hedef > 0 {
            let tur = sayac / hedef
            return c("Toplam: \(sayac) · Tur: \(tur)", "Total: \(sayac) · Rounds: \(tur)")
        }
        return c("Toplam: \(sayac)", "Total: \(sayac)")
    }

    var body: some View {
        VStack(spacing: 0) {
            KesfetBasligi(baslik: c("Zikirmatik", "Dhikr counter"), alt: c("Saymak için daireye dokunun", "Tap the circle to count"), onGeri: onGeri)
            ScrollView {
                VStack(spacing: 0) {
                    zikirSecimi
                    Spacer().frame(height: 18)
                    Text(ZIKIRLER[secili].arapca).font(.system(size: 34)).foregroundColor(Metin)
                        .multilineTextAlignment(.center).lineSpacing(10)
                    Text(c(ZIKIRLER[secili].tr, ZIKIRLER[secili].en)).font(yazi(15)).foregroundColor(Soluk)
                    Spacer().frame(height: 18)
                    daire
                    Spacer().frame(height: 14)
                    altKisim
                }
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 16)
            }
        }
        .task(id: tamamlanan) {
            if tamamlanan <= 0 { return }
            try? await Task.sleep(nanoseconds: 3_000_000_000)
            if !Task.isCancelled { tamamlanan = 0 }
        }
    }

    private var zikirSecimi: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(0..<ZIKIRLER.count, id: \.self) { i in
                    Hap(ad: c(ZIKIRLER[i].tr, ZIKIRLER[i].en), secili: i == secili) {
                        secili = i
                        sayac = Ayar.s.sayi("zikir_\(i)", 0)
                        Ayar.s.sayiYaz("zikirSecili", i)
                    }
                }
            }
            .padding(.vertical, 2).padding(.horizontal, 1)
        }
    }

    private var daire: some View {
        Circle().fill(Yesil)
            .frame(width: 250, height: 250)
            .overlay(
                VStack(spacing: 0) {
                    Text(verbatim: "\(gosterilen)").font(yazi(84, .bold)).foregroundColor(.white)
                        .lineLimit(1).minimumScaleFactor(0.4).padding(.horizontal, 16)
                    if hedef > 0 {
                        Text(verbatim: "/ \(hedef)").font(yazi(18)).foregroundColor(Color.white.opacity(0.85))
                    }
                }
            )
            .contentShape(Circle())
            .onTapGesture { arttir() }
            .accessibilityAddTraits(.isButton)
            .accessibilityLabel(c("Saymak için daireye dokunun", "Tap the circle to count"))
    }

    private var altKisim: some View {
        VStack(spacing: 0) {
            if tamamlanan > 0 {
                Text(c("✓ Hedef tamamlandı: \(hedef)", "✓ Target reached: \(hedef)"))
                    .font(yazi(17, .bold)).foregroundColor(.white)
                    .padding(.horizontal, 18).padding(.vertical, 10)
                    .background(Yesil)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                Spacer().frame(height: 10)
            }
            Text(toplamYazisi).font(yazi(15)).foregroundColor(Metin)
            Spacer().frame(height: 14)
            HStack(spacing: 8) {
                Text(c("Hedef:", "Target:")).font(yazi(14)).foregroundColor(Soluk)
                ForEach(HEDEFLER, id: \.self) { h in
                    Hap(ad: h == 0 ? c("Serbest", "Free") : "\(h)", secili: h == hedef) {
                        hedef = h
                        Ayar.s.sayiYaz("zikirHedef", h)
                    }
                }
            }
            Spacer().frame(height: 14)
            Button {
                sayac = 0
                Ayar.s.sayiYaz("zikir_\(secili)", 0)
            } label: {
                Text(c("Sıfırla", "Reset")).font(yazi(15, .bold)).foregroundColor(Yesil)
                    .padding(.horizontal, 22).padding(.vertical, 10)
                    .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(Cizgi, lineWidth: 1))
            }
            .buttonStyle(.plain)
            Spacer().frame(height: 20)
        }
    }
}

// ───────────────────────── Ramazan ─────────────────────────

private struct RamazanVeri {
    let gunler: [Gun]
    let bugun: Date
    /// Bugünün hicri günü (ayın kaçı).
    let hicriGun: Int
    let ramazanda: Bool
    let yil: Int
    let ilk: Date
    let uzunluk: Int
}

private struct ImsakSatir {
    let tarih: Date
    /// (imsak, iftar) gün içindeki dakika olarak.
    let vakit: (Int, Int)?
    let resmi: Bool
}

struct RamazanEkrani: View {
    let konum: Konum
    let onGeri: () -> Void
    @EnvironmentObject var ayar: Ayar
    @State private var veri: RamazanVeri? = nil
    @State private var hesap: VakitHesabi? = nil
    @State private var oruc: Int64 = 0

    var body: some View {
        VStack(spacing: 0) {
            KesfetBasligi(baslik: c("Ramazan", "Ramadan"), alt: altYazi, onGeri: onGeri)
            if let v = veri {
                ScrollView {
                    icerik(v).padding(.horizontal, 16)
                }
            } else {
                Spacer(minLength: 0)
            }
        }
        .task(id: konum.ilceId) { await yukle() }
    }

    @MainActor
    private func yukle() async {
        let gunler = VakitDeposu.kayitli(konum.ilceId).sorted { $0.tarih < $1.tarih }
        let bugun = gunBasi()
        let hicriHesap = HicriHesap(gunler.first { $0.tarih == bugun }?.hicriKisa, gunler)
        let h = hicriHesap.hicri(bugun)
        let yil = h.1 <= 9 ? h.0 : h.0 + 1
        let v = RamazanVeri(gunler: gunler, bugun: bugun, hicriGun: h.2, ramazanda: h.1 == 9, yil: yil,
                            ilk: hicriHesap.miladi(yil, 9, 1), uzunluk: hicriHesap.ayUzunlugu(yil, 9))
        oruc = (Ayar.s.ud.object(forKey: "oruc_\(yil)") as? NSNumber)?.int64Value ?? 0
        veri = v
        // Resmî vakti olmayan günler güneş konumundan hesaplanır.
        let vh = await Task.detached(priority: .userInitiated) { VakitHesabi.olustur(gunler) }.value
        hesap = vh
    }

    private var altYazi: String? {
        guard let v = veri else { return nil }
        if v.ramazanda { return c("Ramazan'ın \(v.hicriGun). günü", "Day \(v.hicriGun) of Ramadan") }
        let kalan = gunFarki(v.bugun, v.ilk)
        let tarih = tarihBicim(v.ilk, "d MMMM yyyy")
        return c("Ramazan'a \(kalan) gün · \(tarih)", "\(kalan) days to Ramadan · \(tarih)")
    }

    /// Bütün Ramazan günleri: resmî vakit yayımlanmışsa o, yoksa güneş konumundan hesaplanan.
    private func imsakiye(_ v: RamazanVeri) -> [ImsakSatir] {
        var l: [ImsakSatir] = []
        for i in 0..<v.uzunluk {
            let t = gunEkle(v.ilk, i)
            if let x = v.gunler.first(where: { $0.tarih == t }) {
                l.append(ImsakSatir(tarih: t, vakit: (x.vakitler[0], x.vakitler[4]), resmi: true))
            } else {
                l.append(ImsakSatir(tarih: t, vakit: hesap?.imsakIftar(t), resmi: false))
            }
        }
        return l
    }

    @ViewBuilder
    private func icerik(_ v: RamazanVeri) -> some View {
        let satirlar = imsakiye(v)
        let bugunku = v.gunler.first(where: { $0.tarih == v.bugun })
        VStack(alignment: .leading, spacing: 0) {
            if !v.ramazanda {
                kalanKarti(v, satirlar.first?.vakit)
            }
            if v.ramazanda, let g = bugunku {
                let yarin = v.gunler.first(where: { $0.tarih == gunEkle(v.bugun, 1) })
                TimelineView(.periodic(from: .now, by: 1)) { z in
                    sayacKarti(g, yarin, z.date)
                }
            }
            KucukBaslik(ad: c("Oruç takibi · Ramazan \(v.yil)", "Fasting tracker · Ramadan \(v.yil)"))
            orucKarti(v)
            KucukBaslik(ad: c("İmsakiye · Ramazan \(v.yil)", "Ramadan timetable · \(v.yil)"))
            if satirlar.contains(where: { !$0.resmi }) {
                Text(c("≈ işaretli saatler güneşin konumundan hesaplanmıştır (±1 dk). Diyanet o günleri yayımlayınca yerlerini resmî vakitler alır.",
                       "Times marked ≈ are calculated from the sun's position (±1 min). They are replaced by the official times once those are published."))
                    .font(yazi(12)).foregroundColor(Soluk)
                    .padding(.leading, 4).padding(.bottom, 8)
            }
            imsakiyeKarti(v, satirlar)
            Spacer().frame(height: 16)
        }
    }

    private func yesilKart<V: View>(@ViewBuilder _ ic: () -> V) -> some View {
        VStack(alignment: .leading, spacing: 0) { ic() }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Yesil)
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private func kalanKarti(_ v: RamazanVeri, _ ilkGun: (Int, Int)?) -> some View {
        let kalanGun = gunFarki(v.bugun, v.ilk)
        let bicim = "d MMMM yyyy EEEE"
        let baslangic = c("Başlangıç", "Starts") + ": " + tarihBicim(v.ilk, bicim)
        let bayram = c("Ramazan Bayramı", "Eid al-Fitr") + ": " + tarihBicim(gunEkle(v.ilk, v.uzunluk), bicim)
        return yesilKart {
            Text(c("Ramazan'a kalan süre", "Time left until Ramadan")).font(yazi(15)).foregroundColor(Color.white.opacity(0.9))
            Text(c("\(kalanGun) gün", "\(kalanGun) days")).font(yazi(46, .bold)).foregroundColor(.white)
            Spacer().frame(height: 6)
            Text(baslangic).font(yazi(15, .bold)).foregroundColor(.white)
            Text(bayram).font(yazi(15)).foregroundColor(.white)
            if let ig = ilkGun {
                Spacer().frame(height: 10)
                HStack {
                    Text(c("İlk gün", "First day") + " · " + c("İmsak ", "Imsak ") + saatYazi(ig.0))
                        .font(yazi(15, .bold)).foregroundColor(.white)
                    Spacer(minLength: 8)
                    Text(c("İftar ", "Iftar ") + saatYazi(ig.1)).font(yazi(15, .bold)).foregroundColor(.white)
                }
            }
        }
    }

    private func sayacHedefi(_ g: Gun, _ yarin: Gun?, _ simdi: Date) -> (String, Date) {
        let imsak = g.an(0)
        let iftar = g.an(4)
        if simdi < imsak { return (c("Sahurun bitmesine kalan", "Time left for suhoor"), imsak) }
        if simdi < iftar { return (c("İftara kalan süre", "Time until iftar"), iftar) }
        if let y = yarin { return (c("Yarınki imsaka kalan", "Time until tomorrow's imsak"), y.an(0)) }
        return ("", simdi)
    }

    private func sayacKarti(_ g: Gun, _ yarin: Gun?, _ simdi: Date) -> some View {
        let h = sayacHedefi(g, yarin, simdi)
        let kalan = Int(h.1.timeIntervalSince(simdi))
        return yesilKart {
            if !h.0.isEmpty {
                Text(h.0).font(yazi(15)).foregroundColor(Color.white.opacity(0.9))
                Text(sayacYazi(kalan)).font(yazi(46, .bold)).monospacedDigit().foregroundColor(.white)
                Spacer().frame(height: 8)
            }
            HStack {
                Text(c("İmsak ", "Imsak ") + saatYazi(g.vakitler[0])).font(yazi(17, .bold)).foregroundColor(.white)
                Spacer(minLength: 8)
                Text(c("İftar ", "Iftar ") + saatYazi(g.vakitler[4])).font(yazi(17, .bold)).foregroundColor(.white)
            }
        }
    }

    private func tutuldu(_ gun: Int) -> Bool {
        (oruc >> Int64(gun)) & 1 == 1
    }

    private func orucDegistir(_ gun: Int, _ yil: Int) {
        let bit: Int64 = Int64(1) << Int64(gun)
        oruc = oruc ^ bit
        Ayar.s.ud.set(NSNumber(value: oruc), forKey: "oruc_\(yil)")
    }

    private func orucKarti(_ v: RamazanVeri) -> some View {
        let sayi = oruc.nonzeroBitCount
        let satirSayisi = (v.uzunluk + 5) / 6
        return Kart {
            VStack(alignment: .leading, spacing: 0) {
                Text(c("Tutulan: \(sayi) / \(v.uzunluk) gün", "Fasted: \(sayi) / \(v.uzunluk) days"))
                    .font(yazi(15, .bold)).foregroundColor(Metin)
                Text(c("Tuttuğunuz günlere dokunarak işaretleyin.", "Tap the days you fasted."))
                    .font(yazi(12)).foregroundColor(Soluk)
                Spacer().frame(height: 8)
                ForEach(0..<satirSayisi, id: \.self) { s in
                    HStack(spacing: 6) {
                        ForEach(1...6, id: \.self) { k in
                            orucHucresi(s * 6 + k, v)
                        }
                    }
                }
            }
            .padding(12)
        }
    }

    @ViewBuilder
    private func orucHucresi(_ gun: Int, _ v: RamazanVeri) -> some View {
        if gun <= v.uzunluk {
            let dolu = tutuldu(gun)
            let bugunMu = v.ramazanda && gun == v.hicriGun
            let sekil = RoundedRectangle(cornerRadius: 10, style: .continuous)
            Button { orucDegistir(gun, v.yil) } label: {
                Text(verbatim: "\(gun)").font(yazi(14, .bold)).foregroundColor(dolu ? Color.white : Metin)
                    .frame(maxWidth: .infinity).frame(height: 40)
                    .background(dolu ? Yesil : IkonZemin)
                    .clipShape(sekil)
                    .overlay(sekil.stroke(bugunMu ? Yesil : Color.clear, lineWidth: 2))
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .padding(.vertical, 3)
        } else {
            Color.clear.frame(maxWidth: .infinity).frame(height: 40).padding(.vertical, 3)
        }
    }

    private func imsakiyeKarti(_ v: RamazanVeri, _ satirlar: [ImsakSatir]) -> some View {
        Kart {
            ForEach(0..<satirlar.count, id: \.self) { i in
                if i > 0 { Ayirici() }
                imsakSatiri(i, satirlar[i], satirlar[i].tarih == v.bugun)
            }
        }
    }

    private func imsakSatiri(_ i: Int, _ s: ImsakSatir, _ bugunMu: Bool) -> some View {
        let isaret = s.resmi ? "" : "≈"
        let imsak = s.vakit.map { saatYazi($0.0) } ?? "—"
        let iftar = s.vakit.map { saatYazi($0.1) } ?? "—"
        return HStack(spacing: 0) {
            Text(verbatim: "\(i + 1)").font(yazi(13, .bold)).foregroundColor(Yesil).frame(width: 30, alignment: .leading)
            Text(tarihBicim(s.tarih, "d MMM EEE")).font(yazi(14)).foregroundColor(Metin).lineLimit(1)
                .frame(maxWidth: .infinity, alignment: .leading)
            Text(c("İmsak ", "Imsak ") + isaret + imsak).font(yazi(14)).foregroundColor(Metin).lineLimit(1)
            Spacer().frame(width: 14)
            Text(c("İftar ", "Iftar ") + isaret + iftar).font(yazi(14, .bold)).foregroundColor(Metin).lineLimit(1)
        }
        .padding(.horizontal, 14).padding(.vertical, 9)
        .background(bugunMu ? YesilAcik : Color.clear)
    }
}

// ───────────────────────── Aylık vakit çizelgesi ─────────────────────────

struct CizelgeEkrani: View {
    let konum: Konum
    let onGeri: () -> Void
    @EnvironmentObject var ayar: Ayar
    @State private var gunler: [Gun] = []

    private let bicim = "dd MMM EEE"

    private func yukle() {
        let dun = gunEkle(gunBasi(), -1)
        gunler = VakitDeposu.kayitli(konum.ilceId).sorted { $0.tarih < $1.tarih }.filter { $0.tarih >= dun }
    }

    private func paylasimMetni() -> String {
        var s = "Namaz Vaktim · \(konum.baslik)\n"
        s += c("Tarih", "Date") + " | " + VAKIT_ADLARI.joined(separator: " | ") + "\n"
        for g in gunler {
            let saatler = g.vakitler.map { saatYazi($0) }.joined(separator: " | ")
            s += tarihBicim(g.tarih, bicim) + " | " + saatler + "\n"
        }
        return s
    }

    var body: some View {
        GeometryReader { geo in
            let tarihGenislik = max(0, geo.size.width - 20) * 1.7 / 7.7
            VStack(spacing: 0) {
                ustSatir
                basliklar(tarihGenislik)
                if gunler.isEmpty {
                    Text(c("Kayıtlı vakit bulunamadı. Vakitler ekranını açıp tekrar deneyin.", "No saved times. Open the Times screen and try again."))
                        .font(yazi(14)).foregroundColor(Soluk)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(16)
                }
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(gunler) { g in
                            satir(g, tarihGenislik)
                            Ayirici()
                        }
                    }
                }
            }
        }
        .task(id: konum.ilceId) { yukle() }
    }

    private var ustSatir: some View {
        let alt = konum.baslik + c(" · \(gunler.count) gün", " · \(gunler.count) days")
        return HStack(spacing: 0) {
            KesfetBasligi(baslik: c("Aylık vakit çizelgesi", "Monthly timetable"), alt: alt, onGeri: onGeri)
            ShareLink(item: paylasimMetni()) {
                Text(c("Paylaş", "Share")).font(yazi(15, .bold)).foregroundColor(.white)
                    .padding(.horizontal, 14).padding(.vertical, 9)
                    .background(Yesil)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
            .padding(.trailing, 12)
        }
    }

    private func basliklar(_ tarihGenislik: CGFloat) -> some View {
        let adlar = VAKIT_ADLARI
        return HStack(spacing: 0) {
            Text(c("Tarih", "Date")).font(yazi(11, .bold)).foregroundColor(Soluk)
                .frame(width: tarihGenislik, alignment: .leading)
            ForEach(0..<adlar.count, id: \.self) { i in
                Text(adlar[i]).font(yazi(11, .bold)).foregroundColor(Soluk).lineLimit(1).minimumScaleFactor(0.6)
                    .frame(maxWidth: .infinity)
            }
        }
        .padding(.horizontal, 10).padding(.vertical, 8)
        .background(IkonZemin)
    }

    private func satir(_ g: Gun, _ tarihGenislik: CGFloat) -> some View {
        let bu = g.tarih == gunBasi()
        let kalinlik: Font.Weight = bu ? .bold : .regular
        return HStack(spacing: 0) {
            Text(tarihBicim(g.tarih, bicim)).font(yazi(12, kalinlik)).foregroundColor(Metin)
                .lineLimit(1).minimumScaleFactor(0.7)
                .frame(width: tarihGenislik, alignment: .leading)
            ForEach(0..<g.vakitler.count, id: \.self) { i in
                Text(saatYazi(g.vakitler[i])).font(yazi(13, kalinlik)).foregroundColor(Metin).lineLimit(1)
                    .frame(maxWidth: .infinity)
            }
        }
        .padding(.horizontal, 10).padding(.vertical, 10)
        .background(bu ? YesilAcik : Color.clear)
    }
}
