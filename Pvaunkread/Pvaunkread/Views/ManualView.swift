import SwiftUI

struct ManualView: View {
    @EnvironmentObject private var store: PotStore
    @State private var confirmClear = false

    var body: some View {
        PageScaffold(
            title: "Manual",
            subtitle: "Pvaunkread multiplies a wet size by what remains after shrinkage, and a volume by a density. It does not schedule a firing."
        ) {
            ManualBlock(
                title: "Shrinkage",
                text: "Percent = (wet − fired) / wet × 100. An 8 inch line that fires to 7.04 inches is 12 percent. Fired size = wet × (1 − percent / 100). The same 8 inches at 12 percent is 7.04. To hit a finished 7 inches, throw 7 / 0.88 = 7.95 inches wet. A 10 by 6 inch slab at 12 percent fires to 8.8 by 5.28 inches."
            )
            ManualBlock(
                title: "Weight",
                text: "Slab pounds = length × width × thickness × density, all inches except density in pounds per cubic inch. A 10 by 8 by 0.25 inch slab at 0.072 lb/in³ is 1.44 lb. An open wall uses pi × (outside diameter − thickness) × height × thickness × density. An 8 inch outside diameter, 6 inches tall, 0.25 inch wall, is about 2.63 lb without the floor."
            )
            ManualBlock(
                title: "Coils",
                text: "Turns = height / coil thickness. Length of one turn = pi × (outside diameter − coil thickness). Six inches of 0.5 inch coil on an 8 inch outside diameter is 12 turns of about 23.56 inches, about 23.56 feet in all. Squash and joins use extra clay."
            )
            ManualBlock(
                title: "Where the file lives",
                text: "Pot records are stored locally in Application Support/Pvaunkread/pots.json on this iPhone by default, with no automatic iCloud sync. A lightweight summary of your pot measurements is sent only when you tap Sync Notebook Snapshot in Studio Workshop to calculate shrinkage averages and record a snapshot ID. Deleting the app deletes the local file; Erase all data below clears it while the app stays installed."
            )
            QuietButton(title: "Erase all data", danger: true) { confirmClear = true }
            LimitNote()
        }
        .alert("Erase the pot file?", isPresented: $confirmClear) {
            Button("Cancel", role: .cancel) {}
            Button("Erase", role: .destructive) { store.clearAll() }
        } message: {
            Text("Every pot on this iPhone will be deleted.")
        }
    }
}
