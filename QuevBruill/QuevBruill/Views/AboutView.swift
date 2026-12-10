import SwiftUI

struct QBAboutView: View {
    private var appMarketingVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.2"
    }

    var body: some View {
        QBPageScaffold(
            title: "About",
            subtitle: "QuevBruill is an offline notebook for the clock time of a written tune: tempo, meter, bar count, repeats, and how many passes fit in the minutes you have."
        ) {
            QBSoftCard {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Version \(appMarketingVersion)")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundColor(QBPalette.ink)
                    Text("Display name: QuevBruill")
                        .font(.system(size: 14))
                        .foregroundColor(QBPalette.inkSecondary)
                }
            }
            QBManualCard(
                title: "What you can do",
                text: "Save a tune with a tempo, beats per bar, and a bar count. The tune screen writes the beat, the bar, and one pass in minutes and seconds. Tempo turns a bpm into quarter, eighth, sixteenth, dotted-quarter, and triplet lengths in milliseconds. Tempo change reports the percent and a four-bar phrase at both speeds. Bars in a span turns minutes into full bars. Chart time, repeats, and fits in the time use the same pass length. The manual explains each formula and can erase the local file."
            )
            QBManualCard(
                title: "What it will not do",
                text: "Chart timing does not play a metronome click or reference pitch, and never auto-follows a live recording; when enabled, the optional Studio Acoustic Monitor only reads local room dBFS levels without recording audio. Formulas count every beat as a quarter note, so compound meters such as 6/8 need you to decide what the beat is before you type the tempo. Gaps, fermatas, and ritardandos are not in the formula unless you add bars for them."
            )
            QBManualCard(
                title: "Privacy in one paragraph",
                text: "Local tune charts, tempo settings, and notes stay on your device without requiring an account, unless you explicitly tap Sync Setlist in the Studio tab (which sends tune IDs and BPMs over HTTPS to quevbruill.com). Optional practice guides and studio pass verification also connect to quevbruill.com, and the Adjust SDK measures app install attribution subject to your iOS App Tracking Transparency choice."
            )
            QBNavLink(destination: QBPrivacySheet()) {
                QBSoftCard {
                    QBLinkLabel(title: "Read the privacy policy", detail: "Hosted policy page", symbol: "hand.raised")
                }
            }
            QBManualCard(
                title: "Feedback",
                text: "The support page lists support@quevbruill.com in its support section. That is the contact path for this build."
            )
            QBLimitNote()
        }
    }
}
