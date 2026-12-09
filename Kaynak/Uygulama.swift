import SwiftUI

@main
struct NamazVaktimApp: App {
    @StateObject private var ayar = Ayar.s
    @Environment(\.scenePhase) private var evre

    var body: some Scene {
        WindowGroup {
            Kok()
                .environmentObject(ayar)
                .preferredColorScheme(Tema.p.koyu ? .dark : .light)
                .tint(Yesil)
                .environment(\.layoutDirection, .leftToRight)
                .onChange(of: evre) { e in
                    if e == .active { Zamanlayici.kur() }
                }
        }
    }
}

/// Sekmeler arası geçiş istekleri (ör. Hatim → Mushaf).
final class Gezinti: ObservableObject {
    static let s = Gezinti()
    @Published var sekme: Int = 0
    /// Mushafta açılması istenen sayfa (0 = yok).
    @Published var mushafSayfa: Int = 0
    /// Tam ekran okuma: alt sekme çubuğu gizlenir.
    @Published var tamEkran: Bool = false
}

struct Kok: View {
    @EnvironmentObject var ayar: Ayar
    @StateObject private var gezinti = Gezinti.s
    @State private var kurulum = !Ayar.s.mantik("secildi")
    @State private var secim = false

    var body: some View {
        ZStack {
            Zemin.ignoresSafeArea()
            if ayar.yazi("testEkran") == "widget" {
                WidgetOnizleme()
            } else if kurulum {
                BolgeKurulumu { kurulum = false }
            } else if secim || ayar.konum == nil {
                KonumSecici(kapatilabilir: ayar.konum != nil, onSec: { k in
                    ayar.konumKaydet(k)
                    secim = false
                    Zamanlayici.kur()
                }, onKapat: { secim = false })
            } else if let k = ayar.konum {
                anaEkran(k)
            }
        }
        .environmentObject(gezinti)
        .onAppear {
            // Deneme için: açılış sekmesi dışarıdan verilebilir.
            let s = ayar.sayi("testSekme", -1)
            if s >= 0 { gezinti.sekme = s }
        }
    }

    private func anaEkran(_ k: Konum) -> some View {
        let sekmeler: [(String, String)] = [
            (c("Vakitler", "Times"), "clock"), (c("Kıble", "Qibla"), "safari"),
            (c("Kur'an", "Qur'an"), "book"), (c("Keşfet", "Explore"), "square.grid.2x2"), (c("Ayarlar", "Settings"), "gearshape")
        ]
        return VStack(spacing: 0) {
            ZStack {
                Desen(tur: Tema.p.desen, renk: Yesil.opacity(0.08))
                sekmeIcerik(0) { VakitlerEkrani(konum: k) { secim = true } }
                sekmeIcerik(1) { KibleEkrani(konum: k) }
                sekmeIcerik(2) { KuranEkrani() }
                sekmeIcerik(3) { KesfetEkrani(konum: k) }
                sekmeIcerik(4) { AyarlarEkrani(konum: k) { secim = true } }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            if !(gezinti.sekme == 2 && gezinti.tamEkran) {
                VStack(spacing: 0) {
                    OynaticiCubugu()
                    Ayirici()
                    HStack(spacing: 0) {
                        ForEach(0..<sekmeler.count, id: \.self) { i in
                            let secili = gezinti.sekme == i
                            Button { gezinti.sekme = i } label: {
                                VStack(spacing: 3) {
                                    Image(systemName: sekmeler[i].1 + (secili && i != 1 ? ".fill" : ""))
                                        .font(.system(size: 20, weight: secili ? .semibold : .regular))
                                        .frame(width: 56, height: 28)
                                        .background(secili ? YesilAcik : Color.clear)
                                        .clipShape(Capsule())
                                    Text(sekmeler[i].0).font(yazi(11, secili ? .semibold : .regular)).lineLimit(1).minimumScaleFactor(0.7)
                                }
                                .foregroundColor(secili ? Yesil : Soluk)
                                .frame(maxWidth: .infinity)
                                .padding(.top, 8).padding(.bottom, 4)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .background(KartRengi.ignoresSafeArea(edges: .bottom))
                }
            }
        }
        .ignoresSafeArea(.keyboard, edges: .bottom)
    }

    /// Sekmeler bellekte tutulur; yalnızca seçili olan görünür.
    private func sekmeIcerik<V: View>(_ i: Int, @ViewBuilder _ icerik: () -> V) -> some View {
        icerik()
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .opacity(gezinti.sekme == i ? 1 : 0)
            .allowsHitTesting(gezinti.sekme == i)
            .accessibilityHidden(gezinti.sekme != i)
    }
}

/// Deneme için: widget görünümlerini uygulama içinde gösterir.
struct WidgetOnizleme: View {
    var body: some View {
        let d = ornek()
        VStack(spacing: 20) {
            WidgetOrta(d: d).padding(12).frame(width: 338, height: 158).background(widgetRengi(d.renk))
                .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            HStack(spacing: 20) {
                WidgetKucuk(d: d).padding(12).frame(width: 158, height: 158).background(widgetRengi(d.renk))
                    .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                WidgetKucuk(d: WidgetVeri.bosDurum()).padding(12).frame(width: 158, height: 158).background(widgetRengi(d.renk))
                    .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            }
            WidgetKilit(d: d).padding(8).frame(width: 170, height: 72).foregroundColor(.white).background(Color.black)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
    }

    private func ornek() -> WidgetDurum {
        Zamanlayici.kur()
        if let ilk = WidgetVeri.anlar(Date(), WidgetVeri.gunler()).first { return WidgetVeri.durum(ilk.0, ilk.1) }
        var d = WidgetDurum()
        d.baslik = "Akşam Vakti"; d.kisaAd = "Akşam"; d.saat = "17:42"; d.kalanBaslik = "Kalan Süre (örnek)"
        d.hedef = Date().addingTimeInterval(3725); d.bos = false
        return d
    }
}
