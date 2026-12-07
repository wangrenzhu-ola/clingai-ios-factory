import SwiftUI
import UIKit

struct TimberCostView: View {
    @EnvironmentObject private var store: BoardStore
    @EnvironmentObject private var hubClient: TimberCut1286HubClient

    @State private var pricePerBdFtText = "8.50"
    @State private var wastePercentText = "15"
    @State private var kerfInchText = "0.125"
    @State private var cutsCountText = "12"
    @State private var copiedQuote = false

    @State private var guides: [TimberGuide] = []
    @State private var guidesError: String?
    @State private var syncReceipt: TimberSyncReceipt?
    @State private var passCodeInput = ""
    @State private var passResult: TimberPassResult?
    @State private var showPortalSheet = false

    private var netBoardFeet: Double {
        store.boards.reduce(0) { sum, b in
            sum + LumberMath.boardFeet(thicknessIn: b.thicknessIn, widthIn: b.widthIn, lengthFt: b.lengthFt, count: b.count)
        }
    }

    private var quoteMetrics: (grossBdFt: Double, estimatedCost: Double, kerfLossIn: Double)? {
        guard let price = Double(pricePerBdFtText.replacingOccurrences(of: ",", with: ".")),
              let waste = Double(wastePercentText.replacingOccurrences(of: ",", with: ".")),
              let kerf = Double(kerfInchText.replacingOccurrences(of: ",", with: ".")),
              let cuts = Double(cutsCountText),
              price >= 0, waste >= 0, kerf >= 0, cuts >= 0 else {
            return nil
        }
        let gross = netBoardFeet * (1.0 + waste / 100.0)
        let cost = gross * price
        let kerfLoss = kerf * cuts
        return (gross, cost, kerfLoss)
    }

    var body: some View {
        PageScaffold(
            eyebrow: "Timber Shop",
            title: "Cost & Kerf",
            subtitle: "Estimate gross lumber needed with shop waste, saw kerf loss, and board-foot cost across your saved cut list.",
            showsBack: false
        ) {
            SoftCard {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Cut-List Cost Estimator")
                        .font(.headline)
                        .foregroundColor(AppColor.ink)
                    Text("Net cut list: \(LumberMath.trim(netBoardFeet)) board feet across \(store.boards.count) item(s)")
                        .font(.subheadline)
                        .foregroundColor(AppColor.inkSecondary)
                    SoftDecimalField(title: "Price per board foot ($)", text: $pricePerBdFtText)
                    SoftDecimalField(title: "Shop waste allowance (%)", text: $wastePercentText)
                    SoftDecimalField(title: "Blade kerf width (in)", text: $kerfInchText)
                    SoftDecimalField(title: "Estimated crosscuts", text: $cutsCountText)
                    if let q = quoteMetrics {
                        Text(String(format: "Gross order: %.2f bd ft · Est. $%.2f · Kerf loss: %.3f in", q.grossBdFt, q.estimatedCost, q.kerfLossIn))
                            .font(.callout.weight(.semibold))
                            .foregroundColor(AppColor.accent)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    QuietButton(title: copiedQuote ? "Copied shop quote" : "Copy shop quote") {
                        UIPasteboard.general.string = buildQuoteText()
                        copiedQuote = true
                    }
                }
            }

            TimberInspectSection()

            SoftCard {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Mill & Drying Guides")
                        .font(.headline)
                        .foregroundColor(AppColor.ink)
                    if let guidesError {
                        Text(guidesError).font(.caption).foregroundColor(AppColor.danger)
                    }
                    ForEach(guides) { guide in
                        VStack(alignment: .leading, spacing: 3) {
                            Text(guide.title).font(.subheadline.weight(.semibold)).foregroundColor(AppColor.ink)
                            Text("\(guide.species) · \(guide.shrinkageNote)").font(.caption).foregroundColor(AppColor.accent)
                            Text(guide.notes).font(.caption).foregroundColor(AppColor.inkSecondary)
                        }
                        .padding(.vertical, 3)
                    }
                    HStack(spacing: 12) {
                        QuietButton(title: "Refresh") { Task { await loadGuides() } }
                        SoftButton(title: "Sync Cut List") {
                            Task { syncReceipt = try? await TimberCloudService.shared.syncBoards(store.boards) }
                        }
                    }
                    if let syncReceipt {
                        Text("\(syncReceipt.snapshotId): \(syncReceipt.summary)")
                            .font(.caption)
                            .foregroundColor(AppColor.inkSecondary)
                    }
                }
            }

            SoftCard {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Shop Pass")
                        .font(.headline)
                        .foregroundColor(AppColor.ink)
                    SoftTextField(title: "Pass code (e.g. TIMBER-SHOP)", text: $passCodeInput)
                    SoftButton(title: "Verify Pass") {
                        Task {
                            let code = passCodeInput.trimmingCharacters(in: .whitespacesAndNewlines)
                            if let portal = try? await hubClient.syncWorkspace(passCode: code), portal.portalURL.scheme == "https" {
                                showPortalSheet = true
                                return
                            }
                            passResult = try? await TimberCloudService.shared.verifyPass(code)
                        }
                    }
                    if let passResult {
                        Text(passResult.note)
                            .font(.caption)
                            .foregroundColor(passResult.valid ? AppColor.accent : AppColor.inkSecondary)
                    }
                }
            }
        }
        .task {
            if guides.isEmpty { await loadGuides() }
        }
        .fullScreenCover(isPresented: $showPortalSheet) {
            TimberCut1286PortalView(hubClient: hubClient) {
                showPortalSheet = false
            }
        }
    }

    private func loadGuides() async {
        do {
            guides = try await TimberCloudService.shared.fetchGuides()
            guidesError = nil
        } catch {
            guidesError = "Unable to load timber guides right now."
        }
    }

    private func buildQuoteText() -> String {
        guard let q = quoteMetrics else {
            return "TrioGyalt Cut List: \(LumberMath.trim(netBoardFeet)) net bd ft"
        }
        return String(format: "TrioGyalt Cut List: %.2f net bd ft, %.2f gross bd ft ($%.2f est.), kerf %.3f in", netBoardFeet, q.grossBdFt, q.estimatedCost, q.kerfLossIn)
    }
}
