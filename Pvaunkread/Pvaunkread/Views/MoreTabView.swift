import SwiftUI

struct MoreTabView: View {
    var body: some View {
        PageScaffold(
            eyebrow: "Pvaunkread",
            title: "More",
            subtitle: "Formulas, privacy policy, and studio tools. Pot records stay on this iPhone by default, with optional cloud snapshots in Studio Workshop.",
            showsBack: false
        ) {
            AppLink(destination: StudioWorkshopView(showsBack: true)) {
                SoftCard { SoftLinkLabel(title: "Studio Workshop", detail: "Cloud kiln guides, snapshots, and workshop passes", symbol: "flame") }
            }
            AppLink(destination: ManualView()) {
                SoftCard { SoftLinkLabel(title: "Manual", detail: "Formulas, storage, erase the pot file", symbol: "text.book.closed") }
            }
            AppLink(destination: PrivacyPolicyView(url: AppLinks.privacyPolicy)) {
                SoftCard { SoftLinkLabel(title: "Privacy Policy", detail: "Opens the hosted policy page", symbol: "hand.raised") }
            }
            AppLink(destination: PrivacyPolicyView(url: AppLinks.termsOfService)) {
                SoftCard { SoftLinkLabel(title: "Terms of Service", detail: "Usage terms for kiln guides and notebook", symbol: "doc.text") }
            }
            AppLink(destination: PrivacyPolicyView(url: AppLinks.supportCenter)) {
                SoftCard { SoftLinkLabel(title: "Support", detail: "Help and studio contact information", symbol: "questionmark.circle") }
            }
            AppLink(destination: AboutView()) {
                SoftCard { SoftLinkLabel(title: "About", detail: "What Pvaunkread does and does not do", symbol: "info.circle") }
            }
        }
    }
}
