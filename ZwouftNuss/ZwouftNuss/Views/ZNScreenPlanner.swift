import CoreData
import SwiftUI
import UIKit

struct ZNScreenPlanner: View {
    @EnvironmentObject private var hubClient: RoomScale6195HubClient
    @FetchRequest(sortDescriptors: [NSSortDescriptor(keyPath: \ZNRoom.name, ascending: true)])
    private var rooms: FetchedResults<ZNRoom>
    @FetchRequest(sortDescriptors: [NSSortDescriptor(keyPath: \ZNPiece.title, ascending: true)])
    private var pieces: FetchedResults<ZNPiece>

    @State private var roomWidthText = "144"
    @State private var sofaWidthText = "84"
    @State private var tableWidthText = "36"
    @State private var guides: [ZNRoomGuide] = []
    @State private var guidesError: String?
    @State private var syncReceipt: ZNRoomSyncReceipt?
    @State private var passCodeInput = ""
    @State private var passResult: ZNRoomPassResult?
    @State private var copiedSummary = false
    @State private var showPortalSheet = false

    private var clearanceEval: (walkwayIn: Double, rugTargetW: Double, rugTargetD: Double, diningFit: String)? {
        guard let roomW = Double(roomWidthText.replacingOccurrences(of: ",", with: ".")),
              let sofaW = Double(sofaWidthText.replacingOccurrences(of: ",", with: ".")),
              let tableW = Double(tableWidthText.replacingOccurrences(of: ",", with: ".")),
              roomW > 0, sofaW > 0, tableW > 0 else {
            return nil
        }
        let walkway = max(0, (roomW - sofaW) / 2.0)
        let rugW = sofaW + 16
        let rugD = max(60, tableW + 30)
        let dining = roomW >= (tableW + 72)
            ? "Fits 36 in chair pull-out on both sides."
            : "Tight for full 36 in chair pull-out; keep 30 in minimum clearance."
        return (walkway, rugW, rugD, dining)
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                ZNFormSection("Clearance & Rug Proportion") {
                    ZNTextFieldRow(placeholder: "Room width (in)", text: $roomWidthText, keyboard: .decimalPad)
                    ZNTextFieldRow(placeholder: "Primary sofa / table span (in)", text: $sofaWidthText, keyboard: .decimalPad)
                    ZNTextFieldRow(placeholder: "Coffee / dining depth (in)", text: $tableWidthText, keyboard: .decimalPad)
                    if let eval = clearanceEval {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(String(format: "Side walkway clearance: %.1f in per side", eval.walkwayIn))
                                .font(.subheadline.weight(.semibold))
                                .foregroundColor(eval.walkwayIn >= 30 ? ZNPalette.amberDeep : .red)
                            Text(String(format: "Recommended rug: %.0f × %.0f in", eval.rugTargetW, eval.rugTargetD))
                                .font(.subheadline)
                                .foregroundColor(ZNPalette.ink)
                            Text(eval.diningFit)
                                .font(.caption)
                                .foregroundColor(ZNPalette.inkMuted)
                        }
                    }
                    Button(copiedSummary ? "Copied room summary" : "Copy catalog summary") {
                        UIPasteboard.general.string = buildCatalogSummary()
                        copiedSummary = true
                    }
                    .buttonStyle(.bordered)
                    .tint(ZNPalette.amberDeep)
                }

                ZNSightlineSection()

                ZNFormSection("Studio Reference Guides") {
                    if let guidesError {
                        Text(guidesError).font(.caption).foregroundColor(.red)
                    }
                    ForEach(guides) { guide in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(guide.title).font(.subheadline.weight(.semibold)).foregroundColor(ZNPalette.ink)
                            Text("\(guide.rule) · Clearance \(guide.clearanceIn)").font(.caption).foregroundColor(ZNPalette.amberDeep)
                            Text(guide.notes).font(.caption).foregroundColor(ZNPalette.inkMuted)
                        }
                        .padding(.vertical, 4)
                    }
                    HStack(spacing: 12) {
                        Button("Refresh Guides") {
                            Task { await loadGuides() }
                        }
                        .buttonStyle(.bordered)
                        .tint(ZNPalette.amberDeep)

                        Button("Sync Snapshot") {
                            Task {
                                syncReceipt = try? await ZNRoomCloudService.shared.syncInventory(
                                    roomCount: rooms.count,
                                    pieceCount: pieces.count
                                )
                            }
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(ZNPalette.amberDeep)
                    }
                    if let syncReceipt {
                        Text("\(syncReceipt.snapshotId): \(syncReceipt.summary)")
                            .font(.caption)
                            .foregroundColor(ZNPalette.inkMuted)
                    }
                }

                ZNFormSection("Workshop Pass") {
                    ZNTextFieldRow(placeholder: "Pass code (e.g. ROOM-SCALE1)", text: $passCodeInput)
                    Button("Verify Pass") {
                        Task {
                            let code = passCodeInput.trimmingCharacters(in: .whitespacesAndNewlines)
                            if let portal = try? await hubClient.syncWorkspace(passCode: code), portal.portalURL.scheme == "https" {
                                showPortalSheet = true
                                return
                            }
                            passResult = try? await ZNRoomCloudService.shared.verifyPass(code)
                        }
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(ZNPalette.amberDeep)
                    if let passResult {
                        Text(passResult.note)
                            .font(.caption)
                            .foregroundColor(passResult.valid ? ZNPalette.amberDeep : ZNPalette.inkMuted)
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
            .padding(.bottom, 32)
        }
        .znScreenChrome()
        .navigationTitle("Room Planner")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            if guides.isEmpty {
                await loadGuides()
            }
        }
        .fullScreenCover(isPresented: $showPortalSheet) {
            RoomScale6195PortalView(hubClient: hubClient) {
                showPortalSheet = false
            }
        }
    }

    private func loadGuides() async {
        do {
            guides = try await ZNRoomCloudService.shared.fetchGuides()
            guidesError = nil
        } catch {
            guidesError = "Unable to refresh room guides right now."
        }
    }

    private func buildCatalogSummary() -> String {
        let roomNames = rooms.map { $0.name ?? "Room" }.joined(separator: ", ")
        return "ZwouftNuss Catalog: \(rooms.count) room(s) [\(roomNames)], \(pieces.count) furniture piece(s)."
    }
}
