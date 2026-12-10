import SwiftUI
import UIKit

struct BoardsView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var pageWidthText: String = "4.25"
    @State private var pageHeightText: String = "5.5"
    @State private var spineText: String = "0.048"
    @State private var overhang: Double = 0.125
    @State private var turnIn: Double = 0.75
    @State private var showBlockEditor: Bool = false
    @State private var copiedSpec: Bool = false

    private let overhangRange: ClosedRange<Double> = 0.0...0.5
    private let overhangStep: Double = 0.025
    private let turnInRange: ClosedRange<Double> = 0.25...1.5
    private let turnInStep: Double = 0.05

    var body: some View {
        IndustrialScreen {
            headerRow
            if showBlockEditor {
                blockEditorCard
            }
            caseBenchHeroCard
            bentoCraftMatrix
            copyActionStrip
            caseClothLinkRow
            craftLimitBanner
        }
    }

    private var headerRow: some View {
        HStack(alignment: .center, spacing: 12) {
            Text("Boards")
                .font(.largeTitle.weight(.bold))
                .foregroundColor(AppTheme.ink)
            Spacer()
            Button(action: {
                AppHaptics.lightTap()
                withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.2)) {
                    showBlockEditor.toggle()
                }
            }) {
                HStack(spacing: 5) {
                    IndustrialUnitPill(text: pageBlockSummary, tint: AppTheme.cobalt)
                }
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(PlainButtonStyle())
            .accessibilityLabel("Edit page block and spine dimensions")
            .accessibilityValue(pageBlockSummary)
            .accessibilityHint("Toggles numeric fields for page width, page height, and spine")
        }
    }

    private var blockEditorCard: some View {
        IndustrialCard(cornerRadius: 18, padding: 14) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("PAGE BLOCK & SPINE (IN)")
                        .font(.caption.weight(.bold))
                        .foregroundColor(AppTheme.cobalt)
                    Spacer()
                    Button(action: {
                        AppHaptics.lightTap()
                        BinderyKeyboard.dismiss()
                        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.2)) {
                            showBlockEditor = false
                        }
                    }) {
                        Text("Done")
                            .font(.caption.weight(.bold))
                            .foregroundColor(AppTheme.orangeHi)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .fill(AppTheme.well)
                            )
                    }
                    .buttonStyle(PlainButtonStyle())
                }

                HStack(spacing: 10) {
                    FolioDecimalInput(title: "Page W (in)", text: $pageWidthText)
                    FolioDecimalInput(title: "Page H (in)", text: $pageHeightText)
                }

                FolioDecimalInput(title: "Spine gauge (in)", text: $spineText)
            }
        }
    }

    private var caseBenchHeroCard: some View {
        IndustrialCard(cornerRadius: 22, padding: 0) {
            ZStack(alignment: .bottom) {
                Image("usCaseBench")
                    .resizable()
                    .scaledToFill()
                    .frame(maxWidth: .infinity)
                    .frame(height: 198)
                    .clipped()

                HStack(spacing: 10) {
                    legendDot(title: "Nylon Cloth", color: AppTheme.inkSecondary)
                    legendDot(title: "Board", color: AppTheme.signalGreen)
                    legendDot(title: "Spine Bar", color: AppTheme.orange)
                    legendDot(title: "Trim Plate", color: AppTheme.cobalt)
                }
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 12)
                .padding(.vertical, 9)
                .background(AppTheme.well.opacity(0.84))
                .overlay(
                    Rectangle()
                        .fill(AppTheme.rim)
                        .frame(height: 1),
                    alignment: .top
                )
            }
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        }
    }

    private func legendDot(title: String, color: Color) -> some View {
        HStack(spacing: 4) {
            Circle()
                .fill(color)
                .frame(width: 6, height: 6)
            Text(title)
                .font(.caption2.weight(.medium))
                .foregroundColor(AppTheme.ink.opacity(0.9))
                .lineLimit(1)
                .minimumScaleFactor(0.72)
        }
    }

    private var bentoCraftMatrix: some View {
        HStack(alignment: .top, spacing: 12) {
            cutScheduleCard
                .frame(maxWidth: .infinity)
                .layoutPriority(1)

            VStack(spacing: 12) {
                allowanceGaugeCard(
                    title: "OVERHANG",
                    value: overhang,
                    range: overhangRange,
                    step: overhangStep,
                    tint: AppTheme.cobalt
                ) { next in
                    overhang = next
                }

                allowanceGaugeCard(
                    title: "TURN-IN",
                    value: turnIn,
                    range: turnInRange,
                    step: turnInStep,
                    tint: AppTheme.orange
                ) { next in
                    turnIn = next
                }
            }
            .frame(minWidth: 122, maxWidth: 142)
        }
    }

    private var cutScheduleCard: some View {
        IndustrialCard(cornerRadius: 20, padding: 14) {
            VStack(alignment: .leading, spacing: 12) {
                specLine(
                    label: "COVER BOARDS ×2",
                    value: "\(formatTwoDecimals(boardDimensions.width)) × \(formatTwoDecimals(boardDimensions.height))\"",
                    tint: AppTheme.signalGreen
                )

                Rectangle()
                    .fill(AppTheme.rim)
                    .frame(height: 1)

                specLine(
                    label: "SPINE GAUGE",
                    value: "\(formatThreeDecimals(effectiveSpine)) × \(formatTwoDecimals(boardDimensions.height))\"",
                    tint: AppTheme.orange
                )

                Rectangle()
                    .fill(AppTheme.rim)
                    .frame(height: 1)

                specLine(
                    label: "CASE CLOTH CUT",
                    value: "\(formatTwoDecimals(clothDimensions.width)) × \(formatTwoDecimals(clothDimensions.height))\"",
                    tint: AppTheme.cobalt
                )
            }
        }
    }

    private func specLine(label: String, value: String, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(.caption2.weight(.bold))
                .foregroundColor(tint)
                .lineLimit(1)
            Text(value)
                .font(.headline.weight(.bold).monospacedDigit())
                .foregroundColor(AppTheme.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.78)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func allowanceGaugeCard(
        title: String,
        value: Double,
        range: ClosedRange<Double>,
        step: Double,
        tint: Color,
        onUpdate: @escaping (Double) -> Void
    ) -> some View {
        let span = max(range.upperBound - range.lowerBound, 0.001)
        let progress = min(max((value - range.lowerBound) / span, 0), 1)
        let canDecrement = value > range.lowerBound + 0.0001
        let canIncrement = value < range.upperBound - 0.0001

        return IndustrialCard(cornerRadius: 18, padding: 12) {
            VStack(alignment: .leading, spacing: 8) {
                Text(title)
                    .font(.caption2.weight(.bold))
                    .foregroundColor(tint)
                    .lineLimit(1)

                Text("\(formatThreeDecimals(value))\"")
                    .font(.title3.weight(.bold).monospacedDigit())
                    .foregroundColor(AppTheme.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)

                GeometryReader { proxy in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(AppTheme.well)
                        Capsule()
                            .fill(tint)
                            .frame(width: max(6, proxy.size.width * CGFloat(progress)))
                    }
                }
                .frame(height: 5)

                HStack(spacing: 8) {
                    gaugeStepButton(symbol: "minus", enabled: canDecrement, label: "Decrease \(title.lowercased())") {
                        let next = max(range.lowerBound, BindingMath.round4(value - step))
                        onUpdate(next)
                    }

                    gaugeStepButton(symbol: "plus", enabled: canIncrement, label: "Increase \(title.lowercased())") {
                        let next = min(range.upperBound, BindingMath.round4(value + step))
                        onUpdate(next)
                    }
                }
            }
        }
    }

    private func gaugeStepButton(
        symbol: String,
        enabled: Bool,
        label: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: {
            AppHaptics.lightTap()
            action()
        }) {
            Image(systemName: symbol)
                .font(.caption.weight(.bold))
                .foregroundColor(enabled ? AppTheme.ink : AppTheme.inkTertiary)
                .frame(maxWidth: .infinity)
                .frame(height: 30)
                .background(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(AppTheme.well)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .stroke(AppTheme.rim, lineWidth: 1)
                )
                .frame(minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(PlainButtonStyle())
        .disabled(!enabled)
        .accessibilityLabel(label)
    }

    private var copyActionStrip: some View {
        IndustrialOrangeActionStrip(
            title: copiedSpec ? "Copied Cut Sheet" : "Copy Cut Sheet Spec",
            symbol: copiedSpec ? "checkmark" : "doc.on.doc"
        ) {
            UIPasteboard.general.string = cutSheetSpecText
            AppHaptics.success()
            withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.16)) {
                copiedSpec = true
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.2)) {
                    copiedSpec = false
                }
            }
        }
    }

    private var caseClothLinkRow: some View {
        NavigationLink(destination: CaseClothView()) {
            IndustrialCard(cornerRadius: 18, padding: 13) {
                HStack(spacing: 12) {
                    Image(systemName: "rectangle.on.rectangle")
                        .font(.subheadline.weight(.semibold))
                        .foregroundColor(AppTheme.cobalt)
                        .frame(width: 38, height: 38)
                        .background(
                            RoundedRectangle(cornerRadius: 11, style: .continuous)
                                .fill(AppTheme.cobalt.opacity(0.15))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 11, style: .continuous)
                                .stroke(AppTheme.cobalt.opacity(0.32), lineWidth: 1)
                        )

                    VStack(alignment: .leading, spacing: 2) {
                        Text("Case Cloth Details")
                            .font(.subheadline.weight(.semibold))
                            .foregroundColor(AppTheme.ink)
                        Text("Two boards, spine & turn-in breakdown")
                            .font(.caption)
                            .foregroundColor(AppTheme.inkSecondary)
                            .lineLimit(1)
                    }

                    Spacer(minLength: 8)

                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.bold))
                        .foregroundColor(AppTheme.inkTertiary)
                }
            }
        }
        .isDetailLink(false)
        .buttonStyle(PlainButtonStyle())
    }

    private var craftLimitBanner: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Spine edge stays flush with the sewn block; overhang adds once on fore-edge and twice at head & tail.")
                .font(.footnote)
                .foregroundColor(AppTheme.inkSecondary)
                .fixedSize(horizontal: false, vertical: true)
            BenchFootnote()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(AppTheme.well)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(AppTheme.rim, lineWidth: 1)
        )
    }

    private var effectivePageWidth: Double {
        if let parsed = BindingMath.parseDecimal(pageWidthText), parsed > 0 {
            return parsed
        }
        return 4.25
    }

    private var effectivePageHeight: Double {
        if let parsed = BindingMath.parseDecimal(pageHeightText), parsed > 0 {
            return parsed
        }
        return 5.5
    }

    private var effectiveSpine: Double {
        if let parsed = BindingMath.parseDecimal(spineText), parsed >= 0 {
            return parsed
        }
        return 0.048
    }

    private var pageBlockSummary: String {
        "\(BindingMath.inches(effectivePageWidth))×\(BindingMath.inches(effectivePageHeight))\""
    }

    private var boardDimensions: (width: Double, height: Double) {
        BindingMath.boardSize(
            pageWidth: effectivePageWidth,
            pageHeight: effectivePageHeight,
            overhang: overhang
        )
    }

    private var clothDimensions: (width: Double, height: Double) {
        BindingMath.caseSize(
            boardWidth: boardDimensions.width,
            boardHeight: boardDimensions.height,
            spine: effectiveSpine,
            turnIn: turnIn
        )
    }

    private var cutSheetSpecText: String {
        """
        QuobiZen Case Cut Sheet
        Page Block: \(BindingMath.inches(effectivePageWidth)) × \(BindingMath.inches(effectivePageHeight)) in
        Overhang: \(formatThreeDecimals(overhang)) in | Turn-in: \(formatThreeDecimals(turnIn)) in
        Cover Boards ×2: \(formatTwoDecimals(boardDimensions.width)) × \(formatTwoDecimals(boardDimensions.height)) in
        Spine Gauge: \(formatThreeDecimals(effectiveSpine)) × \(formatTwoDecimals(boardDimensions.height)) in
        Case Cloth Cut: \(formatTwoDecimals(clothDimensions.width)) × \(formatTwoDecimals(clothDimensions.height)) in
        """
    }

    private func formatTwoDecimals(_ value: Double) -> String {
        String(format: "%.2f", value)
    }

    private func formatThreeDecimals(_ value: Double) -> String {
        String(format: "%.3f", value)
    }
}
