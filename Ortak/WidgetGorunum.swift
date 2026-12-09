import SwiftUI

/// Uygulama ile widget'ın ortak kullandığı alan.
let ORTAK_GRUP = "group.com.huzur.namazvakitleri"

/// Widget'ın bir andaki içeriği.
struct WidgetDurum {
    /// "Akşam Vakti" gibi başlık; veri yoksa boş.
    var baslik: String = ""
    var saat: String = ""
    var kalanBaslik: String = ""
    var kisaAd: String = ""
    var hedef: Date = Date()
    var renk: UInt32 = 0xFF4A6B55
    var bos: Bool = true
}

/// Ortak alandaki vakitleri okur.
enum WidgetVeri {
    struct Gun { let tarih: Date; let vakitler: [Int] }

    static var ud: UserDefaults? { UserDefaults(suiteName: ORTAK_GRUP) }

    static func gunler() -> [Gun] {
        guard let ham = ud?.string(forKey: "gunler") else { return [] }
        return ham.split(separator: "\n").compactMap { satir in
            let p = satir.split(separator: "|")
            guard p.count == 2, let t = Double(p[0]) else { return nil }
            let v = p[1].split(separator: ",").compactMap { Int($0) }
            return v.count == 6 ? Gun(tarih: Date(timeIntervalSince1970: t), vakitler: v) : nil
        }
    }

    /// Verilen andan sonraki vakit anları: (vakit sırası, zaman).
    static func anlar(_ simdi: Date, _ gunler: [Gun]) -> [(Int, Date)] {
        let takvim = Calendar.current
        var l: [(Int, Date)] = []
        for g in gunler {
            for i in 0..<6 {
                if let z = takvim.date(bySettingHour: g.vakitler[i] / 60, minute: g.vakitler[i] % 60, second: 0, of: g.tarih), z > simdi {
                    l.append((i, z))
                }
            }
        }
        return l.sorted { $0.1 < $1.1 }
    }

    static func durum(_ vakit: Int, _ zaman: Date) -> WidgetDurum {
        let u = ud
        let basliklar = (u?.stringArray(forKey: "basliklar")) ?? []
        let adlar = (u?.stringArray(forKey: "adlar")) ?? []
        let b = Calendar.current.dateComponents([.hour, .minute], from: zaman)
        var d = WidgetDurum()
        d.baslik = vakit < basliklar.count ? basliklar[vakit] : ""
        d.kisaAd = vakit < adlar.count ? adlar[vakit] : ""
        d.saat = String(format: "%02d:%02d", b.hour ?? 0, b.minute ?? 0)
        d.kalanBaslik = u?.string(forKey: "kalan") ?? ""
        d.hedef = zaman
        d.renk = renk()
        d.bos = false
        return d
    }

    static func renk() -> UInt32 {
        let secili = UInt32(truncatingIfNeeded: ud?.integer(forKey: "widgetRenk") ?? 0)
        if secili != 0 { return secili }
        let tema = UInt32(truncatingIfNeeded: ud?.integer(forKey: "temaRenk") ?? 0)
        return tema != 0 ? tema : 0xFF4A6B55
    }

    static func bosDurum() -> WidgetDurum {
        var d = WidgetDurum()
        d.renk = renk()
        d.baslik = ud?.string(forKey: "bosYazi") ?? "Namaz Vaktim"
        return d
    }
}

func widgetRengi(_ hex: UInt32) -> Color {
    let a = hex > 0xFFFFFF ? Double((hex >> 24) & 0xFF) / 255 : 1
    return Color(.sRGB, red: Double((hex >> 16) & 0xFF) / 255, green: Double((hex >> 8) & 0xFF) / 255, blue: Double(hex & 0xFF) / 255, opacity: a)
}

/// Orta boy: solda "Akşam Vakti" ve saati, sağda "Kalan Süre" ve geri sayım.
struct WidgetOrta: View {
    let d: WidgetDurum

    var body: some View {
        if d.bos {
            Text(d.baslik).font(.system(size: 17, weight: .semibold)).foregroundColor(.white).multilineTextAlignment(.center)
        } else {
            HStack(spacing: 6) {
                VStack(spacing: 4) {
                    Text(d.baslik).font(.system(size: 17)).lineLimit(1).minimumScaleFactor(0.6)
                    Text(d.saat).font(.system(size: 34, weight: .bold)).monospacedDigit().lineLimit(1).minimumScaleFactor(0.5)
                }
                .frame(maxWidth: .infinity)
                VStack(spacing: 4) {
                    Text(d.kalanBaslik).font(.system(size: 17)).lineLimit(1).minimumScaleFactor(0.6)
                    Text(d.hedef, style: .timer).font(.system(size: 34, weight: .bold)).monospacedDigit()
                        .multilineTextAlignment(.center).lineLimit(1).minimumScaleFactor(0.5)
                }
                .frame(maxWidth: .infinity)
            }
            .foregroundColor(.white)
        }
    }
}

/// Küçük boy: üstte vakit ve saati, altta geri sayım.
struct WidgetKucuk: View {
    let d: WidgetDurum

    var body: some View {
        if d.bos {
            Text(d.baslik).font(.system(size: 15, weight: .semibold)).foregroundColor(.white).multilineTextAlignment(.center)
        } else {
            VStack(spacing: 2) {
                Text(d.baslik).font(.system(size: 14)).lineLimit(1).minimumScaleFactor(0.6)
                Text(d.saat).font(.system(size: 28, weight: .bold)).monospacedDigit().lineLimit(1).minimumScaleFactor(0.6)
                Spacer(minLength: 2)
                Text(d.kalanBaslik).font(.system(size: 12)).opacity(0.9).lineLimit(1).minimumScaleFactor(0.6)
                Text(d.hedef, style: .timer).font(.system(size: 24, weight: .bold)).monospacedDigit()
                    .multilineTextAlignment(.center).lineLimit(1).minimumScaleFactor(0.5)
            }
            .foregroundColor(.white)
        }
    }
}

/// Kilit ekranı (dikdörtgen): vakit, saat ve geri sayım.
struct WidgetKilit: View {
    let d: WidgetDurum

    var body: some View {
        if d.bos {
            Text("Namaz Vaktim").font(.system(size: 14, weight: .semibold))
        } else {
            VStack(alignment: .leading, spacing: 1) {
                Text("\(d.kisaAd) · \(d.saat)").font(.system(size: 15, weight: .semibold)).lineLimit(1).minimumScaleFactor(0.7)
                Text(d.hedef, style: .timer).font(.system(size: 24, weight: .bold)).monospacedDigit().lineLimit(1)
                    .minimumScaleFactor(0.6)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
