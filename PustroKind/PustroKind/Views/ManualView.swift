import SwiftUI

struct ManualView: View {
    @EnvironmentObject private var store: BoardStore
    @State private var confirmClear = false

    var body: some View {
        PageScaffold(
            title: "Manual",
            subtitle: "TrioGyalt multiplies inches and feet. It does not look up a price list."
        ) {
            ManualBlock(
                title: "Board feet",
                text: "Board feet = thickness inches × width inches × length feet / 12 × count. A 2 by 6 that is 8 feet long is 2 × 6 × 8 / 12 = 8 board feet. Four of them are 32. The divisor is 12 because the unit is a board 12 inches wide and 1 inch thick."
            )
            ManualBlock(
                title: "Dressed softwood",
                text: "Nominal 1 inch dresses to 0.75. Nominal 2 through 7 lose half an inch, so a 2 by 6 is about 1.5 by 5.5. Nominal 8 through 24 lose 0.75, so an 8 is about 7.25. The order is still written in nominal board feet. This is a common US softwood table, not hardwood quartersawn stock."
            )
            ManualBlock(
                title: "Sheets, sticks, finish",
                text: "Plywood count is the project area divided by the sheet area, rounded up. A 10 by 4 foot project on a 4 by 8 sheet is 40 / 32, so 2 sheets. A 27 foot run of 8 foot sticks needs 4 sticks. Finish area is width in feet times length, times faces, times coats. Sixteen square feet on a can rated for 100 is 0.16 can. Waste is net board feet times a factor such as 1.15, which turns 32 into 36.8."
            )
            ManualBlock(
                title: "Where the file lives",
                text: "Application Support/TrioGyalt/boards.json on this iPhone. There is no iCloud sync. Deleting the app deletes the file. Erase all data below does the same thing while the app stays installed."
            )
            QuietButton(title: "Erase all data", danger: true) { confirmClear = true }
            LimitNote()
        }
        .alert("Erase the board file?", isPresented: $confirmClear) {
            Button("Cancel", role: .cancel) {}
            Button("Erase", role: .destructive) { store.clearAll() }
        } message: {
            Text("Every board on this iPhone will be deleted.")
        }
    }
}
