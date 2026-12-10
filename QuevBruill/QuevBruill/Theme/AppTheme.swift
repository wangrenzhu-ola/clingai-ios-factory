import SwiftUI
import UIKit

enum QBKeyboard {
    static func dismiss() {
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }
}

extension View {
    @ViewBuilder
    func qbHideNavBar() -> some View {
        if #available(iOS 16.0, *) {
            toolbar(.hidden, for: .navigationBar)
        } else {
            navigationBarHidden(true)
        }
    }

    @ViewBuilder
    func qbInteractiveKeyboardDismiss() -> some View {
        if #available(iOS 16.0, *) {
            scrollDismissesKeyboard(.interactively)
        } else {
            self
        }
    }
}

enum QBPalette {
    private static func swatch(_ r: Double, _ g: Double, _ b: Double, alpha: Double = 1.0) -> Color {
        Color(.sRGB, red: r, green: g, blue: b, opacity: alpha)
    }

    static let ink = swatch(0.14, 0.18, 0.16)
    static let inkSecondary = swatch(0.34, 0.40, 0.36)
    static let card = swatch(0.96, 0.98, 0.95)
    static let inset = swatch(0.88, 0.93, 0.88)
    static let accent = swatch(0.16, 0.40, 0.30)
    static let veil = swatch(0.94, 0.97, 0.94, alpha: 0.86)
    static let danger = swatch(0.62, 0.24, 0.20)
}

struct QBPaperCanvas: View {
    var body: some View {
        GeometryReader { geo in
            Image("bgImg")
                .resizable()
                .scaledToFill()
                .frame(width: geo.size.width, height: geo.size.height)
                .overlay(QBPalette.veil)
                .clipped()
        }
        .ignoresSafeArea()
    }
}

struct QBPageScaffold<BodyContent: View>: View {
    let eyebrow: String?
    let title: String
    let subtitle: String
    var showsBack: Bool
    let bodyContent: BodyContent
    @Environment(\.dismiss) private var closeScreen

    init(
        eyebrow: String? = nil,
        title: String,
        subtitle: String,
        showsBack: Bool = true,
        @ViewBuilder content: () -> BodyContent
    ) {
        self.eyebrow = eyebrow
        self.title = title
        self.subtitle = subtitle
        self.showsBack = showsBack
        self.bodyContent = content()
    }

    var body: some View {
        ZStack {
            QBPaperCanvas()
            VStack(spacing: 0) {
                headerRegion
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        Text(subtitle)
                            .font(.system(size: 15))
                            .foregroundColor(QBPalette.inkSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                            .lineSpacing(3)
                        bodyContent
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 28)
                }
                .qbInteractiveKeyboardDismiss()
            }
        }
        .qbHideNavBar()
    }

    private var headerRegion: some View {
        VStack(alignment: .leading, spacing: 8) {
            if showsBack {
                Button {
                    closeScreen()
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "chevron.backward")
                        Text("Back")
                    }
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(QBPalette.accent)
                }
                .buttonStyle(.plain)
            }
            if let badge = eyebrow {
                Text(badge)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(QBPalette.accent)
            }
            Text(title)
                .font(.system(size: 30, weight: .bold))
                .foregroundColor(QBPalette.ink)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 20)
        .padding(.top, 8)
        .padding(.bottom, 8)
    }
}

struct QBSoftCard<Inner: View>: View {
    let inner: Inner

    init(@ViewBuilder content: () -> Inner) {
        self.inner = content()
    }

    var body: some View {
        inner
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(QBPalette.card)
                    .shadow(color: Color.black.opacity(0.05), radius: 8, x: 0, y: 4)
            )
    }
}

struct QBFieldCaption: View {
    let labelText: String

    var body: some View {
        Text(labelText)
            .font(.system(size: 13, weight: .semibold))
            .foregroundColor(QBPalette.inkSecondary)
    }
}

struct QBInsetWell<Inner: View>: View {
    let inner: Inner

    init(@ViewBuilder content: () -> Inner) {
        self.inner = content()
    }

    var body: some View {
        inner
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(QBPalette.inset)
            )
    }
}

struct QBTextInput: View {
    let title: String
    @Binding var text: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            QBFieldCaption(labelText: title)
            QBInsetWell {
                TextField("", text: $text)
                    .font(.system(size: 16))
                    .foregroundColor(QBPalette.ink)
            }
        }
    }
}

private struct QBDecimalKeyboardField: UIViewRepresentable {
    let spokenLabel: String
    @Binding var valueText: String

    final class QBDecimalDelegate: NSObject, UITextFieldDelegate {
        @Binding var boundValue: String

        init(boundValue: Binding<String>) {
            _boundValue = boundValue
        }

        @objc func handleTextEdit(_ control: UITextField) {
            boundValue = control.text ?? ""
        }

        @objc func handleToolbarDone() {
            QBKeyboard.dismiss()
        }

        func textFieldShouldReturn(_ textField: UITextField) -> Bool {
            textField.resignFirstResponder()
            return true
        }
    }

