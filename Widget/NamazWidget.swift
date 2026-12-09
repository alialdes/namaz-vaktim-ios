import WidgetKit
import SwiftUI

struct VakitGirdisi: TimelineEntry {
    let date: Date
    let durum: WidgetDurum
}

struct VakitSaglayici: TimelineProvider {
    private func ornek() -> WidgetDurum {
        var d = WidgetDurum()
        d.baslik = "Akşam Vakti"; d.kisaAd = "Akşam"; d.saat = "17:42"; d.kalanBaslik = "Kalan Süre"
        d.hedef = Date().addingTimeInterval(3725); d.renk = WidgetVeri.renk(); d.bos = false
        return d
    }

    private func simdiki() -> WidgetDurum {
        let simdi = Date()
        if let ilk = WidgetVeri.anlar(simdi, WidgetVeri.gunler()).first { return WidgetVeri.durum(ilk.0, ilk.1) }
        return WidgetVeri.bosDurum()
    }

    func placeholder(in context: Context) -> VakitGirdisi { VakitGirdisi(date: Date(), durum: ornek()) }

    func getSnapshot(in context: Context, completion: @escaping (VakitGirdisi) -> Void) {
        let d = simdiki()
        completion(VakitGirdisi(date: Date(), durum: d.bos && context.isPreview ? ornek() : d))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<VakitGirdisi>) -> Void) {
        let simdi = Date()
        let anlar = WidgetVeri.anlar(simdi, WidgetVeri.gunler())
        if anlar.isEmpty {
            completion(Timeline(entries: [VakitGirdisi(date: simdi, durum: WidgetVeri.bosDurum())], policy: .after(simdi.addingTimeInterval(3600))))
            return
        }
        // Her vakit girdiğinde sıradaki vakte geçilir.
        var girdiler: [VakitGirdisi] = []
        var baslangic = simdi
        for a in anlar.prefix(24) {
            girdiler.append(VakitGirdisi(date: baslangic, durum: WidgetVeri.durum(a.0, a.1)))
            baslangic = a.1
        }
        completion(Timeline(entries: girdiler, policy: .atEnd))
    }
}

struct VakitWidgetGorunumu: View {
    let girdi: VakitGirdisi
    @Environment(\.widgetFamily) private var aile

    var body: some View {
        switch aile {
        case .accessoryRectangular:
            zeminli(WidgetKilit(d: girdi.durum), kilit: true)
        case .accessoryInline:
            if girdi.durum.bos { Text("Namaz Vaktim") }
            else { Text("\(girdi.durum.kisaAd) \(girdi.durum.saat)") }
        case .systemSmall:
            zeminli(WidgetKucuk(d: girdi.durum), kilit: false)
        default:
            zeminli(WidgetOrta(d: girdi.durum), kilit: false)
        }
    }

    @ViewBuilder
    private func zeminli<V: View>(_ icerik: V, kilit: Bool) -> some View {
        let renk = widgetRengi(girdi.durum.renk)
        if #available(iOSApplicationExtension 17.0, *) {
            if kilit { icerik.containerBackground(for: .widget) { Color.clear } }
            else { icerik.containerBackground(for: .widget) { renk } }
        } else if kilit {
            icerik
        } else {
            ZStack {
                renk
                icerik.padding(12)
            }
        }
    }
}

@main
struct NamazWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "NamazVaktimWidget", provider: VakitSaglayici()) { girdi in
            VakitWidgetGorunumu(girdi: girdi)
        }
        .configurationDisplayName("Namaz Vaktim")
        .description("Sıradaki vakit ve kalan süre")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular, .accessoryInline])
    }
}
