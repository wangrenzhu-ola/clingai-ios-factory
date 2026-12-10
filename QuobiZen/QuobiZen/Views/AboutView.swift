import SwiftUI

struct AboutView: View {
    private var appVersion: String {
        (Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String) ?? "1.0.1"
    }

    var body: some View {
        FolioPageCanvas(title: "About", showsBack: true) {
            IndustrialCard(cornerRadius: 20, padding: 15) {
                VStack(alignment: .leading, spacing: 10) {
                    HStack(alignment: .center, spacing: 10) {
                        VStack(alignment: .leading, spacing: 3) {
                            Text("QuobiZen")
                                .font(.title3.weight(.bold))
                                .foregroundColor(AppTheme.ink)
                            Text("Bindery Studio & Spec Planner")
                                .font(.caption)
                                .foregroundColor(AppTheme.inkTertiary)
                        }
                        Spacer()
                        IndustrialUnitPill(text: "V\(appVersion)", tint: AppTheme.orangeHi)
                    }
                    Text("QuobiZen is a bookbinding notebook and Bindery Studio planner for the page size, signature count, spine thickness, and cover cloth of a sewn book. Version \(appVersion).")
                        .font(.subheadline)
                        .foregroundColor(AppTheme.inkSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            BenchManualSection(
                heading: "What you can calculate",
                bodyText: "Fold a sheet into a page. Turn a page count into whole signatures. Multiply sheets by paper thickness for the spine. Size two cover boards from the page and an overhang. Size the case cloth from those boards, the spine, and a turn-in. Round a waste percent up to sheets you should buy."
            )

            BenchManualSection(
                heading: "Optional Cloud AI & Cloud Sync",
                bodyText: "Every bindery calculator and local rule check runs offline on your iPhone. Optional QuobiZen Cloud AI transmits only the prompt text and selected book measurements you submit over HTTPS exclusively to QuobiZen Bindery Studio's first-party managed inference server at https://quobizen.com/v1/bindery/critique after you grant consent, and you can withdraw consent anytime in Bench → More (gear icon). Optional Cloud Sync runs only when tapped on the Bench tab, sending book titles, fold/signature counts, and status to https://quobizen.com/v1/bindery/sync."
            )

            BenchManualSection(
                heading: "What it leaves out",
                bodyText: "Grain direction is yours to check before you fold. Hinges beside the spine are not widened. Kettle-stitch swell, thread, and headbands are not added. QuobiZen does not impose the printed page numbers onto the sheet."
            )

            BenchManualSection(
                heading: "Support",
                bodyText: "Privacy Policy (https://quobizen.com/privacy), Terms of Service, and Support are opened from Bench → More (gear icon). Contact support@quobizen.com."
            )
        }
    }
}
