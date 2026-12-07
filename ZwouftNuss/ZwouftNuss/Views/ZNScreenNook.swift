import SwiftUI

struct ZNScreenNook: View {
    @State private var activePolicy: (url: URL, title: String)?

    var body: some View {
        NavigationView {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 12) {
                    ZNNookLink("Room Planner & Guides", symbol: "ruler.fill") {
                        ZNScreenPlanner()
                    }
                    ZNNookLink("Settings", symbol: "gearshape.fill") {
                        ZNScreenSettings()
                    }
                    ZNNookLink("About ZwouftNuss", symbol: "info.circle.fill") {
                        ZNScreenAbout()
                    }
                    policyButton(title: "Privacy policy", symbol: "hand.raised.fill", url: ZNAppLinks.privacyPolicy)
                    policyButton(title: "Terms of service", symbol: "doc.text.fill", url: ZNAppLinks.termsOfService)
                    policyButton(title: "Support center", symbol: "questionmark.circle.fill", url: ZNAppLinks.supportCenter)
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 28)
            }
            .znScreenChrome()
            .navigationTitle("Nook")
            .navigationBarTitleDisplayMode(.inline)
            .fullScreenCover(isPresented: Binding(
                get: { activePolicy != nil },
                set: { if !$0 { activePolicy = nil } }
            )) {
                if let item = activePolicy {
                    ZNScreenPrivacy(url: item.url, pageTitle: item.title)
                }
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }

    private func policyButton(title: String, symbol: String, url: URL) -> some View {
        Button {
            activePolicy = (url, title)
        } label: {
            HStack(spacing: 14) {
                Image(systemName: symbol)
                    .font(.body.weight(.semibold))
                    .foregroundColor(ZNPalette.amberDeep)
                    .frame(width: 32)
                Text(title)
                    .font(.body.weight(.medium))
                    .foregroundColor(ZNPalette.ink)
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundColor(ZNPalette.inkMuted)
            }
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(ZNPalette.card)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(ZNPalette.cardStroke, lineWidth: 1)
                    )
            )
        }
        .buttonStyle(.plain)
    }
}
