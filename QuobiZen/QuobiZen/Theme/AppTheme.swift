import SwiftUI
import UIKit

enum BinderyKeyboard {
    static func dismiss() {
        let resign = #selector(UIResponder.resignFirstResponder)
        UIApplication.shared.sendAction(resign, to: nil, from: nil, for: nil)
    }
}

extension View {
    @ViewBuilder
    func appHiddenNavigationBar() -> some View {
        if #available(iOS 16.0, *) {
            toolbar(.hidden, for: .navigationBar)
        } else {
            navigationBarHidden(true)
        }
    }

    @ViewBuilder
    func appScrollDismissesKeyboard() -> some View {
        if #available(iOS 16.0, *) {
            scrollDismissesKeyboard(.interactively)
        } else {
            self
        }
    }

    func hidesFloatingDock(_ hidden: Bool = true) -> some View {
        modifier(BinderyDockSuppression(shouldHide: hidden))
    }
}

final class FloatingDockVisibility: ObservableObject {
    @Published private(set) var hiddenCount = 0

    var isHidden: Bool { hiddenCount > 0 }

    func pushHide() {
        hiddenCount += 1
    }

    func popHide() {
        hiddenCount = max(0, hiddenCount - 1)
    }
}

private struct BinderyDockEnvKey: EnvironmentKey {
    static let defaultValue: FloatingDockVisibility? = nil
}

extension EnvironmentValues {
    var floatingDockVisibility: FloatingDockVisibility? {
        get { self[BinderyDockEnvKey.self] }
        set { self[BinderyDockEnvKey.self] = newValue }
    }
}

private struct BinderyDockSuppression: ViewModifier {
    let shouldHide: Bool
    @Environment(\.floatingDockVisibility) private var dockTracker
    @State private var pushedToken = false

    func body(content: Content) -> some View {
        content
            .onAppear {
                guard shouldHide, !pushedToken else { return }
                pushedToken = true
                dockTracker?.pushHide()
            }
            .onDisappear {
                guard pushedToken else { return }
                pushedToken = false
                dockTracker?.popHide()
            }
    }
}

enum AppTheme {
    private static func swatch(_ r: Double, _ g: Double, _ b: Double) -> Color {
        Color(red: r / 255.0, green: g / 255.0, blue: b / 255.0)
    }

    // Carbon Steel & Signal Orange Bindery Palette
    static let canvas = swatch(18, 17, 16)
    static let surfaceHi = swatch(31, 30, 28)
    static let surfaceLo = swatch(23, 22, 21)
    static let well = swatch(12, 11, 11)

    static let ink = swatch(244, 242, 238)
    static let inkSecondary = swatch(184, 180, 174)
    static let inkTertiary = swatch(150, 146, 140)

    static let accent = swatch(255, 107, 44)
    static let orange = swatch(255, 107, 44)
    static let orangeHi = swatch(255, 135, 82)
    static let cobalt = swatch(82, 148, 255)
    static let yellow = swatch(242, 184, 48)
    static let signalGreen = swatch(60, 209, 148)
    static let rim = Color.white.opacity(0.11)

    static let card = surfaceHi
    static let inset = well
    static let veil = canvas.opacity(0.96)
}

enum AppHaptics {
    static func lightTap() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    static func mediumTap() {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
    }

    static func success() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }

    static func warning() {
        UINotificationFeedbackGenerator().notificationOccurred(.warning)
    }
}

struct CarbonBackdrop: View {
    var body: some View {
        ZStack {
            AppTheme.canvas

            RadialGradient(
                colors: [AppTheme.orange.opacity(0.065), .clear],
                center: UnitPoint(x: 0.14, y: 0.04),
                startRadius: 12,
                endRadius: 340
            )

            RadialGradient(
                colors: [AppTheme.cobalt.opacity(0.055), .clear],
                center: UnitPoint(x: 0.88, y: 0.08),
                startRadius: 12,
                endRadius: 320
            )

            LinearGradient(
                colors: [.clear, Color.black.opacity(0.28)],
                startPoint: .center,
                endPoint: .bottom
            )
        }
        .ignoresSafeArea()
    }
}