    func makeCoordinator() -> QBDecimalDelegate {
        QBDecimalDelegate(boundValue: $valueText)
    }

    func makeUIView(context: Context) -> UITextField {
        let inputBox = UITextField(frame: .zero)
        inputBox.keyboardType = .decimalPad
        inputBox.borderStyle = .none
        inputBox.font = UIFont.preferredFont(forTextStyle: .body)
        inputBox.adjustsFontForContentSizeCategory = true
        inputBox.textColor = UIColor(QBPalette.ink)
        inputBox.tintColor = UIColor(QBPalette.accent)
        inputBox.accessibilityLabel = spokenLabel
        inputBox.delegate = context.coordinator
        inputBox.setContentHuggingPriority(.defaultLow, for: .horizontal)
        inputBox.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        inputBox.addTarget(
            context.coordinator,
            action: #selector(QBDecimalDelegate.handleTextEdit(_:)),
            for: .editingChanged
        )
        inputBox.inputAccessoryView = buildAccessoryBar(target: context.coordinator)
        inputBox.text = valueText
        return inputBox
    }

    func updateUIView(_ uiView: UITextField, context: Context) {
        if uiView.text != valueText {
            uiView.text = valueText
        }
        uiView.accessibilityLabel = spokenLabel
    }

    private func buildAccessoryBar(target: QBDecimalDelegate) -> UIToolbar {
        let bar = UIToolbar()
        bar.sizeToFit()
        let flex = UIBarButtonItem(barButtonSystemItem: .flexibleSpace, target: nil, action: nil)
        let finishBtn = UIBarButtonItem(
            title: "Done",
            style: .done,
            target: target,
            action: #selector(QBDecimalDelegate.handleToolbarDone)
        )
        finishBtn.tintColor = UIColor(QBPalette.accent)
        bar.items = [flex, finishBtn]
        return bar
    }
}

struct QBDecimalInput: View {
    let title: String
    @Binding var text: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            QBFieldCaption(labelText: title)
            QBInsetWell {
                QBDecimalKeyboardField(spokenLabel: title, valueText: $text)
                    .frame(minHeight: 24)
            }
        }
    }
}

struct QBChoiceRow<OptionValue: Hashable>: View {
    let title: String
    @Binding var selection: OptionValue
    let options: [OptionValue]
    let name: (OptionValue) -> String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            QBFieldCaption(labelText: title)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(options, id: \.self) { choice in
                        let picked = selection == choice
                        Button {
                            selection = choice
                        } label: {
                            Text(name(choice))
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundColor(picked ? .white : QBPalette.ink)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .background(
                                    Capsule().fill(picked ? QBPalette.accent : QBPalette.inset)
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }
}

struct QBSoftButton: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(QBPalette.accent)
                )
        }
        .buttonStyle(.plain)
    }
}

struct QBQuietButton: View {
    let title: String
    var danger: Bool = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 15, weight: .semibold))
                .foregroundColor(danger ? QBPalette.danger : QBPalette.ink)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(QBPalette.card)
                )
        }
        .buttonStyle(.plain)
    }
}

struct QBLinkLabel: View {
    let title: String
    let detail: String
    let symbol: String

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: symbol)
                .font(.system(size: 18, weight: .semibold))
                .foregroundColor(QBPalette.accent)
                .frame(width: 36, height: 36)
                .background(Circle().fill(QBPalette.inset))
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(QBPalette.ink)
                Text(detail)
                    .font(.system(size: 12))
                    .foregroundColor(QBPalette.inkSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right")
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(QBPalette.inkSecondary)
        }
    }
}

struct QBNavLink<Target: View, RowLabel: View>: View {
    let destination: Target
    let rowLabel: RowLabel

    init(destination: Target, @ViewBuilder label: () -> RowLabel) {
        self.destination = destination
        self.rowLabel = label()
    }

    var body: some View {
        NavigationLink(destination: destination) {
            rowLabel.contentShape(Rectangle())
        }
        .isDetailLink(false)
        .buttonStyle(.plain)
    }
}

struct QBEmptyHint: View {
    let text: String

    var body: some View {
        QBSoftCard {
            Text(text)
                .font(.system(size: 15))
                .foregroundColor(QBPalette.inkSecondary)
                .fixedSize(horizontal: false, vertical: true)
                .lineSpacing(3)
        }
    }
}

struct QBManualCard: View {
    let title: String
    let text: String

    var body: some View {
        QBSoftCard {
            VStack(alignment: .leading, spacing: 8) {
                Text(title)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundColor(QBPalette.ink)
                Text(text)
                    .font(.system(size: 15))
                    .foregroundColor(QBPalette.inkSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .lineSpacing(4)
            }
        }
    }
}

struct QBLimitNote: View {
    var body: some View {
        Text("Chart timing stays formula-based without clicks or audio tracking; Studio Acoustic Monitor reads local room dBFS only.")
            .font(.system(size: 12))
            .foregroundColor(QBPalette.inkSecondary)
            .fixedSize(horizontal: false, vertical: true)
            .lineSpacing(3)
    }
}
