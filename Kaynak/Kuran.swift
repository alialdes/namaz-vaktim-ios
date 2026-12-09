import SwiftUI

// ───────────────────────── Kur'an meali: veri ─────────────────────────

struct Ayet: Identifiable, Equatable {
    let sure: Int
    let no: Int
    let metin: String
    var id: Int { sure * 1000 + no }
}

let SURE_ADLARI_TR = [
    "Fâtiha", "Bakara", "Âl-i İmrân", "Nisâ", "Mâide", "En'âm", "A'râf", "Enfâl", "Tevbe", "Yûnus",
    "Hûd", "Yûsuf", "Ra'd", "İbrâhîm", "Hicr", "Nahl", "İsrâ", "Kehf", "Meryem", "Tâhâ",
    "Enbiyâ", "Hac", "Mü'minûn", "Nûr", "Furkân", "Şuarâ", "Neml", "Kasas", "Ankebût", "Rûm",
    "Lokmân", "Secde", "Ahzâb", "Sebe'", "Fâtır", "Yâsîn", "Sâffât", "Sâd", "Zümer", "Mü'min",
    "Fussilet", "Şûrâ", "Zuhruf", "Duhân", "Câsiye", "Ahkâf", "Muhammed", "Fetih", "Hucurât", "Kâf",
    "Zâriyât", "Tûr", "Necm", "Kamer", "Rahmân", "Vâkıa", "Hadîd", "Mücâdele", "Haşr", "Mümtehine",
    "Saff", "Cum'a", "Münâfikûn", "Teğâbün", "Talâk", "Tahrîm", "Mülk", "Kalem", "Hâkka", "Meâric",
    "Nûh", "Cin", "Müzzemmil", "Müddessir", "Kıyâmet", "İnsân", "Mürselât", "Nebe'", "Nâziât", "Abese",
    "Tekvîr", "İnfitâr", "Mutaffifîn", "İnşikâk", "Bürûc", "Târık", "A'lâ", "Gâşiye", "Fecr", "Beled",
    "Şems", "Leyl", "Duhâ", "İnşirâh", "Tîn", "Alak", "Kadr", "Beyyine", "Zilzâl", "Âdiyât",
    "Kâria", "Tekâsür", "Asr", "Hümeze", "Fîl", "Kureyş", "Mâûn", "Kevser", "Kâfirûn", "Nasr",
    "Tebbet", "İhlâs", "Felak", "Nâs"
]

let SURE_ADLARI_EN = [
    "Al-Fatihah", "Al-Baqarah", "Ali 'Imran", "An-Nisa", "Al-Ma'idah", "Al-An'am", "Al-A'raf", "Al-Anfal", "At-Tawbah", "Yunus",
    "Hud", "Yusuf", "Ar-Ra'd", "Ibrahim", "Al-Hijr", "An-Nahl", "Al-Isra", "Al-Kahf", "Maryam", "Ta-Ha",
    "Al-Anbiya", "Al-Hajj", "Al-Mu'minun", "An-Nur", "Al-Furqan", "Ash-Shu'ara", "An-Naml", "Al-Qasas", "Al-'Ankabut", "Ar-Rum",
    "Luqman", "As-Sajdah", "Al-Ahzab", "Saba", "Fatir", "Ya-Sin", "As-Saffat", "Sad", "Az-Zumar", "Ghafir",
    "Fussilat", "Ash-Shura", "Az-Zukhruf", "Ad-Dukhan", "Al-Jathiyah", "Al-Ahqaf", "Muhammad", "Al-Fath", "Al-Hujurat", "Qaf",
    "Adh-Dhariyat", "At-Tur", "An-Najm", "Al-Qamar", "Ar-Rahman", "Al-Waqi'ah", "Al-Hadid", "Al-Mujadila", "Al-Hashr", "Al-Mumtahanah",
    "As-Saff", "Al-Jumu'ah", "Al-Munafiqun", "At-Taghabun", "At-Talaq", "At-Tahrim", "Al-Mulk", "Al-Qalam", "Al-Haqqah", "Al-Ma'arij",
    "Nuh", "Al-Jinn", "Al-Muzzammil", "Al-Muddaththir", "Al-Qiyamah", "Al-Insan", "Al-Mursalat", "An-Naba", "An-Nazi'at", "'Abasa",
    "At-Takwir", "Al-Infitar", "Al-Mutaffifin", "Al-Inshiqaq", "Al-Buruj", "At-Tariq", "Al-A'la", "Al-Ghashiyah", "Al-Fajr", "Al-Balad",
    "Ash-Shams", "Al-Layl", "Ad-Duha", "Ash-Sharh", "At-Tin", "Al-'Alaq", "Al-Qadr", "Al-Bayyinah", "Az-Zalzalah", "Al-'Adiyat",
    "Al-Qari'ah", "At-Takathur", "Al-'Asr", "Al-Humazah", "Al-Fil", "Quraysh", "Al-Ma'un", "Al-Kawthar", "Al-Kafirun", "An-Nasr",
    "Al-Masad", "Al-Ikhlas", "Al-Falaq", "An-Nas"
]

