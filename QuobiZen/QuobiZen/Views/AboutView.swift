import SwiftUI

struct AboutView: View {
    var body: some View {
        PageScaffold(title: "About", showsBack: true) {
            ManualBlock(heading: "QuobiZen", bodyText: "QuobiZen is a bookbinding notebook and Bindery Studio planner for the page size, signature count, spine thickness, and cover cloth of a sewn book. Version 1.0. The name on the home screen is QuobiZen. The bundle ID is com.QuobiZen.app.")
            ManualBlock(heading: "What you can calculate", bodyText: "Fold a sheet into a page. Turn a page count into whole signatures. Multiply sheets by paper thickness for the spine. Size two cover boards from the page and an overhang. Size the case cloth from those boards, the spine, and a turn-in. Round a waste percent up to sheets you should buy.")
            ManualBlock(heading: "What it leaves out", bodyText: "Grain direction is yours to check before you fold. Hinges beside the spine are not widened. Kettle-stitch swell, thread, and headbands are not added. QuobiZen does not impose the printed page numbers onto the sheet.")
            ManualBlock(heading: "Support", bodyText: "Privacy Policy, Terms of Service, and Support are opened from More and Bindery Studio. Contact support@quobizen.com.")
        }
    }
}
