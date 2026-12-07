import SwiftUI

struct AboutView: View {
    var body: some View {
        PageScaffold(
            title: "About",
            subtitle: "QuevBruill is an offline notebook for the clock time of a written tune: tempo, meter, bar count, repeats, and how many passes fit in the minutes you have."
        ) {
            SoftCard {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Version 1.0").font(.system(size: 17, weight: .semibold)).foregroundColor(AppColor.ink)
                    Text("Display name: QuevBruill").font(.system(size: 14)).foregroundColor(AppColor.inkSecondary)
                    Text("Bundle ID: com.QuevBruill.app").font(.system(size: 13)).foregroundColor(AppColor.inkSecondary)
                }
            }
            ManualBlock(
                title: "What you can do",
                text: "Save a tune with a tempo, beats per bar, and a bar count. The tune screen writes the beat, the bar, and one pass in minutes and seconds. Tempo turns a bpm into quarter, eighth, sixteenth, dotted-quarter, and triplet lengths in milliseconds. Tempo change reports the percent and a four-bar phrase at both speeds. Bars in a span turns minutes into full bars. Chart time, repeats, and fits in the time use the same pass length. The manual explains each formula and can erase the local file."
            )
            ManualBlock(
                title: "What it will not do",
                text: "It does not play a metronome click or a pitch. It does not listen to you or follow a recording. It counts every beat as a quarter note, so compound meters such as 6/8 need you to decide what the beat is before you type the tempo. Gaps, fermatas, and ritardandos are not in the formula unless you add bars for them."
            )
            ManualBlock(
                title: "Privacy in one paragraph",
                text: "There is no account and no analytics. Tune names and numbers stay in Application Support/QuevBruill/tunes.json. The only network use is opening the privacy policy."
            )
            AppLink(destination: PrivacyPolicyView()) {
                SoftCard { SoftLinkLabel(title: "Read the privacy policy", detail: "Hosted policy page", symbol: "hand.raised") }
            }
            ManualBlock(
                title: "Feedback",
                text: "The support page lists support@quevbruill.com in its support section. That is the contact path for this build."
            )
            LimitNote()
        }
    }
}
