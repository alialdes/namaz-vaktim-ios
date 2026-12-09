import Foundation
import UserNotifications
#if canImport(WidgetKit)
import WidgetKit
#endif

let HATIRLATMA_SECENEKLERI = [0, 5, 10, 15, 30, 45]

/// Vakit hatırlatıcıları. iOS'ta bildirimler önceden planlanır (en çok 64 adet);
/// uygulama her açıldığında ve ayar değiştiğinde yeniden kurulur.
enum Zamanlayici {
    static func izinIste() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { _, _ in }
    }

    /// Hatırlatıcıları yeniden planlar ve widget verisini günceller.
    static func kur() {
        let ayar = Ayar.s
        let merkez = UNUserNotificationCenter.current()
        merkez.removeAllPendingNotificationRequests()
        guard let konum = ayar.konum else { return }
        let gunler = VakitDeposu.kayitli(konum.ilceId)
        widgetVerisiYaz(konum, gunler)

        let simdi = Date()
        let once = ayar.sayi("once", 0)
        let ezan = ayar.mantik("ezan")
        struct Plan { let an: An; let zaman: Date; let once: Int }
        var planlar: [Plan] = []
        for a in gelecekAnlar(gunler, simdi, gunSayisi: 30) where ayar.hatirlat(a.vakit) {
            planlar.append(Plan(an: a, zaman: a.zaman.addingTimeInterval(Double(-once * 60)), once: once))
            // Önceden hatırlatma açıkken ezan sesi isteniyorsa vaktin kendisinde de bildirim verilir.
            if once > 0 && ezan && a.vakit != 1 { planlar.append(Plan(an: a, zaman: a.zaman, once: 0)) }
        }
        let sirali = planlar.filter { $0.zaman > simdi }.sorted { $0.zaman < $1.zaman }.prefix(60)
        for (i, p) in sirali.enumerated() {
            let ad = VAKIT_ADLARI[p.an.vakit]
            let icerik = UNMutableNotificationContent()
            icerik.title = p.once <= 0 ? c("\(ad) vakti girdi", "It is time for \(ad)") : c("\(ad) vaktine \(p.once) dakika kaldı", "\(p.once) minutes until \(ad)")
            icerik.body = "\(ad) · \(saatYazi(p.an.zaman)) · \(konum.baslik)"
            // Güneş doğuşunda ve "önce" hatırlatmalarında ezan çalmaz.
            let ezanli = p.once <= 0 && p.an.vakit != 1 && ezan
            icerik.sound = ezanli ? UNNotificationSound(named: UNNotificationSoundName("ezan.wav")) : .default
            if #available(iOS 15.0, *) { icerik.interruptionLevel = .timeSensitive }
            let b = TAKVIM.dateComponents([.year, .month, .day, .hour, .minute, .second], from: p.zaman)
            let tetik = UNCalendarNotificationTrigger(dateMatching: b, repeats: false)
            merkez.add(UNNotificationRequest(identifier: "vakit\(i)", content: icerik, trigger: tetik))
        }
    }

    /// Widget'ın okuyacağı vakitleri ortak alana yazar.
    static func widgetVerisiYaz(_ konum: Konum, _ gunler: [Gun]) {
        guard let ud = UserDefaults(suiteName: ORTAK_GRUP) else { return }
        let bas = gunBasi()
        let satirlar = gunler.filter { $0.tarih >= gunEkle(bas, -1) }.prefix(40).map { g -> String in
            "\(Int(g.tarih.timeIntervalSince1970))|" + g.vakitler.map { String($0) }.joined(separator: ",")
        }
        ud.set(satirlar.joined(separator: "\n"), forKey: "gunler")
        ud.set(konum.baslik, forKey: "konum")
        ud.set(VAKIT_ADLARI, forKey: "adlar")
        ud.set(VAKIT_ADLARI.map { c("\($0) Vakti", $0) }, forKey: "basliklar")
        ud.set(c("Kalan Süre", "Time left"), forKey: "kalan")
        ud.set(c("Vakitler için uygulamayı açın", "Open the app for prayer times"), forKey: "bosYazi")
        ud.set(Ayar.s.sayi("widgetRenk", 0), forKey: "widgetRenk")
        ud.set(Int(0xFF000000 | Tema.anaHex[min(max(Ayar.s.tema, 0), Tema.anaHex.count - 1)]), forKey: "temaRenk")
        #if canImport(WidgetKit)
        WidgetCenter.shared.reloadAllTimelines()
        #endif
    }
}
