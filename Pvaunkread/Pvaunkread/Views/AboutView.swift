import SwiftUI

struct AboutView: View {
    private var appVersion: String {
        (Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String) ?? "1.1.0"
    }

    var body: some View {
        PageScaffold(
            title: "About",
            subtitle: "Pvaunkread is a pottery notebook for clay shrinkage, slab weight, open walls, coil length, and optional kiln reference sync."
        ) {
            SoftCard {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Version \(appVersion)").font(.headline).foregroundColor(AppColor.ink)
                    Text("Display name: Pvaunkread").font(.subheadline).foregroundColor(AppColor.inkSecondary)
                    Text("Bundle ID: com.Pvaunkread.app").font(.footnote).foregroundColor(AppColor.inkSecondary)
                }
            }
            ManualBlock(
                title: "What you can do",
                text: "Save a pot with wet width, wet height, and one shrinkage percent. The pot screen writes the fired width and height. Shrink turns a wet measurement and a fired measurement into a percent. Size to throw starts from the finished inches you want. Slab both ways shrinks a rectangle. Clay weight uses a density you can change, defaulting to 0.072 pounds per cubic inch. Open wall estimates a cylinder without the floor. Coil length estimates the clay line for a straight wall. The manual explains each formula and can erase the local file."
            )
            ManualBlock(
                title: "What it will not do",
                text: "The shrinkage formulas do not control a kiln or adjust for individual kiln ramp rates; the Studio Workshop tab provides reference Cone 06–10 peak temperature guides only. It does not know if your clay shrinks more from wet to leather than from leather to fired. One percent is used in both directions. The wall and coil estimates ignore the floor, the rim, and clay you squash away."
            )
            ManualBlock(
                title: "Privacy in one paragraph",
                text: "Pot records stay locally in Application Support/Pvaunkread/pots.json. Network requests load the hosted policy pages as well as optional Kiln Cloud guides and Notebook Snapshot summaries in Studio Workshop. Pvaunkread also uses the Adjust SDK to measure app installs and campaign performance in accordance with iOS App Tracking Transparency (ATT) settings; declining tracking does not limit any pottery notebook or kiln features."
            )
            AppLink(destination: PrivacyPolicyView()) {
                SoftCard { SoftLinkLabel(title: "Read the privacy policy", detail: "Hosted policy page", symbol: "hand.raised") }
            }
            ManualBlock(
                title: "Feedback",
                text: "Need help with Pvaunkread? Contact \(AppLinks.supportEmail) or open the Support Center link."
            )
            LimitNote()
        }
    }
}