var SURE_ADLARI: [String] { Ayar.s.en ? SURE_ADLARI_EN : SURE_ADLARI_TR }

/// Arama metnini kelimelere ayırır: sadeleştirilmiş, en az iki harfli kelimeler.
func aramaKelimeleri(_ s: String) -> [String] {
    sadelestir(s.trimmingCharacters(in: .whitespacesAndNewlines))
        .split(whereSeparator: { $0.isWhitespace })
        .map(String.init)
        .filter { $0.utf16.count >= 2 }
}

/// Yazılı meal. Metin uygulamayla birlikte gelmez; ilk kullanımda açık kaynaklı quran-api
/// deposundan indirilir, cihazda küçük bir dosyada saklanır ve bellekte tutulur.
final class MealDeposu: @unchecked Sendable {
    /// Birkaç ayeti tek cümlede çeviren meallerde, sonraki ayetlere konan yönlendirme notunun başı.
    static let TOPLU = "↑ "

    private static var depolar: [String: MealDeposu] = [:]
    private static let depoKilit = NSLock()

    /// Meal koduna göre paylaşılan depo.
    static func al(_ kod: String) -> MealDeposu {
        depoKilit.lock(); defer { depoKilit.unlock() }
        let b = mealBilgi(kod)
        if let d = depolar[b.kod] { return d }
        let d = MealDeposu(b)
        depolar[b.kod] = d
        return d
    }

    let bilgi: MealBilgi
    private let kilit = NSLock()
    private var yuklendi = false
    private var ayetler: [Ayet] = []
    /// Arama için sadeleştirilmiş metinler; ilk aramada hazırlanır.
    private var sade: [String]? = nil
    /// sureIlk[s]: s. surenin ilk ayetinin sırası; sureIlk[115] toplam ayet sayısı.
    private var sureIlk = [Int](repeating: 0, count: 116)

    init(_ bilgi: MealBilgi) { self.bilgi = bilgi }

    private var kaynaklar: [String] {
        ["https://cdn.jsdelivr.net/gh/fawazahmed0/quran-api@1/editions/\(bilgi.surum).min.json",
         "https://raw.githubusercontent.com/fawazahmed0/quran-api/1/editions/\(bilgi.surum).min.json"]
    }

    private var dosya: URL { VakitDeposu.klasor.appendingPathComponent(bilgi.dosya) }

    /// Kilit tutulurken çağrılır.
    private func kur(_ liste: [Ayet]) {
        ayetler = liste
        sade = nil
        var ilk = [Int](repeating: -1, count: 116)
        for (i, a) in liste.enumerated() where a.sure >= 1 && a.sure <= 114 && ilk[a.sure] < 0 { ilk[a.sure] = i }
        ilk[115] = liste.count
        var s = 114
        while s >= 1 {
            if ilk[s] < 0 { ilk[s] = ilk[s + 1] }
            s -= 1
        }
        ilk[0] = 0
        sureIlk = ilk
    }

