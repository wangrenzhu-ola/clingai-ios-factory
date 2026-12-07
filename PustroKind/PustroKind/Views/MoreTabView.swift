import SwiftUI

struct MoreTabView: View {
    var body: some View {
        PageScaffold(
            eyebrow: "TrioGyalt",
            title: "More",
            subtitle: "Formulas, the privacy policy, and what this lumber notebook is for. Board sizes stay on this iPhone.",
            showsBack: false
        ) {
            AppLink(destination: ManualView()) {
                SoftCard { SoftLinkLabel(title: "Manual", detail: "Formulas, storage, erase the board file", symbol: "text.book.closed") }
            }
            AppLink(destination: PrivacyPolicyView(url: AppLinks.privacyPolicy, pageTitle: "Privacy Policy")) {
                SoftCard { SoftLinkLabel(title: "Privacy Policy", detail: "Opens the hosted policy page", symbol: "hand.raised") }
            }
            AppLink(destination: PrivacyPolicyView(url: AppLinks.termsOfService, pageTitle: "Terms of Service")) {
                SoftCard { SoftLinkLabel(title: "Terms of Service", detail: "Opens the hosted terms page", symbol: "doc.text") }
            }
            AppLink(destination: PrivacyPolicyView(url: AppLinks.supportCenter, pageTitle: "Support Center")) {
                SoftCard { SoftLinkLabel(title: "Support Center", detail: "FAQ and email support", symbol: "questionmark.circle") }
            }
            AppLink(destination: AboutView()) {
                SoftCard { SoftLinkLabel(title: "About", detail: "What TrioGyalt does and does not do", symbol: "info.circle") }
            }
        }
    }
}
