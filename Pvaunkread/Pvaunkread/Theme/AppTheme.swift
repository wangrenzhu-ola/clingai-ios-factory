import SwiftUI
import UIKit

enum AppHaptics {
    static func lightTap() {
        let generator = UIImpactFeedbackGenerator(style: .light)
        generator.prepare()
        generator.impactOccurred()
    }
}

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

enum AppColor {
    static let ink = Color(red: 0.24, green: 0.16, blue: 0.18)
    static let inkSecondary = Color(red: 0.46, green: 0.34, blue: 0.36)
    static let card = Color(red: 0.99, green: 0.96, blue: 0.95)
    static let inset = Color(red: 0.94, green: 0.88, blue: 0.87)
    static let accent = Color(red: 0.48, green: 0.24, blue: 0.32)
    static let veil = Color(red: 0.98, green: 0.94, blue: 0.93).opacity(0.86)
    static let danger = Color(red: 0.62, green: 0.22, blue: 0.20)
}

struct PaperBackground: View {
    var body: some View {
        GeometryReader { proxy in
            Image("bgImg")
                .resizable()
                .scaledToFill()
                .frame(width: proxy.size.width, height: proxy.size.height)
                .overlay(AppColor.veil)
                .clipped()
                .accessibilityHidden(true)
        }
        .ignoresSafeArea()
    }
}

struct PageScaffold<Content: View>: View {
    let eyebrow: String?
    let title: String
    let subtitle: String
    var showsBack: Bool
    let content: Content
    @Environment(\.dismiss) private var dismiss

    init(eyebrow: String? = nil, title: String, subtitle: String, showsBack: Bool = true, @ViewBuilder content: () -> Content) {
        self.eyebrow = eyebrow
        self.title = title
        self.subtitle = subtitle
        self.showsBack = showsBack
        self.content = content()
    }

    var body: some View {
        ZStack {
            PaperBackground()
            VStack(spacing: 0) {
                VStack(alignment: .leading, spacing: 8) {
                    if showsBack {
                        Button(action: {
                            AppHaptics.lightTap()
                            dismiss()
                        }) {
                            HStack(spacing: 4) {
                                Image(systemName: "chevron.backward")
                                    .accessibilityHidden(true)
                                Text("Back")
                            }
                            .font(.callout.weight(.semibold))
                            .foregroundColor(AppColor.accent)
                        }
                        .buttonStyle(PlainButtonStyle())
                        .accessibilityLabel("Back")
                        .accessibilityHint("Returns to the previous screen")
                    }
                    if let eyebrow = eyebrow {
                        Text(eyebrow)
                            .font(.caption.weight(.semibold))
                            .foregroundColor(AppColor.accent)
                    }
                    Text(title)
                        .font(.title.bold())
                        .foregroundColor(AppColor.ink)
                        .accessibilityAddTraits(.isHeader)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 8)

                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        Text(subtitle)
                            .font(.subheadline)
                            .foregroundColor(AppColor.inkSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                            .lineSpacing(3)
                        content
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 28)
                }
                .appScrollDismissesKeyboard()
            }
        }
        .appHiddenNavigationBar()
    }
}

struct SoftCard<Content: View>: View {
    let content: Content
    init(@ViewBuilder content: () -> Content) { self.content = content() }
    var body: some View {
        content
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(AppColor.card)
                    .shadow(color: Color.black.opacity(0.05), radius: 8, x: 0, y: 4)
            )
    }
}

struct FieldLabel: View {
    let text: String
    var body: some View {
        Text(text).font(.footnote.weight(.semibold)).foregroundColor(AppColor.inkSecondary)
    }
}

struct InsetSlot<Content: View>: View {
    let content: Content
    init(@ViewBuilder content: () -> Content) { self.content = content() }
    var body: some View {
        content
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(AppColor.inset))
    }
}

struct SoftTextField: View {
    let title: String
    @Binding var text: String
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            FieldLabel(text: title)
            InsetSlot {
                TextField("", text: $text)
                    .submitLabel(.done)
                    .font(.body)
                    .foregroundColor(AppColor.ink)
                    .accessibilityLabel(title)
            }
        }
    }
}

private struct DecimalDoneTextField: UIViewRepresentable {
    let accessibilityLabelText: String
    @Binding var text: String

    final class Coordinator: NSObject, UITextFieldDelegate {
        @Binding var text: String

        init(text: Binding<String>) {
            _text = text
        }

        @objc func textDidChange(_ sender: UITextField) {
            text = sender.text ?? ""
        }

        @objc func doneTapped() {
            AppKeyboard.dismiss()
        }

        func textFieldShouldReturn(_ textField: UITextField) -> Bool {
            textField.resignFirstResponder()
            return true
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(text: $text)
    }

