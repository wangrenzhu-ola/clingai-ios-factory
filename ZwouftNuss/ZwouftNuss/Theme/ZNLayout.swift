import SwiftUI
import UIKit

extension View {
    /// Background behind content that respects the navigation bar (avoids push/pop layout jumps from ZStack + ignoresSafeArea).
    func znScreenChrome() -> some View {
        frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(ZNPageBackground())
    }
}

/// Hidden driver for toolbar “+” on iOS 15 (toolbar NavigationLink is flaky).
struct ZNHiddenNavigationLink<Destination: View>: View {
    let destination: Destination
    @Binding var isActive: Bool

    init(isActive: Binding<Bool>, @ViewBuilder destination: () -> Destination) {
        _isActive = isActive
        self.destination = destination()
    }

    var body: some View {
        NavigationLink(destination: destination, isActive: $isActive) {
            EmptyView()
        }
        .frame(width: 0, height: 0)
        .opacity(0)
        .accessibilityHidden(true)
    }
}

/// Vertically centers empty-state content inside the tab root (no GeometryReader — avoids TabView height collapse).
struct ZNEmptyScreen<Content: View>: View {
    private let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 40)
            content
            Spacer(minLength: 56)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.horizontal, 20)
    }
}

struct ZNEmptyState: View {
    let symbol: String
    let title: String
    let message: String

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: symbol)
                .font(.system(size: 44, weight: .light))
                .foregroundColor(ZNPalette.amberDeep)
                .padding(.bottom, 4)
            Text(title)
                .font(.title3.weight(.semibold))
                .foregroundColor(ZNPalette.ink)
            Text(message)
                .font(.subheadline)
                .foregroundColor(ZNPalette.inkMuted)
                .multilineTextAlignment(.center)
                .lineSpacing(4)
                .padding(.horizontal, 20)
        }
        .padding(.vertical, 16)
    }
}

struct ZNFormSection<Content: View>: View {
    let title: String
    private let content: Content

    init(_ title: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title.uppercased())
                .font(.caption.weight(.semibold))
                .foregroundColor(ZNPalette.inkMuted)
                .padding(.leading, 4)
            VStack(alignment: .leading, spacing: 12) {
                content
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(ZNPalette.card)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(ZNPalette.cardStroke, lineWidth: 1)
                    )
            )
        }
    }
}

struct ZNTextFieldRow: View {
    let placeholder: String
    @Binding var text: String
    var keyboard: UIKeyboardType = .default

    var body: some View {
        Group {
            if keyboard == .decimalPad || keyboard == .numberPad {
                ZNNumericDoneField(placeholder: placeholder, keyboard: keyboard, text: $text)
                    .frame(minHeight: 22)
            } else {
                TextField(placeholder, text: $text)
                    .keyboardType(keyboard)
                    .submitLabel(.done)
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(ZNPalette.fieldFill)
        )
        .foregroundColor(ZNPalette.ink)
    }
}

private struct ZNNumericDoneField: UIViewRepresentable {
    let placeholder: String
    let keyboard: UIKeyboardType
    @Binding var text: String

    final class Coordinator: NSObject, UITextFieldDelegate {
        @Binding var text: String
        init(text: Binding<String>) { _text = text }
        @objc func textDidChange(_ sender: UITextField) { text = sender.text ?? "" }
        @objc func doneTapped() {
            UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
        }
        func textFieldShouldReturn(_ textField: UITextField) -> Bool {
            textField.resignFirstResponder()
            return true
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator(text: $text) }

    func makeUIView(context: Context) -> UITextField {
        let field = UITextField(frame: .zero)
        field.keyboardType = keyboard
        field.placeholder = placeholder
        field.borderStyle = .none
        field.font = UIFont.preferredFont(forTextStyle: .body)
        field.adjustsFontForContentSizeCategory = true
        field.textColor = UIColor(ZNPalette.ink)
        field.tintColor = UIColor(ZNPalette.amberDeep)
        field.delegate = context.coordinator
        field.setContentHuggingPriority(.defaultLow, for: .horizontal)
        field.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        field.addTarget(context.coordinator, action: #selector(Coordinator.textDidChange(_:)), for: .editingChanged)
        let bar = UIToolbar()
        bar.sizeToFit()
        let space = UIBarButtonItem(barButtonSystemItem: .flexibleSpace, target: nil, action: nil)
        let done = UIBarButtonItem(title: "Done", style: .done, target: context.coordinator, action: #selector(Coordinator.doneTapped))
        done.tintColor = UIColor(ZNPalette.amberDeep)
        bar.items = [space, done]
        field.inputAccessoryView = bar
        field.text = text
        return field
    }

    func updateUIView(_ uiView: UITextField, context: Context) {
        if uiView.text != text { uiView.text = text }
    }
}

struct ZNNookLink<Destination: View>: View {
    let title: String
    let symbol: String
    private let destination: Destination

    init(_ title: String, symbol: String, @ViewBuilder destination: () -> Destination) {
        self.title = title
        self.symbol = symbol
        self.destination = destination()
    }

    var body: some View {
        NavigationLink(destination: destination) {
            HStack(spacing: 14) {
                Image(systemName: symbol)
                    .font(.body.weight(.semibold))
                    .foregroundColor(ZNPalette.amberDeep)
                    .frame(width: 32)
                Text(title)
                    .font(.body.weight(.medium))
                    .foregroundColor(ZNPalette.ink)
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundColor(ZNPalette.inkMuted)
            }
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(ZNPalette.card)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(ZNPalette.cardStroke, lineWidth: 1)
                    )
            )
        }
        .buttonStyle(.plain)
    }
}
