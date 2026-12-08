import SwiftUI

struct AboutView: View {
    var body: some View {
        PageScaffold(
            title: "About",
            subtitle: "TrioGyalt is an offline notebook for a short lumber list: nominal board feet, a softwood dress size, plywood by area, and finish by the can."
        ) {
            SoftCard {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Version 1.0.1").font(.system(size: 17, weight: .semibold)).foregroundColor(AppColor.ink)
                    Text("Display name: TrioGyalt").font(.system(size: 14)).foregroundColor(AppColor.inkSecondary)
                }
            }
            ManualBlock(
                title: "What you can do",
                text: "Save a board with thickness, width, length in feet, and a count. The board screen writes the nominal board feet. If you mark it surfaced, it also applies the softwood dress table and shows the smaller board feet of wood in hand. Feet runs the same division without saving, plus dressed size, plywood sheets, and how many sticks cover a run. Finish turns faces and coats into a fraction of a can, and waste multiplies board feet by a factor. The manual explains each formula and can erase the local file."
            )
            ManualBlock(
                title: "What it will not do",
                text: "It does not price a board, pick a grade, or nest plywood offcuts. It does not cover hardwood in quarter inches or metric stock. Finish ignores soak-in and end grain unless you raise the coats yourself."
            )
            ManualBlock(
                title: "Privacy in one paragraph",
                text: "Board lists, dressed dimensions, and estimator presets stay locally on your device without requiring an account. Optional timber guides connect to triogyalt.com, and the Adjust SDK measures app install attribution subject to your iOS App Tracking Transparency choice."
            )
            AppLink(destination: PrivacyPolicyView()) {
                SoftCard { SoftLinkLabel(title: "Read the privacy policy", detail: "Hosted policy page", symbol: "hand.raised") }
            }
            ManualBlock(
                title: "Feedback",
                text: "The support page lists support@triogyalt.com in its support section. That is the contact path for this build."
            )
            LimitNote()
        }
    }
}
