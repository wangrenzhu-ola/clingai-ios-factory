import SwiftUI
import UIKit

enum AppKeyboard {
    static func dismiss() {
        UIApplication.shared.sendAction(
            #selector(UIResponder.resignFirstResponder),
            to: nil,
            from: nil,
            for: nil
        )
    }
}

extension View {
    @ViewBuilder
    func appHiddenNavigationBar() -> some View {
        if #available(iOS 16.0, *) {
            self.toolbar(.hidden, for: .navigationBar)
        } else {
            self.navigationBarHidden(true)
        }
    }

    @ViewBuilder
    func appScrollDismissesKeyboard() -> some View {
        if #available(iOS 16.0, *) {
            self.scrollDismissesKeyboard(.interactively)
        } else {
            self
        }
    }
}

enum AppTheme {
    static let ink = Color(red: 0.15, green: 0.16, blue: 0.22)
    static let accent = Color(red: 0.29, green: 0.33, blue: 0.58)
    static let card = Color(red: 0.98, green: 0.97, blue: 0.95)
    static let inset = Color(red: 0.91, green: 0.90, blue: 0.86)
    static let veil = Color(red: 0.96, green: 0.95, blue: 0.92).opacity(0.88)
}

enum AppHaptics {
    static func lightTap() {
        let generator = UIImpactFeedbackGenerator(style: .light)
        generator.impactOccurred()
    }

    static func mediumTap() {
        let generator = UIImpactFeedbackGenerator(style: .medium)
        generator.impactOccurred()
    }

    static func success() {
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.success)
    }

    static func warning() {
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.warning)
    }
}

struct PaperBackground: View {
    var body: some View {
        Image("bgImg")
            .resizable()
            .scaledToFill()
            .ignoresSafeArea()
    }
}

struct PageScaffold<Content: View>: View {
    let title: String
    let showsBack: Bool
    @ViewBuilder var content: () -> Content
    @Environment(\.presentationMode) private var presentationMode
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
                HStack {
                    if showsBack {
                        Button(action: {
                            AppHaptics.lightTap()
                            presentationMode.wrappedValue.dismiss()
                        }) {
                            Image(systemName: "chevron.left")
                                .font(.body.weight(.semibold))
                                .foregroundColor(AppTheme.accent)
                                .frame(width: 44, height: 44)
                                .background(AppTheme.card)
                                .clipShape(Circle())
                        }
                        .accessibilityLabel("Back")
                        .accessibilityHint("Returns to the previous screen")
                    }
                    Spacer()
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        Text("QuobiZen")
                            .font(.subheadline.weight(.semibold))
                            .foregroundColor(AppTheme.accent)
                        Text(title)
                            .font(.largeTitle.weight(.bold))
                            .foregroundColor(AppTheme.ink)
                        content()
                    }
                    .frame(maxWidth: horizontalSizeClass == .regular ? 720 : .infinity, alignment: .leading)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.horizontal, 20)
                    .padding(.bottom, 28)
                }
                .appScrollDismissesKeyboard()
        }
        .background(
            ZStack {
                PaperBackground()
                AppTheme.veil
            }
            .ignoresSafeArea()
        )
        .appHiddenNavigationBar()
    }
}

struct SoftCard<Content: View>: View {
    @ViewBuilder var content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(AppTheme.card)
        .cornerRadius(16)
    }
}

struct SoftTextField: View {
    let title: String
    @Binding var text: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.subheadline)
                .foregroundColor(AppTheme.ink.opacity(0.72))
            TextField(title, text: $text)
                .foregroundColor(AppTheme.ink)
                .padding(12)
                .background(AppTheme.inset)
                .cornerRadius(12)
        }
    }
}

private struct NumericDoneField: UIViewRepresentable {
    let placeholder: String
    let keyboardType: UIKeyboardType
    @Binding var text: String

    final class Coordinator: NSObject, UITextFieldDelegate {
        @Binding var text: String
        init(text: Binding<String>) { _text = text }
        @objc func textDidChange(_ sender: UITextField) { text = sender.text ?? "" }
        @objc func doneTapped() { AppKeyboard.dismiss() }
        func textFieldShouldReturn(_ textField: UITextField) -> Bool {
            textField.resignFirstResponder()
            return true
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator(text: $text) }

