import SwiftUI

struct KibleEkrani: View { let konum: Konum; var body: some View { Text("Kıble").foregroundColor(Metin) } }
struct KuranEkrani: View { var body: some View { Text("Kur'an").foregroundColor(Metin) } }
struct KesfetEkrani: View { let konum: Konum; var body: some View { Text("Keşfet").foregroundColor(Metin) } }
struct AyarlarEkrani: View { let konum: Konum; let onKonum: () -> Void; var body: some View { Text("Ayarlar").foregroundColor(Metin) } }
struct OynaticiCubugu: View { var body: some View { EmptyView() } }