    func makeUIView(context: Context) -> UITextField {
        let field = UITextField(frame: .zero)
        field.keyboardType = .decimalPad
        field.borderStyle = .none
        field.font = UIFont.preferredFont(forTextStyle: .body)
        field.adjustsFontForContentSizeCategory = true
        field.textColor = UIColor(AppColor.ink)
        field.tintColor = UIColor(AppColor.accent)
        field.accessibilityLabel = accessibilityLabelText
        field.delegate = context.coordinator
        field.setContentHuggingPriority(.defaultLow, for: .horizontal)
        field.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        field.addTarget(context.coordinator, action: #selector(Coordinator.textDidChange(_:)), for: .editingChanged)

        let toolbar = UIToolbar()
        toolbar.sizeToFit()
        let spacer = UIBarButtonItem(barButtonSystemItem: .flexibleSpace, target: nil, action: nil)
        let done = UIBarButtonItem(
            title: "Done",
            style: .done,
            target: context.coordinator,
            action: #selector(Coordinator.doneTapped)
        )
        done.tintColor = UIColor(AppColor.accent)
        toolbar.items = [spacer, done]
        field.inputAccessoryView = toolbar

        field.text = text
        return field
    }

    func updateUIView(_ uiView: UITextField, context: Context) {
        if uiView.text != text {
            uiView.text = text
        }
        uiView.accessibilityLabel = accessibilityLabelText
    }
}

struct SoftDecimalField: View {
    let title: String
    @Binding var text: String
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            FieldLabel(text: title)
            InsetSlot {
                DecimalDoneTextField(accessibilityLabelText: title, text: $text)
                    .frame(minHeight: 24)
            }
        }
    }
}

struct SoftChoice<Selection: Hashable>: View {
    let title: String
    @Binding var selection: Selection
    let options: [Selection]
    let name: (Selection) -> String
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            FieldLabel(text: title)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(options, id: \.self) { option in
                        Button(action: {
                            AppHaptics.lightTap()
                            selection = option
                        }) {
                            Text(name(option))
                                .font(.subheadline.weight(.semibold))
                                .foregroundColor(selection == option ? Color.white : AppColor.ink)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .background(Capsule().fill(selection == option ? AppColor.accent : AppColor.inset))
                        }
                        .buttonStyle(PlainButtonStyle())
                        .accessibilityAddTraits(selection == option ? .isSelected : [])
                    }
                }
            }
        }
    }
}

struct SoftButton: View {
    let title: String
    let action: () -> Void
    var body: some View {
        Button(action: {
            AppHaptics.lightTap()
            action()
        }) {
            Text(title)
                .font(.callout.weight(.semibold))
                .foregroundColor(Color.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(AppColor.accent))
        }
        .buttonStyle(PlainButtonStyle())
    }
}

struct QuietButton: View {
    let title: String
    var danger: Bool = false
    let action: () -> Void
    var body: some View {
        Button(action: {
            AppHaptics.lightTap()
            action()
        }) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundColor(danger ? AppColor.danger : AppColor.ink)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(AppColor.card))
        }
        .buttonStyle(PlainButtonStyle())
    }
}

struct SoftLinkLabel: View {
    let title: String
    let detail: String
    let symbol: String
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: symbol)
                .font(.headline)
                .foregroundColor(AppColor.accent)
                .frame(width: 36, height: 36)
                .background(Circle().fill(AppColor.inset))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.callout.weight(.semibold)).foregroundColor(AppColor.ink)
                Text(detail).font(.caption).foregroundColor(AppColor.inkSecondary).fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right")
                .font(.footnote.weight(.semibold))
                .foregroundColor(AppColor.inkSecondary)
                .accessibilityHidden(true)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(title), \(detail)")
        .accessibilityHint("Opens \(title)")
    }
}

struct AppLink<Destination: View, Label: View>: View {
    let destination: Destination
    let label: Label
    init(destination: Destination, @ViewBuilder label: () -> Label) {
        self.destination = destination
        self.label = label()
    }
    @ViewBuilder
    var body: some View {
        if #available(iOS 16.0, *) {
            NavigationLink(destination: destination) { label.contentShape(Rectangle()) }
                .buttonStyle(PlainButtonStyle())
        } else {
            NavigationLink(destination: destination) { label.contentShape(Rectangle()) }
                .isDetailLink(false)
                .buttonStyle(PlainButtonStyle())
        }
    }
}

struct EmptyHint: View {
    let text: String
    var body: some View {
        SoftCard {
            Text(text).font(.subheadline).foregroundColor(AppColor.inkSecondary).fixedSize(horizontal: false, vertical: true).lineSpacing(3)
        }
    }
}

struct ManualBlock: View {
    let title: String
    let text: String
    var body: some View {
        SoftCard {
            VStack(alignment: .leading, spacing: 8) {
                Text(title).font(.headline).foregroundColor(AppColor.ink)
                Text(text).font(.subheadline).foregroundColor(AppColor.inkSecondary).fixedSize(horizontal: false, vertical: true).lineSpacing(4)
            }
        }
    }
}

struct LimitNote: View {
    var body: some View {
        Text("Pvaunkread uses one shrinkage percent for the whole piece. It does not fire a kiln or know your clay body.")
            .font(.caption)
            .foregroundColor(AppColor.inkSecondary)
            .fixedSize(horizontal: false, vertical: true)
            .lineSpacing(3)
    }
}