    func makeUIView(context: Context) -> UITextField {
        let field = UITextField(frame: .zero)
        field.keyboardType = keyboardType
        field.placeholder = placeholder
        field.borderStyle = .none
        field.font = UIFont.preferredFont(forTextStyle: .body)
        field.adjustsFontForContentSizeCategory = true
        field.textColor = UIColor(AppTheme.ink)
        field.tintColor = UIColor(AppTheme.accent)
        field.accessibilityLabel = placeholder
        field.delegate = context.coordinator
        field.setContentHuggingPriority(.defaultLow, for: .horizontal)
        field.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        field.addTarget(context.coordinator, action: #selector(Coordinator.textDidChange(_:)), for: .editingChanged)
        let toolbar = UIToolbar()
        toolbar.sizeToFit()
        let spacer = UIBarButtonItem(barButtonSystemItem: .flexibleSpace, target: nil, action: nil)
        let done = UIBarButtonItem(title: "Done", style: .done, target: context.coordinator, action: #selector(Coordinator.doneTapped))
        done.tintColor = UIColor(AppTheme.accent)
        toolbar.items = [spacer, done]
        field.inputAccessoryView = toolbar
        field.text = text
        return field
    }

    func updateUIView(_ uiView: UITextField, context: Context) {
        if uiView.text != text { uiView.text = text }
        uiView.accessibilityLabel = placeholder
    }
}

struct SoftDecimalField: View {
    let title: String
    @Binding var text: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.subheadline)
                .foregroundColor(AppTheme.ink.opacity(0.72))
            NumericDoneField(placeholder: title, keyboardType: .decimalPad, text: $text)
                .frame(minHeight: 24)
                .padding(12)
                .background(AppTheme.inset)
                .cornerRadius(12)
        }
    }
}

struct SoftWholeField: View {
    let title: String
    @Binding var text: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.subheadline)
                .foregroundColor(AppTheme.ink.opacity(0.72))
            NumericDoneField(placeholder: title, keyboardType: .numberPad, text: $text)
                .frame(minHeight: 24)
                .padding(12)
                .background(AppTheme.inset)
                .cornerRadius(12)
        }
    }
}

struct SoftChoice: View {
    let title: String
    let options: [String]
    @Binding var selection: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.subheadline)
                .foregroundColor(AppTheme.ink.opacity(0.72))
            Picker(title, selection: $selection) {
                ForEach(options.indices, id: \.self) { index in
                    Text(options[index]).tag(index)
                }
            }
            .pickerStyle(SegmentedPickerStyle())
        }
    }
}

struct SoftButton: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: {
            AppHaptics.mediumTap()
            action()
        }) {
            Text(title)
                .font(.body.weight(.semibold))
                .foregroundColor(Color.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(AppTheme.accent)
                .cornerRadius(14)
        }
    }
}

struct QuietButton: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: {
            AppHaptics.lightTap()
            action()
        }) {
            Text(title)
                .font(.body.weight(.semibold))
                .foregroundColor(AppTheme.accent)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(AppTheme.card)
                .cornerRadius(14)
        }
    }
}

struct AppLink<Destination: View>: View {
    let title: String
    let subtitle: String
    let symbol: String
    let destination: Destination

    var body: some View {
        NavigationLink(destination: destination) {
            HStack(spacing: 12) {
                Image(systemName: symbol)
                    .foregroundColor(AppTheme.accent)
                    .frame(width: 36, height: 36)
                    .background(AppTheme.inset)
                    .clipShape(Circle())
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.body.weight(.semibold))
                        .foregroundColor(AppTheme.ink)
                    Text(subtitle)
                        .font(.footnote)
                        .foregroundColor(AppTheme.ink.opacity(0.68))
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .foregroundColor(AppTheme.ink.opacity(0.4))
            }
            .padding(14)
            .background(AppTheme.card)
            .cornerRadius(16)
        }
        .isDetailLink(false)
    }
}

struct ManualBlock: View {
    let heading: String
    let bodyText: String

    var body: some View {
        SoftCard {
            Text(heading)
                .font(.headline)
                .foregroundColor(AppTheme.ink)
            Text(bodyText)
                .font(.body)
                .foregroundColor(AppTheme.ink.opacity(0.82))
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

struct EmptyHint: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.body)
            .foregroundColor(AppTheme.ink.opacity(0.72))
            .fixedSize(horizontal: false, vertical: true)
    }
}

struct LimitNote: View {
    var body: some View {
        Text("QuobiZen sizes a sewn book from the sheet you fold. It does not cut paper, choose thread, or account for kettle-stitch swell.")
            .font(.footnote)
            .foregroundColor(AppTheme.ink.opacity(0.68))
            .fixedSize(horizontal: false, vertical: true)
    }
}
