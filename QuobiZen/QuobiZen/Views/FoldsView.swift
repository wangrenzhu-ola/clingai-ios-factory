import SwiftUI

struct FoldsView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var sheetWidth: Double = 17.0
    @State private var sheetHeight: Double = 11.0
    @State private var foldIndex: Int = 2
    @State private var useMetric: Bool = false

    private let minSheetInches: Double = 6.0
    private let maxSheetInches: Double = 36.0
    private let stepInches: Double = 0.5
    private let mmPerInch: Double = 25.4

    private let foldOptions: [(code: String, pagesLabel: String, formatName: String)] = [
        ("1F", "4pp", "Folio"),
        ("2F", "8pp", "Quarto"),
        ("3F", "16pp", "Octavo")
    ]

    var body: some View {
        IndustrialScreen {
            headerRow
            foldMatHeroCard
            controlsMatrix
            secondaryLinks
        }
    }

    private var headerRow: some View {
        HStack(alignment: .center, spacing: 12) {
            Text("Sheets")
                .font(.largeTitle.weight(.bold))
                .foregroundColor(AppTheme.ink)
            Spacer()
            unitTogglePill
        }
    }

    private var unitTogglePill: some View {
        Button(action: {
            AppHaptics.lightTap()
            withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.16)) {
                useMetric.toggle()
            }
        }) {
            HStack(spacing: 6) {
                Text("IN")
                    .font(.caption.weight(.bold))
                    .foregroundColor(useMetric ? AppTheme.inkTertiary : AppTheme.orangeHi)
                Text("/")
                    .font(.caption.weight(.semibold))
                    .foregroundColor(AppTheme.inkTertiary)
                Text("MM")
                    .font(.caption.weight(.bold))
                    .foregroundColor(useMetric ? AppTheme.orangeHi : AppTheme.inkTertiary)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(AppTheme.well)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(AppTheme.rim, lineWidth: 1)
            )
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(PlainButtonStyle())
        .accessibilityLabel("Measurement unit")
        .accessibilityValue(useMetric ? "Millimeters" : "Inches")
        .accessibilityHint("Switches sheet dimensions between inches and millimeters")
    }

    private var foldMatHeroCard: some View {
        IndustrialCard(cornerRadius: 22, padding: 0) {
            VStack(alignment: .leading, spacing: 0) {
                ZStack(alignment: .bottom) {
                    Image("usFoldMat")
                        .resizable()
                        .scaledToFill()
                        .frame(maxWidth: .infinity)
                        .frame(height: 184)
                        .clipped()

                    LinearGradient(
                        colors: [Color.clear, AppTheme.surfaceHi.opacity(0.92)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                    .frame(height: 36)
                }

                HStack(alignment: .bottom, spacing: 12) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(cutSizeReadout)
                            .font(.title2.weight(.bold).monospacedDigit())
                            .foregroundColor(AppTheme.ink)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)

                        Text("\(currentFormatName) page cut · \(stockSummaryText)")
                            .font(.caption.monospacedDigit())
                            .foregroundColor(AppTheme.inkSecondary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }

                    Spacer(minLength: 6)

                    IndustrialUnitPill(text: "\(pagesPerSheet) PP / SHT", tint: AppTheme.cobalt)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 14)
            }
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        }
    }

    private var controlsMatrix: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(spacing: 11) {
                caliperSliderCard(
                    label: "SHEET WIDTH",
                    value: $sheetWidth,
                    accessibilityName: "Sheet width"
                )
                caliperSliderCard(
                    label: "SHEET HEIGHT",
                    value: $sheetHeight,
                    accessibilityName: "Sheet height"
                )
            }
            .frame(maxWidth: .infinity)

            foldDialColumn
        }
    }

    private func caliperSliderCard(
        label: String,
        value: Binding<Double>,
        accessibilityName: String
    ) -> some View {
        IndustrialCard(cornerRadius: 18, padding: 13) {
            VStack(alignment: .leading, spacing: 9) {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(label)
                        .font(.caption2.weight(.bold))
                        .foregroundColor(AppTheme.inkSecondary)
                        .lineLimit(1)
                    Spacer(minLength: 4)
                    HStack(alignment: .firstTextBaseline, spacing: 3) {
                        Text(formatSliderReadout(value.wrappedValue))
                            .font(.headline.weight(.bold).monospacedDigit())
                            .foregroundColor(AppTheme.ink)
                        Text(useMetric ? "mm" : "in")
                            .font(.caption.weight(.semibold))
                            .foregroundColor(AppTheme.inkTertiary)
                    }
                }

                ZStack {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(AppTheme.well)
                        .overlay(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .stroke(AppTheme.rim, lineWidth: 1)
                        )
                        .overlay(
                            HStack(spacing: 0) {
                                ForEach(0..<25, id: \.self) { tick in
                                    Spacer(minLength: 0)
                                    Rectangle()
                                        .fill(tick % 5 == 0 ? AppTheme.inkSecondary.opacity(0.45) : AppTheme.inkTertiary.opacity(0.28))
                                        .frame(width: 1, height: tick % 5 == 0 ? 12 : 7)
                                }
                                Spacer(minLength: 0)
                            }
                            .padding(.horizontal, 10)
                        )
                        .frame(height: 30)

                    Slider(value: value, in: minSheetInches...maxSheetInches, step: stepInches)
                        .tint(AppTheme.orange)
                        .padding(.horizontal, 8)
                        .accessibilityLabel(accessibilityName)
                }

                HStack(spacing: 8) {
                    stepButton(symbol: "minus", enabled: value.wrappedValue > minSheetInches) {
                        let next = max(minSheetInches, (value.wrappedValue - stepInches))
                        value.wrappedValue = (next * 2).rounded() / 2
                    }
                    .accessibilityLabel("Decrease \(accessibilityName)")

                    Spacer()

                    Text(rangeHintText)
                        .font(.caption2.monospacedDigit())
                        .foregroundColor(AppTheme.inkTertiary)

                    Spacer()

                    stepButton(symbol: "plus", enabled: value.wrappedValue < maxSheetInches) {
                        let next = min(maxSheetInches, (value.wrappedValue + stepInches))
                        value.wrappedValue = (next * 2).rounded() / 2
                    }
                    .accessibilityLabel("Increase \(accessibilityName)")
                }
            }
        }
    }

    private func stepButton(symbol: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: {
            AppHaptics.lightTap()
            action()
        }) {
            Image(systemName: symbol)
                .font(.caption.weight(.bold))
                .foregroundColor(enabled ? AppTheme.ink : AppTheme.inkTertiary)
                .frame(width: 34, height: 28)
                .background(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(AppTheme.well)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .stroke(AppTheme.rim, lineWidth: 1)
                )
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(PlainButtonStyle())
        .disabled(!enabled)
    }

    private var foldDialColumn: some View {
        VStack(spacing: 6) {
            ForEach(foldOptions.indices, id: \.self) { index in
                let option = foldOptions[index]
                let isSelected = foldIndex == index
                Button(action: {
                    AppHaptics.lightTap()
                    withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.16)) {
                        foldIndex = index
                    }
                }) {
                    VStack(spacing: 2) {
                        Text(option.code)
                            .font(.subheadline.weight(.bold).monospacedDigit())
                            .foregroundColor(isSelected ? AppTheme.well : AppTheme.inkSecondary)
                        Text(option.pagesLabel)
                            .font(.caption2.weight(.semibold).monospacedDigit())
                            .foregroundColor(isSelected ? AppTheme.well.opacity(0.84) : AppTheme.inkTertiary)
                    }
                    .frame(maxWidth: .infinity)
                    .frame(minHeight: 74)
                    .background(
                        Group {
                            if isSelected {
                                RoundedRectangle(cornerRadius: 13, style: .continuous)
                                    .fill(
                                        LinearGradient(
                                            colors: [AppTheme.orangeHi, AppTheme.orange],
                                            startPoint: .topLeading,
                                            endPoint: .bottomTrailing
                                        )
                                    )
                            } else {
                                Color.clear
                            }
                        }
                    )
                    .shadow(color: isSelected ? AppTheme.orange.opacity(0.32) : Color.clear, radius: 8, x: 0, y: 3)
                }
                .buttonStyle(PlainButtonStyle())
                .accessibilityLabel("\(index + 1) folds, \(option.pagesLabel)")
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
        .padding(5)
        .frame(minWidth: 74, maxWidth: 82)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(AppTheme.well)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(AppTheme.rim, lineWidth: 1)
        )
    }

    private var secondaryLinks: some View {
        VStack(spacing: 10) {
            NavigationLink(destination: SignaturePlanView()) {
                compactIndexRow(
                    title: "Signature Planner",
                    subtitle: "12 sheets · 0 blank leaves",
                    preview: "2 × 6",
                    symbol: "square.stack.3d.up",
                    tint: AppTheme.signalGreen
                )
            }
            .isDetailLink(false)
            .buttonStyle(PlainButtonStyle())

            NavigationLink(destination: SpineView()) {
                compactIndexRow(
                    title: "Spine Caliper & Waste",
                    subtitle: spineSubtitleText,
                    preview: spinePreviewText,
                    symbol: "rectangle.split.2x1",
                    tint: AppTheme.yellow
                )
            }
            .isDetailLink(false)
            .buttonStyle(PlainButtonStyle())
        }
    }

    private func compactIndexRow(
        title: String,
        subtitle: String,
        preview: String,
        symbol: String,
        tint: Color
    ) -> some View {
        IndustrialCard(cornerRadius: 18, padding: 13) {
            HStack(spacing: 12) {
                Image(systemName: symbol)
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(tint)
                    .frame(width: 38, height: 38)
                    .background(
                        RoundedRectangle(cornerRadius: 11, style: .continuous)
                            .fill(tint.opacity(0.15))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 11, style: .continuous)
                            .stroke(tint.opacity(0.32), lineWidth: 1)
                    )

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundColor(AppTheme.ink)
                    Text(subtitle)
                        .font(.caption.monospacedDigit())
                        .foregroundColor(AppTheme.inkSecondary)
                        .lineLimit(1)
                }

                Spacer(minLength: 8)

                HStack(spacing: 5) {
                    Text(preview)
                        .font(.subheadline.weight(.semibold).monospacedDigit())
                        .foregroundColor(tint)
                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.bold))
                        .foregroundColor(AppTheme.inkTertiary)
                }
            }
        }
    }

    private var folds: Int {
        foldIndex + 1
    }

    private var pagesPerSheet: Int {
        BindingMath.pagesPerSheet(folds: folds)
    }

    private var pageCut: (width: Double, height: Double) {
        BindingMath.pageSize(width: sheetWidth, height: sheetHeight, folds: folds)
    }

    private var currentFormatName: String {
        foldOptions[min(max(foldIndex, 0), foldOptions.count - 1)].formatName
    }

    private var cutSizeReadout: String {
        if useMetric {
            let w = pageCut.width * mmPerInch
            let h = pageCut.height * mmPerInch
            return String(format: "%.1f × %.1f mm", w, h)
        } else {
            return String(format: "%.2f × %.2f\"", pageCut.width, pageCut.height)
        }
    }

    private var stockSummaryText: String {
        if useMetric {
            let w = sheetWidth * mmPerInch
            let h = sheetHeight * mmPerInch
            return String(format: "%.0f × %.0f mm stock", w, h)
        } else {
            return "\(BindingMath.inches(sheetWidth)) × \(BindingMath.inches(sheetHeight))\" stock"
        }
    }

    private var rangeHintText: String {
        if useMetric {
            return String(format: "%.0f–%.0f mm", minSheetInches * mmPerInch, maxSheetInches * mmPerInch)
        } else {
            return "\(BindingMath.inches(minSheetInches))–\(BindingMath.inches(maxSheetInches))\""
        }
    }

    private var spineSubtitleText: String {
        if useMetric {
            return "0.10 mm stock + 10% spare"
        } else {
            return "0.004\" stock + 10% spare"
        }
    }

    private var spinePreviewText: String {
        let defaultSpine = BindingMath.spineInches(caliper: 0.004, sheetCount: 12)
        if useMetric {
            return String(format: "%.2f mm", defaultSpine * mmPerInch)
        } else {
            return String(format: "%.3f\"", defaultSpine)
        }
    }

    private func formatSliderReadout(_ inches: Double) -> String {
        if useMetric {
            return String(format: "%.1f", inches * mmPerInch)
        } else {
            return String(format: "%.1f", inches)
        }
    }
}
