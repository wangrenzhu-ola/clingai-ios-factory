import SwiftUI

struct QuobiZenAILogo: View {
    enum Size {
        case compact
        case regular

        var frameDimension: CGFloat {
            switch self {
            case .compact: return 28
            case .regular: return 42
            }
        }

        var cornerRadius: CGFloat {
            switch self {
            case .compact: return 8
            case .regular: return 12
            }
        }
    }

    let size: Size
    let showsTag: Bool

    init(size: Size = .regular, showsTag: Bool = true) {
        self.size = size
        self.showsTag = showsTag
    }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: size.cornerRadius, style: .continuous)
        let dim = size.frameDimension

        ZStack {
            LinearGradient(
                colors: [
                    AppTheme.surfaceHi,
                    AppTheme.well
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            RadialGradient(
                colors: [
                    AppTheme.orange.opacity(0.32),
                    AppTheme.cobalt.opacity(0.14),
                    Color.clear
                ],
                center: .topLeading,
                startRadius: 2,
                endRadius: dim * 0.95
            )

            FoldedSpineMark()
                .stroke(
                    LinearGradient(
                        colors: [AppTheme.ink, AppTheme.cobalt.opacity(0.9)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    style: StrokeStyle(lineWidth: size == .compact ? 1.5 : 2.0, lineCap: .round, lineJoin: .round)
                )
                .padding(size == .compact ? 6.5 : 9.5)
                .offset(x: size == .compact ? -1.5 : -2, y: size == .compact ? 1 : 1.5)

            Image(systemName: "sparkles")
                .font(size == .compact ? .caption2.weight(.bold) : .footnote.weight(.bold))
                .foregroundColor(AppTheme.orangeHi)
                .shadow(color: AppTheme.orange.opacity(0.7), radius: 3, x: 0, y: 0)
                .offset(x: size == .compact ? 5.5 : 8.5, y: size == .compact ? -5.5 : -8.5)

            if showsTag {
                Text("AI")
                    .font(.caption2.weight(.black))
                    .minimumScaleFactor(0.45)
                    .lineLimit(1)
                    .foregroundColor(AppTheme.canvas)
                    .padding(.horizontal, size == .compact ? 2.5 : 4)
                    .padding(.vertical, size == .compact ? 0.5 : 1)
                    .background(
                        Capsule()
                            .fill(
                                LinearGradient(
                                    colors: [AppTheme.orangeHi, AppTheme.orange],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                    )
                    .overlay(
                        Capsule()
                            .stroke(AppTheme.well, lineWidth: size == .compact ? 0.75 : 1)
                    )
                    .scaleEffect(size == .compact ? 0.72 : 1.0, anchor: .bottomTrailing)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                    .offset(x: size == .compact ? 1 : 2, y: size == .compact ? 1 : 2)
            }
        }
        .frame(width: dim, height: dim)
        .clipShape(shape)
        .overlay(
            shape.stroke(
                LinearGradient(
                    colors: [AppTheme.orangeHi.opacity(0.85), AppTheme.orange.opacity(0.55), AppTheme.cobalt.opacity(0.75)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ),
                lineWidth: size == .compact ? 1.1 : 1.4
            )
        )
        .shadow(color: AppTheme.orange.opacity(0.24), radius: size == .compact ? 4 : 8, x: 0, y: 2)
        .accessibilityHidden(true)
    }
}

private struct FoldedSpineMark: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let midX = rect.midX
        let topY = rect.minY + rect.height * 0.14
        let botY = rect.maxY - rect.height * 0.12
        let shoulderY = rect.minY + rect.height * 0.24

        // Spine center line
        path.move(to: CGPoint(x: midX, y: topY))
        path.addLine(to: CGPoint(x: midX, y: botY))

        // Left signature leaf
        path.move(to: CGPoint(x: midX, y: topY))
        path.addLine(to: CGPoint(x: rect.minX + rect.width * 0.1, y: shoulderY))
        path.addLine(to: CGPoint(x: rect.minX + rect.width * 0.1, y: botY - rect.height * 0.08))
        path.addLine(to: CGPoint(x: midX, y: botY))

        // Right signature leaf
        path.move(to: CGPoint(x: midX, y: topY))
        path.addLine(to: CGPoint(x: rect.maxX - rect.width * 0.1, y: shoulderY))
        path.addLine(to: CGPoint(x: rect.maxX - rect.width * 0.1, y: botY - rect.height * 0.08))
        path.addLine(to: CGPoint(x: midX, y: botY))

        return path
    }
}

struct QuobiZenAIGeneratedBadge: View {
    let isAIGenerated: Bool
    let modelName: String

    private var cleanModelName: String {
        modelName.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        if isAIGenerated {
            HStack(spacing: 6) {
                QuobiZenAILogo(size: .compact)
                    .scaleEffect(0.76)
                    .frame(width: 22, height: 22)

                Text("AI-Generated")
                    .font(.caption.weight(.bold))
                    .foregroundColor(AppTheme.ink)
                    .lineLimit(1)

                if !cleanModelName.isEmpty {
                    Text("· \(cleanModelName)")
                        .font(.caption2.weight(.medium))
                        .foregroundColor(AppTheme.orangeHi)
                        .lineLimit(1)
                        .truncationMode(.tail)
                }
            }
            .padding(.leading, 5)
            .padding(.trailing, 10)
            .padding(.vertical, 4)
            .background(
                Capsule()
                    .fill(
                        LinearGradient(
                            colors: [AppTheme.orange.opacity(0.28), AppTheme.well],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
            )
            .overlay(
                Capsule()
                    .stroke(
                        LinearGradient(
                            colors: [AppTheme.orangeHi.opacity(0.8), AppTheme.orange.opacity(0.45)],
                            startPoint: .leading,
                            endPoint: .trailing
                        ),
                        lineWidth: 1
                    )
            )
            .accessibilityElement(children: .combine)
            .accessibilityLabel(cleanModelName.isEmpty ? "AI-Generated" : "AI-Generated by \(cleanModelName)")
        } else {
            HStack(spacing: 6) {
                Image(systemName: "checklist")
                    .font(.caption2.weight(.bold))
                    .foregroundColor(AppTheme.cobalt)
                    .accessibilityHidden(true)

                Text("Local Rule Check")
                    .font(.caption.weight(.semibold))
                    .foregroundColor(AppTheme.cobalt)
                    .lineLimit(1)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(
                Capsule()
                    .fill(AppTheme.cobalt.opacity(0.14))
            )
            .overlay(
                Capsule()
                    .stroke(AppTheme.cobalt.opacity(0.45), lineWidth: 1)
            )
            .accessibilityElement(children: .combine)
            .accessibilityLabel("Local Rule Check")
        }
    }
}

struct QuobiZenAIQuotaPill: View {
    let remaining: Int
    let limit: Int

    private var isExhausted: Bool {
        remaining <= 0
    }

    private var statusColor: Color {
        if isExhausted {
            return Color(red: 1.0, green: 0.45, blue: 0.42)
        }
        return remaining <= 5 ? AppTheme.yellow : AppTheme.signalGreen
    }

    private var labelText: String {
        if isExhausted {
            return "0/\(limit) · Resets tomorrow"
        }
        return "\(remaining)/\(limit) left today"
    }

    var body: some View {
        HStack(spacing: 5) {
            Circle()
                .fill(statusColor)
                .frame(width: 6, height: 6)
                .accessibilityHidden(true)

            Text(labelText)
                .font(.caption2.weight(.semibold).monospacedDigit())
                .foregroundColor(isExhausted ? statusColor : AppTheme.inkSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.85)
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 5)
        .background(
            Capsule()
                .fill(isExhausted ? statusColor.opacity(0.16) : AppTheme.well)
        )
        .overlay(
            Capsule()
                .stroke(isExhausted ? statusColor.opacity(0.55) : AppTheme.rim, lineWidth: 1)
        )
        .accessibilityElement(children: .combine)
        .accessibilityLabel(isExhausted ? "Daily AI quota exhausted, resets tomorrow" : "\(remaining) of \(limit) AI queries remaining today")
    }
}
