import SwiftUI

struct MoreTabView: View {
    var body: some View {
        PageScaffold(title: "More", showsBack: false) {
            Text("The formulas, cloud bindery studio, legal policies, and what this binding notebook is for. Sheet sizes stay on this iPhone.")
                .foregroundColor(AppTheme.ink.opacity(0.78))
                .fixedSize(horizontal: false, vertical: true)
            AppLink(title: "Bindery Studio", subtitle: "Stitch guides, cloud snapshot, and workshop passes", symbol: "sparkles.rectangle.stack", destination: BinderyStudioView(showsBack: true))
            AppLink(title: "Manual", subtitle: "Folds, spine, boards, and erasing the file", symbol: "text.book.closed", destination: ManualView())
            AppLink(title: "Privacy Policy", subtitle: "Opens the QuobiZen privacy policy", symbol: "hand.raised", destination: PrivacyPolicyView(url: AppLinks.privacyPolicy, pageTitle: "Privacy Policy"))
            AppLink(title: "Terms of Service", subtitle: "Opens the QuobiZen terms of use", symbol: "doc.text", destination: PrivacyPolicyView(url: AppLinks.termsOfService, pageTitle: "Terms of Service"))
            AppLink(title: "Support Center", subtitle: "Help and contact at support@quobizen.com", symbol: "questionmark.circle", destination: PrivacyPolicyView(url: AppLinks.supportCenter, pageTitle: "Support Center"))
            AppLink(title: "About", subtitle: "What QuobiZen does and does not do", symbol: "info.circle", destination: AboutView())
        }
    }
}