struct IndustrialScreen<Content: View>: View {
    let bottomInset: CGFloat
    private let bodyContent: () -> Content
    @Environment(\.horizontalSizeClass) private var sizeClass

    init(bottomInset: CGFloat = 104, @ViewBuilder content: @escaping () -> Content) {
        self.bottomInset = bottomInset
        self.bodyContent = content
    }

    var body: some View {
        ZStack {
            CarbonBackdrop()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 14) {
                    bodyContent()
                }
                .frame(maxWidth: sizeClass == .regular ? 720 : .infinity, alignment: .leading)
                .frame(maxWidth: .infinity, alignment: .center)
                .padding(.horizontal, 18)
                .padding(.top, 10)
                .padding(.bottom, bottomInset)
            }
            .appScrollDismissesKeyboard()
        }
        .appHiddenNavigationBar()
    }
}

struct IndustrialCard<Content: View>: View {
    let cornerRadius: CGFloat
    let padding: CGFloat
    private let cardContent: () -> Content

    init(
        cornerRadius: CGFloat = 20,
        padding: CGFloat = 15,
        @ViewBuilder content: @escaping () -> Content
    ) {
        self.cornerRadius = cornerRadius
        self.padding = padding
        self.cardContent = content
    }

    var body: some View {
        let outline = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)

