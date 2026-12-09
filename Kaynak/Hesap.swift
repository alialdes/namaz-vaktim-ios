import Foundation

/// Resmî vakitleri henüz yayımlanmamış günler (ör. aylar sonraki Ramazan) için imsak ve iftar hesabı.
/// Güneşin konumundan hesaplar; yerin enlem/boylamını ve dakika farklarını eldeki resmî günlere uydurur.
/// Diyanet'in 2026 tablolarıyla sınandı: günlerin çoğunda aynı dakika, kalanında ±1 dakika.
struct VakitHesabi {
    private let enlem: Double
    private let boylam: Double
    private let imsakFark: Double
    private let aksamFark: Double

    private init(enlem: Double, boylam: Double, imsakFark: Double, aksamFark: Double) {
        self.enlem = enlem
        self.boylam = boylam
        self.imsakFark = imsakFark
        self.aksamFark = aksamFark
    }

    /// (imsak, iftar) gün içindeki dakika olarak; o enlemde o gün hesaplanamıyorsa nil.
    func imsakIftar(_ t: Date) -> (Int, Int)? {
        let z = VakitHesabi.zaman(t)
        let v = VakitHesabi.ham(z.0, z.1, enlem, boylam)
        if v[0].isNaN || v[3].isNaN { return nil }
        return (VakitHesabi.dakika(v[0] + imsakFark + 0.8), VakitHesabi.dakika(v[3] + aksamFark))
    }

    private static func dakika(_ dk: Double) -> Int {
        let d = Int(dk.rounded(.down)) % 1440
        return d < 0 ? d + 1440 : d
    }

    // Diyanet temkinleri: güneş −7, öğle +5, akşam +7 dakika.
    private static let TEMKIN: [Double] = [0.0, -7.0, 5.0, 7.0]

    /// Günün (1970'ten beri gün sayısı, saat dilimi farkı dakika) değerleri.
    private static func zaman(_ t: Date) -> (Double, Double) {
        let ogle = gunBasi(t).addingTimeInterval(12 * 3600)
        let sn = Double(TimeZone.current.secondsFromGMT(for: ogle))
        let gun = ((ogle.timeIntervalSince1970 + sn) / 86400).rounded(.down)
        return (gun, sn / 60.0)
    }

    static func olustur(_ gunler: [Gun]) -> VakitHesabi? {
        if gunler.count < 10 { return nil }
        let g = Array(gunler.suffix(40))
        let zamanlar: [(Double, Double)] = g.map { zaman($0.tarih) }
        let esler: [(Int, Int)] = [(1, 1), (2, 2), (3, 4)]

        func mal(_ e: Double, _ b: Double) -> Double {
            var m = 0.0
            for n in 0..<g.count {
                let v = ham(zamanlar[n].0, zamanlar[n].1, e, b)
                for es in esler {
                    let f = Double(g[n].vakitler[es.1]) - (v[es.0] + TEMKIN[es.0])
                    m += f.isNaN ? 1e6 : f * f
                }
            }
            return m
        }

        var e = 39.0
        var b = 35.0
        var adim = 8.0
        var tur = 0
        var enIyi = mal(e, b)
        while adim > 0.002 && tur < 600 {
            tur += 1
            var ilerledi = false
            let yonler: [(Double, Double)] = [(adim, 0.0), (-adim, 0.0), (0.0, adim), (0.0, -adim)]
            for y in yonler {
                let ye = min(65.0, max(-65.0, e + y.0))
                let m = mal(ye, b + y.1)
                if m < enIyi {
                    enIyi = m
                    e = ye
                    b += y.1
                    ilerledi = true
                    break
                }
            }
            if !ilerledi { adim /= 2 }
        }

        func ortanca(_ k: Int, _ vakit: Int) -> Double? {
            var f: [Double] = []
            for n in 0..<g.count {
                let h = ham(zamanlar[n].0, zamanlar[n].1, e, b)[k]
                let fark = Double(g[n].vakitler[vakit]) - h
                if !fark.isNaN { f.append(fark) }
            }
            f.sort()
            return f.isEmpty ? nil : f[f.count / 2]
        }

        guard let imsak = ortanca(0, 0), let aksam = ortanca(3, 4) else { return nil }
        return VakitHesabi(enlem: e, boylam: b, imsakFark: imsak, aksamFark: aksam)
    }

    private static func radyan(_ d: Double) -> Double { d * Double.pi / 180 }
    private static func derece(_ r: Double) -> Double { r * 180 / Double.pi }

    /// Gün içindeki dakika olarak [imsak (−18°), güneş, öğle, akşam]; temkinsiz.
    private static func ham(_ gun: Double, _ tz: Double, _ enlem: Double, _ boylam: Double) -> [Double] {
        let jd0 = gun + 2440587.5
        let f = radyan(enlem)

        func ogle(_ dk: Double) -> Double {
            720 + tz - boylam * 4 - gunes(jd0 + (dk - tz) / 1440).1
        }

        func vakit(_ aci: Double, _ yon: Double, _ tahmin: Double) -> Double {
            var x = tahmin
            for _ in 0..<3 {
                let s = gunes(jd0 + (x - tz) / 1440)
                let ust = sin(radyan(aci)) - sin(f) * sin(s.0)
                let c = ust / (cos(f) * cos(s.0))
                if c.isNaN || c < -1 || c > 1 { return Double.nan }
                x = 720 + tz - boylam * 4 - s.1 + yon * derece(acos(c)) * 4
            }
            return x
        }

        let o = ogle(ogle(780.0))
        return [vakit(-18.0, -1, 360.0), vakit(-0.833, -1, 450.0), o, vakit(-0.833, 1, 1050.0)]
    }

    /// (sapma (radyan), zaman denklemi (dakika)) — NOAA formülleri.
    private static func gunes(_ jd: Double) -> (Double, Double) {
        let T: Double = (jd - 2451545.0) / 36525
        let l0Ham: Double = 280.46646 + T * (36000.76983 + 0.0003032 * T)
        let l0: Double = l0Ham - 360.0 * (l0Ham / 360.0).rounded(.down)
        let m: Double = radyan(357.52911 + T * (35999.05029 - 0.0001537 * T))
        let e: Double = 0.016708634 - T * (0.000042037 + 0.0000001267 * T)
        let c1: Double = (1.914602 - T * (0.004817 + 0.000014 * T)) * sin(m)
        let c2: Double = (0.019993 - 0.000101 * T) * sin(2 * m)
        let c3: Double = 0.000289 * sin(3 * m)
        let c: Double = c1 + c2 + c3
        let om: Double = radyan(125.04 - 1934.136 * T)
        let lam: Double = radyan(l0 + c - 0.00569 - 0.00478 * sin(om))
        let saniye: Double = 21.448 - T * (46.815 + T * (0.00059 - T * 0.001813))
        let eps0: Double = 23 + (26 + saniye / 60) / 60
        let eps: Double = radyan(eps0 + 0.00256 * cos(om))
        let sapma: Double = asin(sin(eps) * sin(lam))
        let yKok: Double = tan(eps / 2)
        let y: Double = yKok * yKok
        let l: Double = radyan(l0)
        let p1: Double = y * sin(2 * l)
        let p2: Double = 2 * e * sin(m)
        let p3: Double = 4 * e * y * sin(m) * cos(2 * l)
        let p4: Double = 0.5 * y * y * sin(4 * l)
        let p5: Double = 1.25 * e * e * sin(2 * m)
        let eq: Double = p1 - p2 + p3 - p4 - p5
        return (sapma, derece(eq) * 4)
    }
}
