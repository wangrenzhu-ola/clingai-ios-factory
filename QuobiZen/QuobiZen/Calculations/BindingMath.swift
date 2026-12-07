import Foundation

enum BindingMath {
    static func pagesPerSheet(folds: Int) -> Int {
        guard folds > 0 else { return 0 }
        return 1 << (folds + 1)
    }

    static func pageSize(width: Double, height: Double, folds: Int) -> (width: Double, height: Double) {
        var pageWidth = width
        var pageHeight = height
        let times = max(0, folds)
        for _ in 0..<times {
            if pageWidth >= pageHeight {
                pageWidth /= 2
            } else {
                pageHeight /= 2
            }
        }
        return (pageWidth, pageHeight)
    }

    static func totalSheets(perSignature: Int, signatures: Int) -> Int {
        perSignature * signatures
    }

    static func totalPages(folds: Int, perSignature: Int, signatures: Int) -> Int {
        pagesPerSheet(folds: folds) * totalSheets(perSignature: perSignature, signatures: signatures)
    }

    static func signaturesNeeded(targetPages: Int, folds: Int, sheetsPerSignature: Int) -> Int {
        let pages = pagesPerSheet(folds: folds) * max(sheetsPerSignature, 1)
        guard pages > 0 else { return 0 }
        return Int((Double(targetPages) / Double(pages)).rounded(.up))
    }

    static func spineInches(caliper: Double, sheetCount: Int) -> Double {
        caliper * Double(sheetCount)
    }

    static func boardSize(pageWidth: Double, pageHeight: Double, overhang: Double) -> (width: Double, height: Double) {
        (pageWidth + overhang, pageHeight + (overhang * 2))
    }

    static func caseSize(boardWidth: Double, boardHeight: Double, spine: Double, turnIn: Double) -> (width: Double, height: Double) {
        ((boardWidth * 2) + spine + (turnIn * 2), boardHeight + (turnIn * 2))
    }

    static func sheetsToBuy(sheetCount: Int, wastePercent: Double) -> (exact: Double, buy: Int) {
        let exact = Double(sheetCount) * (1 + (wastePercent / 100))
        let buy = Int(exact.rounded(.up))
        return (exact, buy)
    }

    static func inches(_ value: Double) -> String {
        let rounded = (value * 1000).rounded() / 1000
        if abs(rounded - rounded.rounded()) < 0.0005 {
            return String(format: "%.0f", rounded)
        }
        var text = String(format: "%.3f", rounded)
        while text.last == "0" {
            text.removeLast()
        }
        if text.last == "." {
            text.removeLast()
        }
        return text
    }

    static func parseDecimal(_ raw: String) -> Double? {
        let cleaned = raw.trimmingCharacters(in: .whitespacesAndNewlines).replacingOccurrences(of: ",", with: ".")
        return Double(cleaned)
    }

    static func parseWhole(_ raw: String) -> Int? {
        let cleaned = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        return Int(cleaned)
    }

    static func round4(_ value: Double) -> Double {
        (value * 10000).rounded() / 10000
    }
}
