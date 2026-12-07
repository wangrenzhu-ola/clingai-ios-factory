import SwiftUI

struct ZNScreenSettings: View {
    @State private var metric = ZNAppPreferences.usesMetricUnits

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                ZNFormSection("Measurements") {
                    Toggle(isOn: $metric) {
                        Text("Show sizes in centimeters")
                            .foregroundColor(ZNPalette.ink)
                    }
                    .toggleStyle(SwitchToggleStyle(tint: ZNPalette.amberDeep))
                    .onChange(of: metric) { v in ZNAppPreferences.usesMetricUnits = v }
                    Text("Values are stored in cm. Turn off to show inches on lists and detail screens.")
                        .font(.caption)
                        .foregroundColor(ZNPalette.inkMuted)
                        .fixedSize(horizontal: false, vertical: true)
                }
                ZNFormSection("Reminders") {
                    Text("ZwouftNuss is a furniture catalog only—it does not send maintenance or upkeep alerts.")
                        .font(.subheadline)
                        .foregroundColor(ZNPalette.inkMuted)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
            .padding(.bottom, 32)
        }
        .znScreenChrome()
        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.inline)
    }
}