    /// Kilit tutulurken çağrılır: dosyadaki meali belleğe alır.
    private func yukle() {
        if yuklendi { return }
        yuklendi = true
        guard let veri = try? Data(contentsOf: dosya),
              let kok = (try? JSONSerialization.jsonObject(with: veri)) as? [String: Any],
              let s = kok["s"] as? [Int], let n = kok["n"] as? [Int], let m = kok["m"] as? [String],
              s.count == n.count, s.count == m.count else { return }
        var liste: [Ayet] = []
        liste.reserveCapacity(s.count)
        for i in 0..<s.count { liste.append(Ayet(sure: s[i], no: n[i], metin: m[i])) }
        kur(liste)
    }

    func hazir() -> Bool {
        kilit.lock(); defer { kilit.unlock() }
        yukle()
        return ayetler.count >= 6000
    }

    /// Ağdan indirir, dosyaya yazar ve belleğe alır.
    func indir() async throws {
        var hata: Error? = nil
        for adres in kaynaklar {
            do {
                let govde = try await httpGet(adres)
                let liste = try MealDeposu.coz(govde)
                kaydet(liste)
                return
            } catch {
                hata = error
            }
        }
        throw hata ?? AgHatasi.bos
    }

    private static func coz(_ govde: Data) throws -> [Ayet] {
        guard let kok = (try? JSONSerialization.jsonObject(with: govde)) as? [String: Any],
              let dizi = kok["quran"] as? [[String: Any]], dizi.count >= 6000 else { throw AgHatasi.bos }
        let n = dizi.count
        var sureler = [Int](repeating: 0, count: n)
        var nolar = [Int](repeating: 0, count: n)
        var metinler = [String](repeating: "", count: n)
        for i in 0..<n {
            let o = dizi[i]
            guard let s = o["chapter"] as? Int, let a = o["verse"] as? Int, let t = o["text"] as? String else { throw AgHatasi.bos }
            sureler[i] = s
            nolar[i] = a
            metinler[i] = t.replacingOccurrences(of: "´", with: "'").trimmingCharacters(in: .whitespacesAndNewlines)
        }
        // Bazı mealler birkaç ayeti tek cümlede çevirir ve aynı metni her ayete yazar:
        // metin ilk ayette kalır, diğerlerine kısa bir yönlendirme konur.
        var bas = 0
        while bas < n {
            var son = bas
            while son + 1 < n && sureler[son + 1] == sureler[bas] && metinler[son + 1] == metinler[bas] { son += 1 }
            if son > bas {
                metinler[bas] = "(\(nolar[bas])–\(nolar[son])) \(metinler[bas])"
                for x in (bas + 1)...son {
                    metinler[x] = "\(TOPLU)\(nolar[bas])–\(nolar[son]). ayetler birlikte çevrilmiştir; meali \(nolar[bas]). ayettedir."
                }
            }
            bas = son + 1
        }
        var liste: [Ayet] = []
        liste.reserveCapacity(n)
        for i in 0..<n { liste.append(Ayet(sure: sureler[i], no: nolar[i], metin: metinler[i])) }
        liste.sort { $0.sure != $1.sure ? $0.sure < $1.sure : $0.no < $1.no }
        return liste
    }

    private func kaydet(_ liste: [Ayet]) {
        let kok: [String: Any] = ["s": liste.map { $0.sure }, "n": liste.map { $0.no }, "m": liste.map { $0.metin }]
        if let veri = try? JSONSerialization.data(withJSONObject: kok) {
            try? veri.write(to: dosya, options: .atomic)
        }
        kilit.lock(); defer { kilit.unlock() }
        yuklendi = true
        kur(liste)
    }

    func ayetSayilari() -> [Int: Int] {
        kilit.lock(); defer { kilit.unlock() }
        yukle()
        var m: [Int: Int] = [:]
        for a in ayetler { m[a.sure, default: 0] += 1 }
        return m
    }

    func sure(_ no: Int) -> [Ayet] {
        kilit.lock(); defer { kilit.unlock() }
        yukle()
        if no < 1 || no > 114 { return [] }
        let bas = sureIlk[no]
        let son = sureIlk[no + 1]
        if bas < 0 || son > ayetler.count || bas >= son { return [] }
        return Array(ayetler[bas..<son])
    }

