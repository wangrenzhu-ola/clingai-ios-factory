import SwiftUI

struct ZNScreenAbout: View {
    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("ZwouftNuss")
                        .font(.largeTitle.bold())
                        .foregroundColor(ZNPalette.ink)
                    Text("Know what you own—room by room—before moving day.")
                        .font(.title3)
                        .foregroundColor(ZNPalette.inkMuted)
                }
                .znCard()
                aboutBlock(
                    title: "What ZwouftNuss does",
                    body: "ZwouftNuss is an offline catalog for your home. Create rooms, add pieces of furniture, and note sizes, materials, and colors. Use it when you are moving, rearranging, or building an inventory for insurance.\n\nHearth summarizes how many rooms and pieces you have. Pieces lists everything in one view. Rooms groups furniture by space. This app focuses on layout records rather than maintenance schedules or replacement reminders."
                )
                aboutBlock(
                    title: "Privacy and data",
                    body: "Your rooms, dimensions, and furniture pieces stay locally on your iPhone in CoreData without requiring an account, unless you explicitly tap Sync Snapshot in Room Planner—which sends only your room and piece counts over HTTPS to zwouftnuss.com. Optional studio reference guides also load from zwouftnuss.com, and the Adjust SDK measures app install attribution subject to your iOS App Tracking Transparency choice."
                )
                aboutBlock(
                    title: "Limitations",
                    body: "Dimensions are user-entered estimates, not professional measurements. ZwouftNuss does not offer moving quotes, load-bearing advice, or smart-home control."
                )
                Text("Version \(ZNAppIdentity.bundleVersion)")
                    .font(.footnote)
                    .foregroundColor(ZNPalette.inkMuted)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.top, 4)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
            .padding(.bottom, 28)
        }
        .znScreenChrome()
        .navigationTitle("About")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func aboutBlock(title: String, body: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.headline)
                .foregroundColor(ZNPalette.ink)
            Text(body)
                .font(.body)
                .foregroundColor(ZNPalette.ink)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .znCard()
    }
}
