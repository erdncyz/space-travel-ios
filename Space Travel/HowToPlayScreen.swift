//
//  HowToPlayScreen.swift
//  Space Travel
//

import SwiftUI

struct HowToPlayScreen: View {
    @Environment(\.horizontalSizeClass) private var widthClass

    private var isWide: Bool { widthClass == .regular }

    var body: some View {
        GeometryReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    Text("Nasıl Oynanır")
                        .font(.screenTitle)
                        .accessibilityAddTraits(.isHeader)

                    Porthole(outline: RoundedRectangle(cornerRadius: 34, style: .continuous), rim: 7) {
                        FlightRoute()
                    }
                    .frame(height: isWide ? 300 : 210)
                    .padding(.top, 16)

                    VStack(alignment: .leading, spacing: 6) {
                        Text("Oyunun Amacı")
                            .font(.sectionTitle)
                            .accessibilityAddTraits(.isHeader)
                        Text("Her seviyede belirlenen Işık Yılı hedefine ulaşmak için yıldızları topla, engellerden kaç ve Küçük Prens’i güvenle bir sonraki bölüme taşı.")
                            .foregroundStyle(Palette.ice.opacity(0.78))
                            .lineSpacing(2)
                    }
                    .padding(.top, 24)

                    sections
                        .padding(.top, 40)
                }
                .foregroundStyle(Palette.ice)
                .frame(maxWidth: 800)
                .padding(.horizontal, 20)
                .padding(.top, max(24, proxy.windowControlsHeight + 8))
                .padding(.bottom, 24)
                .frame(maxWidth: .infinity)
            }
            .safeAreaInset(edge: .top, spacing: 0) {
                // The rules fade out under the status bar instead of running through the clock.
                Color.clear
                    .frame(height: 0)
                    .background {
                        LinearGradient(
                            stops: [
                                .init(color: Palette.hullLit, location: 0.7),
                                .init(color: Palette.hullLit.opacity(0), location: 1)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                        .ignoresSafeArea(edges: .top)
                    }
            }
            .background { HullBackground() }
        }
    }

    private var sections: some View {
        let layout = isWide
            ? AnyLayout(HStackLayout(alignment: .top, spacing: 44))
            : AnyLayout(VStackLayout(alignment: .leading, spacing: 40))

        return layout {
            VStack(alignment: .leading, spacing: 40) {
                RuleRow(object: .comet, title: "Kontroller ve Hareket", rules: [
                    Rule("Tam Özgürlük", "Küçük Prens’i ekranda istediğin yöne (yukarı, aşağı, sağ, sol) serbestçe kaydırabilirsin."),
                    Rule("Kıvrak Manevra", "Hızla gelen engellerden kaçarken aynı zamanda rotanı yıldızlara doğru kırmalısın.")
                ])
                RuleRow(object: .star, title: "Puanlama ve Seviyeler", rules: [
                    Rule("Yıldız = Enerji", "Topladığın her 1 Yıldız, sana +1 Işık Yılı kazandırır."),
                    Rule("Hedefe Ulaş", "Seviyeyi geçmek için o bölüme özel Işık Yılı hedefini tamamla."),
                    Rule("Yeni Başlangıç", "Bir seviye bittiğinde sayacın sıfırlanır ve yeni bir macera başlar.")
                ])
            }
            VStack(alignment: .leading, spacing: 40) {
                RuleRow(object: .shield, title: "Hayatta Kalma: Koruma Kalkanı", rules: [
                    Rule("Kalkan Varsa Güvendesin", "Kalkanın aktifken Ay veya Uzaylılara çarpsan bile yanmazsın."),
                    Rule("Tek Kullanımlık", "Bir engele çarptığında kalkanın kırılır ve seni korur."),
                    Rule("Dikkat", "Kalkanın yokken bir engele çarparsan seviyeye en baştan başlarsın.")
                ])
                VStack(alignment: .leading, spacing: 18) {
                    Text("Kaçman Gereken Tehlikeler")
                        .font(.sectionTitle)
                        .accessibilityAddTraits(.isHeader)
                    RuleRow(object: .moon, rules: [
                        Rule("Aylar", "Gökyüzünde süzülen devasa kütleler.")
                    ])
                    RuleRow(object: .ufo, rules: [
                        Rule("Uzaylılar", "Beklenmedik anlarda çıkan gizemli düşmanlar.")
                    ])
                }
            }
        }
    }
}

private extension GeometryProxy {
    /// A resized iPad window keeps its close button in the corner where the title starts.
    var windowControlsHeight: CGFloat {
        if #available(iOS 26, *) {
            containerCornerInsets.topLeading.height
        } else {
            0
        }
    }
}

private struct Rule: Identifiable {
    let name: String
    let detail: String

    var id: String { name }

    init(_ name: String, _ detail: String) {
        self.name = name
        self.detail = detail
    }
}

/// A porthole with its rules beside it. At accessibility text sizes the rules move below, where they have room.
private struct RuleRow: View {
    let object: SpaceObject
    var title: String?
    let rules: [Rule]

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 14))
            : AnyLayout(HStackLayout(alignment: title == nil ? .center : .top, spacing: 16))

        layout {
            ObjectPorthole(object: object, diameter: 84)

            VStack(alignment: .leading, spacing: 14) {
                if let title {
                    Text(title)
                        .font(.sectionTitle)
                        .accessibilityAddTraits(.isHeader)
                }
                ForEach(rules) { rule in
                    VStack(alignment: .leading, spacing: 3) {
                        Text(rule.name)
                            .font(.ruleTitle)
                        Text(rule.detail)
                            .foregroundStyle(Palette.ice.opacity(0.78))
                            .lineSpacing(2)
                    }
                    .accessibilityElement(children: .combine)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

#Preview {
    HowToPlayScreen()
        .preferredColorScheme(.dark)
}