    /// Bir ayetin meali; birlikte çevrilen ayetlerde metnin bulunduğu ilk ayetin meali. Yoksa "".
    func ayetMeali(_ sureNo: Int, _ ayetNo: Int) -> String {
        let l = sure(sureNo)
        guard var x = l.first(where: { $0.no == ayetNo }) else { return "" }
        if x.metin.hasPrefix(MealDeposu.TOPLU) {
            x = l.last(where: { $0.no < ayetNo && !$0.metin.hasPrefix(MealDeposu.TOPLU) }) ?? x
        }
        return x.metin
    }

    /// Kelime(ler)e göre arama: bütün kelimeler ayette geçmeli. Türkçe harf duyarsız.
    func ara(_ sorguMetni: String, sinir: Int = 500) -> [Ayet] {
        let kelimeler = aramaKelimeleri(sorguMetni)
        if kelimeler.isEmpty { return [] }
        kilit.lock()
        yukle()
        if sade == nil {
            sade = ayetler.map { $0.metin.hasPrefix(MealDeposu.TOPLU) ? "" : sadelestir($0.metin) }
        }
        let liste = ayetler
        let sadeler = sade ?? []
        kilit.unlock()
        var sonuc: [Ayet] = []
        for i in 0..<min(liste.count, sadeler.count) {
            let s = sadeler[i]
            if s.isEmpty { continue }
            var hepsi = true
            for k in kelimeler where !s.contains(k) {
                hepsi = false
                break
            }
            if hepsi {
                sonuc.append(liste[i])
                if sonuc.count >= sinir { break }
            }
        }
        return sonuc
    }
}

/// Metinde aranan kelimeleri vurgular (zemin rengi ve kalın yazı).
func vurgula(_ metin: String, _ kelimeler: [String], boyut: CGFloat) -> AttributedString {
    if kelimeler.isEmpty { return AttributedString(metin) }
    let harfler = Array(metin)
    let sade = Array(sadelestir(metin))
    if sade.count != harfler.count { return AttributedString(metin) }
    var isaret = [Bool](repeating: false, count: harfler.count)
    for k in kelimeler {
        let aranan = Array(k)
        if aranan.isEmpty || aranan.count > sade.count { continue }
        var i = 0
        while i + aranan.count <= sade.count {
            var esit = true
            for j in 0..<aranan.count where sade[i + j] != aranan[j] {
                esit = false
                break
            }
            if esit {
                for j in 0..<aranan.count { isaret[i + j] = true }
                i += aranan.count
            } else {
                i += 1
            }
        }
    }
    let zemin: Color = Vurgu
    let kalin: Font = yazi(boyut, .bold)
    var sonuc = AttributedString()
    var bas = 0
    while bas < harfler.count {
        var son = bas
        while son < harfler.count && isaret[son] == isaret[bas] { son += 1 }
        var parca = AttributedString(String(harfler[bas..<son]))
        if isaret[bas] {
            parca.backgroundColor = zemin
            parca.font = kalin
        }
        sonuc.append(parca)
        bas = son
    }
    return sonuc
}

// ───────────────────────── Kur'an sekmesi ─────────────────────────

struct KuranEkrani: View {
    @EnvironmentObject var ayar: Ayar
    @EnvironmentObject var gezinti: Gezinti
    @State private var hazir: Bool? = nil
    @State private var indiriliyor = false
    @State private var hata = false
    @State private var indirIstegi = Ayar.s.sayi("testMeal", 0)
    @State private var indirilecek = Ayar.s.sayi("testMeal", 0) > 0
    @State private var sorgu = ""
    @State private var sonuc: [Ayet]? = nil
    @State private var acikSure = Ayar.s.sayi("testSure", 0)
    @State private var acikAyet = 1
    @State private var vurguluAyet = 0
    @State private var sayilar: [Int: Int] = [:]
    @State private var arapca = Ayar.s.mantik("kuranArapca")

