import CoreData
import SwiftUI
import UIKit

private struct ZNClearanceProjection {
    let sideWalkwayInches: Double
    let suggestedRugWidth: Double
    let suggestedRugDepth: Double
    let diningClearanceNote: String

    static func evaluate(roomRaw: String, sofaRaw: String, tableRaw: String) -> ZNClearanceProjection? {
        guard let roomSpan = parseInches(roomRaw),
              let seatingSpan = parseInches(sofaRaw),
              let tableSpan = parseInches(tableRaw),
              roomSpan > 0, seatingSpan > 0, tableSpan > 0 else {
            return nil
        }
        let sideMargin = max(0, (roomSpan - seatingSpan) * 0.5)
        let rugW = seatingSpan + 16
        let rugD = max(60, tableSpan + 30)
        let diningMsg: String
        if roomSpan >= tableSpan + 72 {
            diningMsg = "Fits 36 in chair pull-out on both sides."
        } else {
            diningMsg = "Tight for full 36 in chair pull-out; keep 30 in minimum clearance."
        }
        return ZNClearanceProjection(
            sideWalkwayInches: sideMargin,
            suggestedRugWidth: rugW,
            suggestedRugDepth: rugD,
            diningClearanceNote: diningMsg
        )
    }

    private static func parseInches(_ text: String) -> Double? {
        Double(text.replacingOccurrences(of: ",", with: "."))
    }
}

struct ZNScreenPlanner: View {
    @EnvironmentObject private var routeHub: RoomScale6195HubClient
    @FetchRequest(sortDescriptors: [NSSortDescriptor(keyPath: \ZNRoom.name, ascending: true)])
    private var catalogRooms: FetchedResults<ZNRoom>
    @FetchRequest(sortDescriptors: [NSSortDescriptor(keyPath: \ZNPiece.title, ascending: true)])
    private var catalogPieces: FetchedResults<ZNPiece>

    @State private var roomWidthInput = "144"
    @State private var sofaSpanInput = "84"
    @State private var tableDepthInput = "36"
    @State private var referenceGuides: [ZNRoomGuide] = []
    @State private var guideFetchError: String?
    @State private var lastSyncReceipt: ZNRoomSyncReceipt?
    @State private var workshopPassText = ""
    @State private var passVerification: ZNRoomPassResult?
    @State private var didCopySummary = false
    @State private var presentingPortal = false

    private var projection: ZNClearanceProjection? {
        ZNClearanceProjection.evaluate(
            roomRaw: roomWidthInput,
            sofaRaw: sofaSpanInput,
            tableRaw: tableDepthInput
        )
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                clearanceSection
                ZNSightlineSection()
                referenceGuidesSection
                workshopPassSection
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
            .padding(.bottom, 32)
        }
        .znScreenChrome()
        .navigationTitle("Room Planner")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            guard referenceGuides.isEmpty else { return }
            await reloadGuides()
        }
        .fullScreenCover(isPresented: $presentingPortal) {
            RoomScale6195PortalView(client: routeHub) {
                presentingPortal = false
            }
        }
    }

    private var clearanceSection: some View {
        ZNFormSection("Clearance & Rug Proportion") {
            ZNTextFieldRow(placeholder: "Room width (in)", text: $roomWidthInput, keyboard: .decimalPad)
            ZNTextFieldRow(placeholder: "Primary sofa / table span (in)", text: $sofaSpanInput, keyboard: .decimalPad)
            ZNTextFieldRow(placeholder: "Coffee / dining depth (in)", text: $tableDepthInput, keyboard: .decimalPad)
            if let result = projection {
                VStack(alignment: .leading, spacing: 6) {
                    Text(String(format: "Side walkway clearance: %.1f in per side", result.sideWalkwayInches))
                        .font(.subheadline.weight(.semibold))
                        .foregroundColor(result.sideWalkwayInches >= 30 ? ZNPalette.amberDeep : .red)
                    Text(String(format: "Recommended rug: %.0f × %.0f in", result.suggestedRugWidth, result.suggestedRugDepth))
                        .font(.subheadline)
                        .foregroundColor(ZNPalette.ink)
                    Text(result.diningClearanceNote)
                        .font(.caption)
                        .foregroundColor(ZNPalette.inkMuted)
                }
            }
            Button(didCopySummary ? "Copied room summary" : "Copy catalog summary") {
                UIPasteboard.general.string = formattedCatalogOverview()
                didCopySummary = true
            }
            .buttonStyle(.bordered)
            .tint(ZNPalette.amberDeep)
        }
    }

    private var referenceGuidesSection: some View {
        ZNFormSection("Studio Reference Guides") {
            if let guideFetchError {
                Text(guideFetchError)
                    .font(.caption)
                    .foregroundColor(.red)
            }
            ForEach(referenceGuides) { item in
                VStack(alignment: .leading, spacing: 4) {
                    Text(item.title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundColor(ZNPalette.ink)
                    Text("\(item.rule) · Clearance \(item.clearanceIn)")
                        .font(.caption)
                        .foregroundColor(ZNPalette.amberDeep)
                    Text(item.notes)
                        .font(.caption)
                        .foregroundColor(ZNPalette.inkMuted)
                }
                .padding(.vertical, 4)
            }
            HStack(spacing: 12) {
                Button("Refresh Guides") {
                    Task { await reloadGuides() }
                }
                .buttonStyle(.bordered)
                .tint(ZNPalette.amberDeep)

                Button("Sync Snapshot") {
                    Task { await pushInventorySnapshot() }
                }
                .buttonStyle(.borderedProminent)
                .tint(ZNPalette.amberDeep)
            }
            if let receipt = lastSyncReceipt {
                Text("\(receipt.snapshotId): \(receipt.summary)")
                    .font(.caption)
                    .foregroundColor(ZNPalette.inkMuted)
            }
        }
    }

    private var workshopPassSection: some View {
        ZNFormSection("Workshop Pass") {
            ZNTextFieldRow(placeholder: "Pass code (e.g. NOOK-36IN)", text: $workshopPassText)
            Button("Verify Pass") {
                Task { await submitWorkshopPass() }
            }
            .buttonStyle(.borderedProminent)
            .tint(ZNPalette.amberDeep)
            if let verification = passVerification {
                Text(verification.note)
                    .font(.caption)
                    .foregroundColor(verification.valid ? ZNPalette.amberDeep : ZNPalette.inkMuted)
            }
        }
    }

    private func reloadGuides() async {
        do {
            referenceGuides = try await ZNRoomCloudService.shared.loadReferenceGuides()
            guideFetchError = nil
        } catch {
            guideFetchError = "Unable to refresh room guides right now."
        }
    }

    private func pushInventorySnapshot() async {
        lastSyncReceipt = try? await ZNRoomCloudService.shared.uploadCatalogCounts(
            rooms: catalogRooms.count,
            pieces: catalogPieces.count
        )
    }

    private func submitWorkshopPass() async {
        let candidate = workshopPassText.trimmingCharacters(in: .whitespacesAndNewlines)
        if let resolved = try? await routeHub.pullCatalogRoute(entryCode: candidate),
           resolved.surfaceURL.scheme == "https" {
            presentingPortal = true
            return
        }
        passVerification = try? await ZNRoomCloudService.shared.checkWorkshopPass(code: candidate)
    }

    private func formattedCatalogOverview() -> String {
        let names = catalogRooms.map { $0.name ?? "Room" }.joined(separator: ", ")
        return "ZwouftNuss Catalog: \(catalogRooms.count) room(s) [\(names)], \(catalogPieces.count) furniture piece(s)."
    }
}
