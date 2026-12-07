import SwiftUI
import UIKit

enum AppKeyboard {
    static func dismiss() {
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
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
    static let ink = Color(red: 0.24, green: 0.18, blue: 0.12)
    static let inkSecondary = Color(red: 0.46, green: 0.36, blue: 0.26)
    static let card = Color(red: 0.99, green: 0.97, blue: 0.93)
    static let inset = Color(red: 0.94, green: 0.89, blue: 0.78)
    static let accent = Color(red: 0.55, green: 0.34, blue: 0.08)
    static let veil = Color(red: 0.98, green: 0.95, blue: 0.90).opacity(0.86)
    static let danger = Color(red: 0.62, green: 0.24, blue: 0.18)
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
                        Button(action: { dismiss() }) {
                            HStack(spacing: 4) {
                                Image(systemName: "chevron.backward")
                                Text("Back")
                            }
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(AppColor.accent)
                        }
                        .buttonStyle(PlainButtonStyle())
                    }
                    if let eyebrow = eyebrow {
                        Text(eyebrow)
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(AppColor.accent)
                    }
                    Text(title)
                        .font(.system(size: 30, weight: .bold))
                        .foregroundColor(AppColor.ink)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 8)

                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        Text(subtitle)
                            .font(.system(size: 15))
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
        Text(text).font(.system(size: 13, weight: .semibold)).foregroundColor(AppColor.inkSecondary)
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
                TextField("", text: $text).font(.system(size: 16)).foregroundColor(AppColor.ink)
            }
        }
    }
}

private struct DecimalDoneTextField: UIViewRepresentable {
    let accessibilityLabelText: String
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
        let done = UIBarButtonItem(title: "Done", style: .done, target: context.coordinator, action: #selector(Coordinator.doneTapped))
        done.tintColor = UIColor(AppColor.accent)
        toolbar.items = [spacer, done]
        field.inputAccessoryView = toolbar
        field.text = text
        return field
    }

    func updateUIView(_ uiView: UITextField, context: Context) {
        if uiView.text != text { uiView.text = text }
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
                        Button(action: { selection = option }) {
                            Text(name(option))
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundColor(selection == option ? Color.white : AppColor.ink)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .background(Capsule().fill(selection == option ? AppColor.accent : AppColor.inset))
                        }
                        .buttonStyle(PlainButtonStyle())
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
        Button(action: action) {
            Text(title)
                .font(.system(size: 16, weight: .semibold))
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
        Button(action: action) {
            Text(title)
                .font(.system(size: 15, weight: .semibold))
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
                .font(.system(size: 18, weight: .semibold))
                .foregroundColor(AppColor.accent)
                .frame(width: 36, height: 36)
                .background(Circle().fill(AppColor.inset))
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.system(size: 16, weight: .semibold)).foregroundColor(AppColor.ink)
                Text(detail).font(.system(size: 12)).foregroundColor(AppColor.inkSecondary).fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right").font(.system(size: 13, weight: .semibold)).foregroundColor(AppColor.inkSecondary)
        }
    }
}

struct AppLink<Destination: View, Label: View>: View {
    let destination: Destination
    let label: Label
    init(destination: Destination, @ViewBuilder label: () -> Label) {
        self.destination = destination
        self.label = label()
    }
    var body: some View {
        NavigationLink(destination: destination) { label.contentShape(Rectangle()) }
            .isDetailLink(false)
            .buttonStyle(PlainButtonStyle())
    }
}

struct EmptyHint: View {
    let text: String
    var body: some View {
        SoftCard {
            Text(text).font(.system(size: 15)).foregroundColor(AppColor.inkSecondary).fixedSize(horizontal: false, vertical: true).lineSpacing(3)
        }
    }
}

struct ManualBlock: View {
    let title: String
    let text: String
    var body: some View {
        SoftCard {
            VStack(alignment: .leading, spacing: 8) {
                Text(title).font(.system(size: 17, weight: .semibold)).foregroundColor(AppColor.ink)
                Text(text).font(.system(size: 15)).foregroundColor(AppColor.inkSecondary).fixedSize(horizontal: false, vertical: true).lineSpacing(4)
            }
        }
    }
}

struct LimitNote: View {
    var body: some View {
        Text("TrioGyalt prices nothing and does not know your mill. Nominal board feet and the softwood dress table are shop conventions, not a grade stamp.")
            .font(.system(size: 12))
            .foregroundColor(AppColor.inkSecondary)
            .fixedSize(horizontal: false, vertical: true)
            .lineSpacing(3)
    }
}