    init() {}

    private var depo: MealDeposu { MealDeposu.al(ayar.meal) }
    private var bilgi: MealBilgi { mealBilgi(ayar.meal) }
    private var kelimeler: [String] { aramaKelimeleri(sorgu) }

    var body: some View {
        icerik
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .task(id: "\(ayar.meal)#\(indirIstegi)") { await yukle() }
            .task(id: "\(sorgu)#\(ayar.meal)#\(hazir == true)") { await ara() }
            .onChange(of: gezinti.mushafSayfa) { s in
                if s > 0 { mushafaGec() }
            }
            .onAppear {
                if gezinti.mushafSayfa > 0 { mushafaGec() }
            }
    }

    /// Hatim ekranından gelen istek: Arapça mushaf açılır, açık sure kapanır.
    private func mushafaGec() {
        acikSure = 0
        if !arapca {
            arapca = true
            ayar.ud.set(true, forKey: "kuranArapca")
        }
    }

    @MainActor
    private func yukle() async {
        let d = depo
        if indirilecek {
            indirilecek = false
            indiriliyor = true
            hata = false
            do {
                try await d.indir()
            } catch {
                hata = true
            }
            indiriliyor = false
        }
        let h = await Task.detached { d.hazir() }.value
        var s: [Int: Int] = [:]
        if h { s = await Task.detached { d.ayetSayilari() }.value }
        if Task.isCancelled { return }
        sayilar = s
        hazir = h
    }

    @MainActor
    private func ara() async {
        let q = sorgu
        if hazir != true || aramaKelimeleri(q).isEmpty {
            sonuc = nil
            return
        }
        try? await Task.sleep(nanoseconds: 250_000_000)
        if Task.isCancelled { return }
        let d = depo
        let s = await Task.detached { d.ara(q) }.value
        if Task.isCancelled { return }
        sonuc = s
    }

    @ViewBuilder
    private var icerik: some View {
        if arapca && acikSure == 0 {
            MushafEkrani(onMeal: {
                arapca = false
                ayar.mantikYaz("kuranArapca", false)
            })
        } else if acikSure > 0 && hazir == true {
            SureOkuyucu(
                depo: depo, sure: acikSure, ilkAyet: acikAyet, vurguluAyet: vurguluAyet, kelimeler: kelimeler,
                onSure: { s in
                    acikSure = s
                    acikAyet = 1
                    vurguluAyet = 0
                },
                onArapca: { sayfa in
                    ayar.sayiYaz("mushafSayfa", sayfa)
                    ayar.mantikYaz("kuranArapca", true)
                    arapca = true
                    acikSure = 0
                },
                onGeri: { acikSure = 0 }
            )
            .id("\(acikSure)#\(ayar.meal)")
        } else {
            anaListe
        }
    }

    private var anaListe: some View {
        VStack(alignment: .leading, spacing: 0) {
            EkranBasligi(baslik: c("Kur'an-ı Kerim", "The Holy Qur'an"), alt: bilgi.ad)
            KuranModSecici(arapca: false) { _ in
                arapca = true
                ayar.mantikYaz("kuranArapca", true)
            }
            Spacer().frame(height: 12)
            mealBolumu
        }
        .padding(.horizontal, 16).padding(.top, 16)
    }

    @ViewBuilder
    private var mealBolumu: some View {
        if hazir == nil {
            ProgressView().tint(Yesil).frame(maxWidth: .infinity).padding(40)
            Spacer(minLength: 0)
        } else if hazir == false {
            indirKarti
            Spacer(minLength: 0)
        } else {
            AramaKutusu(metin: $sorgu, ipucu: c("Mealde kelime ara (örn. sabır)", "Search the translation (e.g. patience)"))
            Spacer().frame(height: 10)
            if kelimeler.isEmpty {
                sureListesi
            } else {
                sonucBolumu
            }
        }
    }