        VStack(alignment: .leading, spacing: 0) {
            cardContent()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(padding)
        .background(
            LinearGradient(
                colors: [AppTheme.surfaceHi, AppTheme.surfaceLo],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .clipShape(outline)
        .overlay(
            outline.stroke(
                LinearGradient(
                    colors: [Color.white.opacity(0.16), AppTheme.rim, Color.white.opacity(0.04)],
                    startPoint: .top,
                    endPoint: .bottom
                ),
                lineWidth: 1
            )
        )
        .shadow(color: Color.black.opacity(0.42), radius: 14, x: 0, y: 8)
    }
}

struct IndustrialBackButton: View {
    @Environment(\.presentationMode) private var presentationMode

    var body: some View {
        let tile = RoundedRectangle(cornerRadius: 12, style: .continuous)

        Button {
            AppHaptics.lightTap()
            presentationMode.wrappedValue.dismiss()
        } label: {
            Image(systemName: "chevron.left")
                .font(.callout.weight(.semibold))
                .foregroundColor(AppTheme.ink)
                .frame(width: 38, height: 38)
                .background(
                    LinearGradient(
                        colors: [AppTheme.surfaceHi, AppTheme.surfaceLo],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .clipShape(tile)
                .overlay(tile.stroke(AppTheme.rim, lineWidth: 1))
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Back")
        .accessibilityHint("Returns to the previous screen")
    }
}

struct IndustrialIconButton: View {
    let symbol: String
    let tint: Color
    let accessibilityLabel: String
    let action: () -> Void

    init(
        symbol: String,
        tint: Color = AppTheme.ink,
        accessibilityLabel: String = "",
        action: @escaping () -> Void
    ) {
        self.symbol = symbol
        self.tint = tint
        self.accessibilityLabel = accessibilityLabel
        self.action = action
    }

    var body: some View {
        let tile = RoundedRectangle(cornerRadius: 12, style: .continuous)

        Button {
            AppHaptics.lightTap()
            action()
        } label: {
            Image(systemName: symbol)
                .font(.callout.weight(.semibold))
                .foregroundColor(tint)
                .frame(width: 38, height: 38)
                .background(
                    LinearGradient(
                        colors: [AppTheme.surfaceHi, AppTheme.surfaceLo],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .clipShape(tile)
                .overlay(tile.stroke(AppTheme.rim, lineWidth: 1))
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(accessibilityLabel.isEmpty ? symbol : accessibilityLabel)
    }
}

struct IndustrialUnitPill: View {
    let text: String
    let tint: Color

    init(text: String, tint: Color = AppTheme.orangeHi) {
        self.text = text
        self.tint = tint
    }

    var body: some View {
        let pill = RoundedRectangle(cornerRadius: 10, style: .continuous)

        Text(text)
            .font(.caption.weight(.semibold).monospacedDigit())
            .foregroundColor(tint)
            .padding(.horizontal, 11)
            .padding(.vertical, 6)
            .background(AppTheme.well)
            .clipShape(pill)
            .overlay(pill.stroke(AppTheme.rim, lineWidth: 1))
    }
}

struct IndustrialOrangeActionStrip: View {
    let title: String
    let symbol: String
    let action: () -> Void

    init(title: String, symbol: String, action: @escaping () -> Void) {
        self.title = title
        self.symbol = symbol
        self.action = action
    }

    var body: some View {
        let strip = RoundedRectangle(cornerRadius: 16, style: .continuous)

        Button {
            AppHaptics.mediumTap()
            action()
        } label: {
            HStack(spacing: 12) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(AppTheme.ink)
                Spacer()
                Image(systemName: symbol)
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(AppTheme.orangeHi)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .frame(minHeight: 48)
            .background(
                LinearGradient(
                    colors: [
                        AppTheme.orange.opacity(0.20),
                        AppTheme.surfaceHi,
                        AppTheme.cobalt.opacity(0.14)
                    ],
                    startPoint: .leading,
                    endPoint: .trailing
                )
            )
            .clipShape(strip)
            .overlay(
                strip.stroke(
                    LinearGradient(
                        colors: [AppTheme.orange.opacity(0.55), AppTheme.cobalt.opacity(0.45)],
                        startPoint: .leading,
                        endPoint: .trailing
                    ),
                    lineWidth: 1
                )
            )
            .shadow(color: Color.black.opacity(0.32), radius: 10, x: 0, y: 5)
        }
        .buttonStyle(.plain)
    }
}

struct FolioPageCanvas<Content: View>: View {
    let title: String
    let showsBack: Bool
    private let pageContent: () -> Content
    @Environment(\.horizontalSizeClass) private var sizeClass

    init(title: String, showsBack: Bool = false, @ViewBuilder content: @escaping () -> Content) {
        self.title = title
        self.showsBack = showsBack
        self.pageContent = content
    }

    var body: some View {
        ZStack {
            CarbonBackdrop()

            VStack(alignment: .leading, spacing: 0) {
                if showsBack {
                    HStack {
                        IndustrialBackButton()
                        Spacer()
                    }
                    .padding(.horizontal, 15)
                    .padding(.top, 6)
                }

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 16) {
                        Text(title)
                            .font(.largeTitle.weight(.bold))
                            .foregroundColor(AppTheme.ink)
                        pageContent()
                    }
                    .frame(maxWidth: sizeClass == .regular ? 720 : .infinity, alignment: .leading)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.horizontal, 18)
                    .padding(.top, showsBack ? 4 : 12)
                    .padding(.bottom, 112)
                }
                .appScrollDismissesKeyboard()
            }
        }
        .appHiddenNavigationBar()
        .hidesFloatingDock(showsBack)
    }
}

struct FolioCard<Content: View>: View {
    @ViewBuilder var content: () -> Content

    var body: some View {
        IndustrialCard(cornerRadius: 18, padding: 15) {
            VStack(alignment: .leading, spacing: 10) {
                content()
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

struct FolioTextBox: View {
    let title: String
    @Binding var text: String

    var body: some View {
        let frameShape = RoundedRectangle(cornerRadius: 12, style: .continuous)

        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundColor(AppTheme.inkSecondary)
            TextField(title, text: $text)
                .font(.body)
                .foregroundColor(AppTheme.ink)
                .tint(AppTheme.orange)
                .padding(.horizontal, 13)
                .padding(.vertical, 12)
                .background(AppTheme.well)
                .clipShape(frameShape)
                .overlay(frameShape.stroke(AppTheme.rim, lineWidth: 1))
        }
    }
}

private struct FolioNumericFieldBridge: UIViewRepresentable {
    let placeholderText: String
    let padKind: UIKeyboardType
    @Binding var valueText: String

    final class DelegateRelay: NSObject, UITextFieldDelegate {
        @Binding var boundValue: String
        init(boundValue: Binding<String>) { _boundValue = boundValue }
        @objc func handleTextEdit(_ input: UITextField) { boundValue = input.text ?? "" }
        @objc func finishEntry() { BinderyKeyboard.dismiss() }
        func textFieldShouldReturn(_ textField: UITextField) -> Bool {
            textField.resignFirstResponder()
            return true
        }
    }

    func makeCoordinator() -> DelegateRelay { DelegateRelay(boundValue: $valueText) }

    func makeUIView(context: Context) -> UITextField {
        let input = UITextField(frame: .zero)
        input.keyboardType = padKind
        input.keyboardAppearance = .dark
        input.overrideUserInterfaceStyle = .dark
        input.attributedPlaceholder = NSAttributedString(
            string: placeholderText,
            attributes: [.foregroundColor: UIColor(AppTheme.inkTertiary)]
        )
        input.borderStyle = .none
        input.font = UIFont.preferredFont(forTextStyle: .body)
        input.adjustsFontForContentSizeCategory = true
        input.textColor = UIColor(AppTheme.ink)
        input.tintColor = UIColor(AppTheme.orange)
        input.accessibilityLabel = placeholderText
        input.delegate = context.coordinator
        input.setContentHuggingPriority(.defaultLow, for: .horizontal)
        input.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        input.addTarget(context.coordinator, action: #selector(DelegateRelay.handleTextEdit(_:)), for: .editingChanged)

        let accessoryBar = UIToolbar()
        accessoryBar.overrideUserInterfaceStyle = .dark
        accessoryBar.sizeToFit()
        let flex = UIBarButtonItem(barButtonSystemItem: .flexibleSpace, target: nil, action: nil)
        let closeItem = UIBarButtonItem(title: "Done", style: .done, target: context.coordinator, action: #selector(DelegateRelay.finishEntry))
        closeItem.tintColor = UIColor(AppTheme.orange)
        accessoryBar.items = [flex, closeItem]
        input.inputAccessoryView = accessoryBar
        input.text = valueText
        return input
    }

    func updateUIView(_ uiView: UITextField, context: Context) {
        if uiView.text != valueText { uiView.text = valueText }
        uiView.accessibilityLabel = placeholderText
    }
}

struct FolioDecimalInput: View {
    let title: String
    @Binding var text: String

    var body: some View {
        let frameShape = RoundedRectangle(cornerRadius: 12, style: .continuous)

        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundColor(AppTheme.inkSecondary)
            FolioNumericFieldBridge(placeholderText: title, padKind: .decimalPad, valueText: $text)
                .frame(minHeight: 24)
                .padding(.horizontal, 13)
                .padding(.vertical, 12)
                .background(AppTheme.well)
                .clipShape(frameShape)
                .overlay(frameShape.stroke(AppTheme.rim, lineWidth: 1))
        }
    }
}

struct FolioWholeInput: View {
    let title: String
    @Binding var text: String

    var body: some View {
        let frameShape = RoundedRectangle(cornerRadius: 12, style: .continuous)

        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundColor(AppTheme.inkSecondary)
            FolioNumericFieldBridge(placeholderText: title, padKind: .numberPad, valueText: $text)
                .frame(minHeight: 24)
                .padding(.horizontal, 13)
                .padding(.vertical, 12)
                .background(AppTheme.well)
                .clipShape(frameShape)
                .overlay(frameShape.stroke(AppTheme.rim, lineWidth: 1))
        }
    }
}

struct FolioOptionPicker: View {
    let title: String
    let options: [String]
    @Binding var selection: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let containerShape = RoundedRectangle(cornerRadius: 13, style: .continuous)

        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundColor(AppTheme.inkSecondary)

            HStack(spacing: 4) {
                ForEach(options.indices, id: \.self) { idx in
                    let active = selection == idx
                    let segmentShape = RoundedRectangle(cornerRadius: 10, style: .continuous)

                    Button {
                        guard selection != idx else { return }
                        AppHaptics.lightTap()
                        if reduceMotion {
                            selection = idx
                        } else {
                            withAnimation(.easeInOut(duration: 0.16)) {
                                selection = idx
                            }
                        }
                    } label: {
                        Text(options[idx])
                            .font(.footnote.weight(active ? .bold : .medium))
                            .foregroundColor(active ? AppTheme.canvas : AppTheme.inkSecondary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.85)
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .padding(.horizontal, 6)
                            .background(
                                Group {
                                    if active {
                                        LinearGradient(
                                            colors: [AppTheme.orangeHi, AppTheme.orange],
                                            startPoint: .top,
                                            endPoint: .bottom
                                        )
                                    } else {
                                        Color.clear
                                    }
                                }
                            )
                            .clipShape(segmentShape)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(active ? .isSelected : [])
                }
            }
            .padding(4)
            .background(AppTheme.well)
            .clipShape(containerShape)
            .overlay(containerShape.stroke(AppTheme.rim, lineWidth: 1))
        }
    }
}

struct FolioActionButton: View {
    let title: String
    let action: () -> Void

    var body: some View {
        let buttonShape = RoundedRectangle(cornerRadius: 15, style: .continuous)

        Button {
            AppHaptics.mediumTap()
            action()
        } label: {
            Text(title)
                .font(.callout.weight(.bold))
                .foregroundColor(AppTheme.canvas)
                .frame(maxWidth: .infinity, minHeight: 50)
                .padding(.horizontal, 16)
                .background(
                    LinearGradient(
                        colors: [AppTheme.orangeHi, AppTheme.orange],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .clipShape(buttonShape)
                .overlay(
                    buttonShape.stroke(Color.white.opacity(0.24), lineWidth: 1)
                )
                .shadow(color: AppTheme.orange.opacity(0.28), radius: 12, x: 0, y: 6)
        }
        .buttonStyle(.plain)
    }
}

struct FolioOutlineButton: View {
    let title: String
    let action: () -> Void

    var body: some View {
        let buttonShape = RoundedRectangle(cornerRadius: 15, style: .continuous)

        Button {
            AppHaptics.lightTap()
            action()
        } label: {
            Text(title)
                .font(.callout.weight(.semibold))
                .foregroundColor(AppTheme.ink)
                .frame(maxWidth: .infinity, minHeight: 50)
                .padding(.horizontal, 16)
                .background(
                    LinearGradient(
                        colors: [AppTheme.surfaceHi, AppTheme.surfaceLo],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .clipShape(buttonShape)
                .overlay(buttonShape.stroke(AppTheme.rim, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }
}

struct BinderyLink<Destination: View>: View {
    let title: String
    let subtitle: String
    let symbol: String
    let destination: Destination

    var body: some View {
        let badgeShape = RoundedRectangle(cornerRadius: 11, style: .continuous)

        NavigationLink(destination: destination) {
            IndustrialCard(cornerRadius: 18, padding: 14) {
                HStack(spacing: 12) {
                    Image(systemName: symbol)
                        .font(.callout.weight(.semibold))
                        .foregroundColor(AppTheme.orangeHi)
                        .frame(width: 38, height: 38)
                        .background(AppTheme.well)
                        .clipShape(badgeShape)
                        .overlay(badgeShape.stroke(AppTheme.rim, lineWidth: 1))

                    VStack(alignment: .leading, spacing: 3) {
                        Text(title)
                            .font(.subheadline.weight(.semibold))
                            .foregroundColor(AppTheme.ink)
                        Text(subtitle)
                            .font(.footnote)
                            .foregroundColor(AppTheme.inkSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    Spacer(minLength: 8)

                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.semibold))
                        .foregroundColor(AppTheme.inkTertiary)
                }
            }
        }
        .isDetailLink(false)
        .buttonStyle(.plain)
    }
}

struct BenchManualSection: View {
    let heading: String
    let bodyText: String

    var body: some View {
        FolioCard {
            Text(heading)
                .font(.headline.weight(.bold))
                .foregroundColor(AppTheme.ink)
            Text(bodyText)
                .font(.subheadline)
                .foregroundColor(AppTheme.inkSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

struct BenchEmptyNotice: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.subheadline)
            .foregroundColor(AppTheme.inkSecondary)
            .fixedSize(horizontal: false, vertical: true)
    }
}

struct BenchFootnote: View {
    var body: some View {
        let noteShape = RoundedRectangle(cornerRadius: 14, style: .continuous)

        Text("QuobiZen sizes a sewn book from the sheet you fold. It does not cut paper, choose thread, or account for kettle-stitch swell.")
            .font(.footnote)
            .foregroundColor(AppTheme.inkTertiary)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(14)
            .background(AppTheme.well)
            .clipShape(noteShape)
            .overlay(noteShape.stroke(AppTheme.rim, lineWidth: 1))
    }
}
