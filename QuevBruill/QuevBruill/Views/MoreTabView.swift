import SwiftUI

struct QBMoreView: View {
    var body: some View {
        QBPageScaffold(
            eyebrow: "QuevBruill",
            title: "More",
            subtitle: "Formulas, the privacy policy, and what this practice notebook is for. Local charts stay on this iPhone unless you explicitly tap Sync Setlist (sending tune IDs and BPMs over HTTPS to quevbruill.com).",
            showsBack: false
        ) {
            QBNavLink(destination: QBManualView()) {
                QBSoftCard {
                    QBLinkLabel(title: "Manual", detail: "Formulas, storage, erase the tune file", symbol: "text.book.closed")
                }
            }
            QBNavLink(destination: QBPrivacySheet(url: QBLinks.privacyPolicy, pageTitle: "Privacy Policy")) {
                QBSoftCard {
                    QBLinkLabel(title: "Privacy Policy", detail: "Opens the hosted policy page", symbol: "hand.raised")
                }
            }
            QBNavLink(destination: QBPrivacySheet(url: QBLinks.termsOfService, pageTitle: "Terms of Service")) {
                QBSoftCard {
                    QBLinkLabel(title: "Terms of Service", detail: "Opens the hosted terms page", symbol: "doc.text")
                }
            }
            QBNavLink(destination: QBPrivacySheet(url: QBLinks.supportCenter, pageTitle: "Support Center")) {
                QBSoftCard {
                    QBLinkLabel(title: "Support Center", detail: "FAQ and email support", symbol: "questionmark.circle")
                }
            }
            QBNavLink(destination: QBAboutView()) {
                QBSoftCard {
                    QBLinkLabel(title: "About", detail: "What QuevBruill does and does not do", symbol: "info.circle")
                }
            }
        }
    }
}