    private var indirKarti: some View {
        Kart {
            VStack(spacing: 0) {
                Text(c("Meal henüz indirilmedi", "Translation not downloaded yet"))
                    .font(yazi(18, .bold)).foregroundColor(Metin)
                Text(c("\(bilgi.ad) meali bir kez indirilir ve sonrasında internetsiz okunup aranabilir.",
                       "The \(bilgi.ad) translation is downloaded once; after that you can read and search it offline."))
                    .font(yazi(14)).foregroundColor(Soluk).multilineTextAlignment(.center)
                    .padding(.top, 8).padding(.bottom, 16)
                indirDurumu
            }
            .frame(maxWidth: .infinity)
            .padding(22)
        }
    }

    @ViewBuilder
    private var indirDurumu: some View {
        if indiriliyor {
            ProgressView().tint(Yesil)
            Text(c("İndiriliyor…", "Downloading…")).font(yazi(13)).foregroundColor(Soluk).padding(.top, 8)
        } else {
            if hata {
                Text(c("İndirilemedi. İnternet bağlantınızı kontrol edin.", "Download failed. Check your internet connection."))
                    .font(yazi(13)).foregroundColor(Color(hex: 0xC0392B)).multilineTextAlignment(.center)
                    .padding(.bottom, 8)
            }
            AnaDugme(ad: c("Meali indir", "Download translation")) {
                indirilecek = true
                indirIstegi += 1
            }
        }
    }

    // Arama sonuçları

    @ViewBuilder
    private var sonucBolumu: some View {
        if let s = sonuc {
            Text(sonucOzeti(s.count)).font(yazi(13)).foregroundColor(Soluk)
                .padding(.leading, 4).padding(.bottom, 8)
            ScrollView {
                LazyVStack(spacing: 8) {
                    ForEach(s) { a in sonucKarti(a) }
                    Spacer().frame(height: 8)
                }
            }
            .scrollDismissesKeyboard(.immediately)
        } else {
            ProgressView().tint(Yesil).frame(maxWidth: .infinity).padding(24)
            Spacer(minLength: 0)
        }
    }

    private func sonucOzeti(_ n: Int) -> String {
        if n == 0 { return c("Sonuç bulunamadı", "No results") }
        if n >= 500 { return c("500'den fazla ayette geçiyor; ilk 500 gösteriliyor", "Found in more than 500 verses; showing the first 500") }
        return c("\(n) ayette geçiyor", "Found in \(n) verses")
    }

    private func sonucKarti(_ a: Ayet) -> some View {
        Button {
            acikAyet = a.no
            vurguluAyet = a.no
            acikSure = a.sure
        } label: {
            Kart {
                VStack(alignment: .leading, spacing: 4) {
                    Text(sureBaslik(SURE_ADLARI[a.sure - 1]) + " · \(a.sure):\(a.no)")
                        .font(yazi(13, .bold)).foregroundColor(Yesil)
                    Text(vurgula(a.metin, kelimeler, boyut: 15))
                        .font(yazi(15)).foregroundColor(Metin).lineSpacing(4)
                        .multilineTextAlignment(.leading)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(14)
            }
        }
        .buttonStyle(.plain)
    }

    // Sure listesi

    private var sureListesi: some View {
        let sonSure = ayar.sayi("sonSure", 0)
        let sonAyet = ayar.sayi("sonAyet", 1)
        return ScrollView {
            LazyVStack(spacing: 0) {
                if sonSure >= 1 && sonSure <= 114 {
                    devamKarti(sonSure, sonAyet)
                }
                ForEach(0..<114, id: \.self) { i in
                    sureSatiri(i)
                }
            }
        }
        .scrollDismissesKeyboard(.immediately)
    }

    private func devamKarti(_ sonSure: Int, _ sonAyet: Int) -> some View {
        Button {
            acikAyet = sonAyet
            vurguluAyet = 0
            acikSure = sonSure
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "book").font(.system(size: 20, weight: .medium)).foregroundColor(Yesil)
                VStack(alignment: .leading, spacing: 1) {
                    Text(c("Kaldığınız yerden devam edin", "Continue where you left off"))
                        .font(yazi(12)).foregroundColor(Soluk)
                    Text(sureBaslik(SURE_ADLARI[sonSure - 1]) + c(" · \(sonAyet). ayet", " · verse \(sonAyet)"))
                        .font(yazi(16, .bold)).foregroundColor(Metin).lineLimit(1).minimumScaleFactor(0.7)
                }
                Spacer(minLength: 0)
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(YesilAcik)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(.plain)
        .padding(.bottom, 10)
    }

    private func sureSatiri(_ i: Int) -> some View {
        let adet = sayilar[i + 1]
        return VStack(spacing: 0) {
            Button {
                acikAyet = 1
                vurguluAyet = 0
                acikSure = i + 1
            } label: {
                HStack(spacing: 14) {
                    Text("\(i + 1)").font(yazi(13, .bold)).foregroundColor(Yesil)
                        .frame(width: 38, height: 38).background(IkonZemin).clipShape(Circle())
                    Text(sureBaslik(SURE_ADLARI[i])).font(yazi(17)).foregroundColor(Metin)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    if let adet {
                        Text(c("\(adet) ayet", "\(adet) verses")).font(yazi(13)).foregroundColor(Soluk)
                    }
                }
                .padding(.horizontal, 4).padding(.vertical, 11)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            Ayirici()
        }
    }
}

// ───────────────────────── Sure okuyucu ─────────────────────────

/// Ekranda görünen ayetleri izler; en üstteki, "kaldığınız yer" olarak saklanır.
private final class GorunenIzleyici {
    var etkin = false
    var sure = 0
    var gorunen = Set<Int>()

    func gorundu(_ no: Int) {
        gorunen.insert(no)
        kaydet()
    }

    func kayboldu(_ no: Int) {
        gorunen.remove(no)
        kaydet()
    }

    func kaydet() {
        guard etkin, sure > 0, let ilk = gorunen.min() else { return }
        let ud = Ayar.s.ud
        ud.set(sure, forKey: "sonSure")
        ud.set(ilk, forKey: "sonAyet")
    }
}

private struct SureOkuyucu: View {
    let depo: MealDeposu
    let sure: Int
    let ilkAyet: Int
    let vurguluAyet: Int
    let kelimeler: [String]
    let onSure: (Int) -> Void
    let onArapca: (Int) -> Void
    let onGeri: () -> Void

    @EnvironmentObject var ayar: Ayar
    @State private var ayetler: [Ayet] = []
    @State private var boyut = Ayar.s.sayi("yazi", 17)
    @State private var tutamBas: CGFloat? = nil
    @State private var arapcaAyet = 0
    @State private var izleyici = GorunenIzleyici()

    var body: some View {
        VStack(spacing: 0) {
            ustCubuk
            Ayirici()
            liste
        }
        .overlay {
            if arapcaAyet > 0 {
                ArapcaAyetPenceresi(sure: sure, ayet: arapcaAyet, onKapat: { arapcaAyet = 0 }, onMushaf: { sayfa in
                    arapcaAyet = 0
                    onArapca(sayfa)
                })
            }
        }
        .task {
            let d = depo
            let s = sure
            let l = await Task.detached { d.sure(s) }.value
            ayetler = l
        }
    }

    private var altBaslik: String {
        c("\(sure). sûre · \(ayetler.count) ayet", "Surah \(sure) · \(ayetler.count) verses") + " · " + mealBilgi(ayar.meal).kisa
    }

    private var ustCubuk: some View {
        HStack(spacing: 0) {
            Button(action: onGeri) {
                Image(systemName: "chevron.left").font(.system(size: 20, weight: .semibold)).foregroundColor(Metin)
                    .frame(width: 44, height: 44)
            }
            .accessibilityLabel(c("Geri", "Back"))
            VStack(alignment: .leading, spacing: 1) {
                Text(sureBaslik(SURE_ADLARI[sure - 1])).font(yazi(20, .bold)).foregroundColor(Metin)
                    .lineLimit(1).minimumScaleFactor(0.7)
                Text(altBaslik).font(yazi(12)).foregroundColor(Soluk).lineLimit(1).minimumScaleFactor(0.7)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Button { boyutAyarla(boyut - 1) } label: {
                Text("A−").font(yazi(15)).foregroundColor(Yesil).frame(width: 44, height: 44)
            }
            Button { boyutAyarla(boyut + 1) } label: {
                Text("A+").font(yazi(19)).foregroundColor(Yesil).frame(width: 44, height: 44)
            }
        }
        .padding(.horizontal, 4).padding(.vertical, 6)
    }

    private func boyutAyarla(_ yeni: Int) {
        boyut = min(max(yeni, 13), 40)
        ayar.sayiYaz("yazi", boyut)
    }

    /// İki parmakla yazıyı büyütme/küçültme.
    private var tutam: some Gesture {
        MagnificationGesture()
            .onChanged { z in
                let bas = tutamBas ?? CGFloat(boyut)
                if tutamBas == nil { tutamBas = bas }
                let hedef = min(max(bas * z, 13), 40)
                let yeni = Int(hedef.rounded())
                if yeni != boyut { boyut = yeni }
            }
            .onEnded { _ in
                tutamBas = nil
                ayar.sayiYaz("yazi", boyut)
            }
    }

    private var liste: some View {
        ScrollViewReader { vekil in
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(ayetler, id: \.no) { a in
                        satir(a)
                    }
                    if !ayetler.isEmpty { altGezinti }
                }
            }
            .simultaneousGesture(tutam)
            .onChange(of: ayetler.count) { n in
                if n > 0 { ilkKonum(vekil) }
            }
        }
    }

    /// Sure açılınca kalınan ayete gider; ardından görünen ayet izlenmeye başlar.
    private func ilkKonum(_ vekil: ScrollViewProxy) {
        let hedef = min(max(ilkAyet, 1), ayetler.count)
        let iz = izleyici
        iz.sure = sure
        ayar.ud.set(sure, forKey: "sonSure")
        ayar.ud.set(hedef, forKey: "sonAyet")
        DispatchQueue.main.async {
            if hedef > 1 { vekil.scrollTo(hedef, anchor: .top) }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                iz.etkin = true
                iz.kaydet()
            }
        }
    }

    private func satir(_ a: Ayet) -> some View {
        let vurgulu = a.no == vurguluAyet
        return VStack(spacing: 0) {
            HStack(alignment: .top, spacing: 12) {
                Text("\(a.no)").font(yazi(11, .bold)).foregroundColor(Yesil)
                    .frame(width: 30, height: 30).background(IkonZemin).clipShape(Circle())
                ayetMetni(a, vurgulu)
            }
            .padding(.horizontal, 16).padding(.vertical, 12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(vurgulu ? YesilAcik.opacity(0.55) : Color.clear)
            .contentShape(Rectangle())
            .onTapGesture {}
            .onLongPressGesture { arapcaAyet = a.no }
            Ayirici().padding(.horizontal, 16)
        }
        .onAppear { izleyici.gorundu(a.no) }
        .onDisappear { izleyici.kayboldu(a.no) }
    }

    private func ayetMetni(_ a: Ayet, _ vurgulu: Bool) -> some View {
        let b = CGFloat(boyut)
        let t: Text = vurgulu ? Text(vurgula(a.metin, kelimeler, boyut: b)) : Text(a.metin)
        return t.font(yazi(b)).foregroundColor(Metin).lineSpacing(b * 0.3)
            .multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var altGezinti: some View {
        HStack {
            if sure > 1 {
                Button { onSure(sure - 1) } label: {
                    Text("‹ \(SURE_ADLARI[sure - 2])").font(yazi(15, .medium)).foregroundColor(Yesil)
                        .padding(.horizontal, 12).padding(.vertical, 10)
                }
            }
            Spacer(minLength: 0)
            if sure < 114 {
                Button { onSure(sure + 1) } label: {
                    Text("\(SURE_ADLARI[sure]) ›").font(yazi(15, .medium)).foregroundColor(Yesil)
                        .padding(.horizontal, 12).padding(.vertical, 10)
                }
            }
        }
        .padding(12)
    }
}
