import Combine
import Foundation
import Security

struct BinderyAIPatch: Codable, Equatable {
    var folds: Int?
    var sheetsPerSignature: Int?
    var signatureCount: Int?
    var caliper: Double?
    var overhang: Double?
    var turnIn: Double?

    init(
        folds: Int? = nil,
        sheetsPerSignature: Int? = nil,
        signatureCount: Int? = nil,
        caliper: Double? = nil,
        overhang: Double? = nil,
        turnIn: Double? = nil
    ) {
        self.folds = folds
        self.sheetsPerSignature = sheetsPerSignature
        self.signatureCount = signatureCount
        self.caliper = caliper
        self.overhang = overhang
        self.turnIn = turnIn
    }

    enum CodingKeys: String, CodingKey {
        case folds
        case sheetsPerSignature
        case signatureCount
        case caliper
        case overhang
        case turnIn
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        folds = Self.decodeOptionalInt(from: container, forKey: .folds)
        sheetsPerSignature = Self.decodeOptionalInt(from: container, forKey: .sheetsPerSignature)
        signatureCount = Self.decodeOptionalInt(from: container, forKey: .signatureCount)
        caliper = Self.decodeOptionalDouble(from: container, forKey: .caliper)
        overhang = Self.decodeOptionalDouble(from: container, forKey: .overhang)
        turnIn = Self.decodeOptionalDouble(from: container, forKey: .turnIn)
    }

    var hasChanges: Bool {
        folds != nil ||
        sheetsPerSignature != nil ||
        signatureCount != nil ||
        caliper != nil ||
        overhang != nil ||
        turnIn != nil
    }

    func applied(to book: BoundBook) -> BoundBook {
        var updated = book
        if let folds {
            updated.folds = Self.clamp(folds, min: 1, max: 3)
        }
        if let sheetsPerSignature {
            updated.sheetsPerSignature = Self.clamp(sheetsPerSignature, min: 2, max: 16)
        }
        if let signatureCount {
            updated.signatureCount = Self.clamp(signatureCount, min: 1, max: 40)
        }
        if let caliper, caliper.isFinite {
            updated.caliper = BindingMath.round4(Self.clamp(caliper, min: 0.001, max: 0.02))
        }
        if let overhang, overhang.isFinite {
            updated.overhang = BindingMath.round4(Self.clamp(overhang, min: 0, max: 0.5))
        }
        if let turnIn, turnIn.isFinite {
            updated.turnIn = BindingMath.round4(Self.clamp(turnIn, min: 0.25, max: 1.5))
        }
        return updated
    }

    func summaryLines(relativeTo book: BoundBook) -> [String] {
        let updated = applied(to: book)
        var lines: [String] = []
        if updated.folds != book.folds {
            lines.append("Folds: \(book.folds) -> \(updated.folds)")
        }
        if updated.sheetsPerSignature != book.sheetsPerSignature {
            lines.append("Sheets / Signature: \(book.sheetsPerSignature) -> \(updated.sheetsPerSignature)")
        }
        if updated.signatureCount != book.signatureCount {
            lines.append("Signatures: \(book.signatureCount) -> \(updated.signatureCount)")
        }
        if abs(updated.caliper - book.caliper) >= 0.00005 {
            lines.append("Paper Caliper: \(Self.formatInches4(book.caliper))\" -> \(Self.formatInches4(updated.caliper))\"")
        }
        if abs(updated.overhang - book.overhang) >= 0.00005 {
            lines.append("Board Overhang: \(Self.formatInches4(book.overhang))\" -> \(Self.formatInches4(updated.overhang))\"")
        }
        if abs(updated.turnIn - book.turnIn) >= 0.00005 {
            lines.append("Cloth Turn-In: \(Self.formatInches4(book.turnIn))\" -> \(Self.formatInches4(updated.turnIn))\"")
        }
        return lines
    }

    func pruned(relativeTo book: BoundBook) -> BinderyAIPatch? {
        let updated = applied(to: book)
        let cleaned = BinderyAIPatch(
            folds: updated.folds != book.folds ? updated.folds : nil,
            sheetsPerSignature: updated.sheetsPerSignature != book.sheetsPerSignature ? updated.sheetsPerSignature : nil,
            signatureCount: updated.signatureCount != book.signatureCount ? updated.signatureCount : nil,
            caliper: abs(updated.caliper - book.caliper) >= 0.00005 ? updated.caliper : nil,
            overhang: abs(updated.overhang - book.overhang) >= 0.00005 ? updated.overhang : nil,
            turnIn: abs(updated.turnIn - book.turnIn) >= 0.00005 ? updated.turnIn : nil
        )
        return cleaned.hasChanges ? cleaned : nil
    }

    private static func clamp<T: Comparable>(_ value: T, min lower: T, max upper: T) -> T {
        Swift.min(Swift.max(value, lower), upper)
    }

    private static func formatInches4(_ value: Double) -> String {
        let rounded = BindingMath.round4(value)
        var text = String(format: "%.4f", rounded)
        while text.last == "0" {
            text.removeLast()
        }
        if text.last == "." {
            text.removeLast()
        }
        return text
    }

    private static func decodeOptionalInt(from container: KeyedDecodingContainer<CodingKeys>, forKey key: CodingKeys) -> Int? {
        if let intVal = try? container.decodeIfPresent(Int.self, forKey: key) {
            return intVal
        }
        if let doubleVal = try? container.decodeIfPresent(Double.self, forKey: key), doubleVal.isFinite {
            return Int(doubleVal.rounded())
        }
        return nil
    }

    private static func decodeOptionalDouble(from container: KeyedDecodingContainer<CodingKeys>, forKey key: CodingKeys) -> Double? {
        if let doubleVal = try? container.decodeIfPresent(Double.self, forKey: key), doubleVal.isFinite {
            return doubleVal
        }
        if let intVal = try? container.decodeIfPresent(Int.self, forKey: key) {
            return Double(intVal)
        }
        return nil
    }
}

struct BinderyAICritiqueResult: Identifiable, Equatable {
    let id: UUID
    let inScope: Bool
    let verdict: String
    let summary: String
    let findings: [String]
    let patch: BinderyAIPatch?
    let isAIGenerated: Bool
    let modelName: String
    let createdAt: Date

    init(
        id: UUID = UUID(),
        inScope: Bool,
        verdict: String,
        summary: String,
        findings: [String],
        patch: BinderyAIPatch?,
        isAIGenerated: Bool,
        modelName: String,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.inScope = inScope
        self.verdict = verdict
        self.summary = summary
        self.findings = findings
        self.patch = patch
        self.isAIGenerated = isAIGenerated
        self.modelName = modelName
        self.createdAt = createdAt
    }
}

struct BinderyAIMessage: Identifiable, Equatable {
    let id: UUID
    let question: String
    let answer: String
    let isInScope: Bool
    let isAIGenerated: Bool
    let modelName: String
    let createdAt: Date

    init(
        id: UUID = UUID(),
        question: String,
        answer: String,
        isInScope: Bool,
        isAIGenerated: Bool,
        modelName: String,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.question = question
        self.answer = answer
        self.isInScope = isInScope
        self.isAIGenerated = isAIGenerated
        self.modelName = modelName
        self.createdAt = createdAt
    }
}

enum BinderyAIScopeGuard {
    private static let blockedEnglishTokens: Set<String> = [
        "python", "javascript", "typescript", "golang", "rust", "java", "kotlin",
        "swift", "xcode", "leetcode", "algorithm", "algorithms", "html", "css",
        "sql", "regex", "github", "docker", "kubernetes", "programming", "coding",
        "compiler", "debugger", "stocks", "crypto", "bitcoin", "ethereum", "forex",
        "nasdaq", "etf", "investing", "investment", "dividend", "mortgage",
        "diagnosis", "symptom", "symptoms", "prescription", "antibiotic", "dosage",
        "cancer", "diabetes", "vaccine", "medication", "lawsuit", "attorney",
        "lawyer", "divorce", "litigation", "felony", "dating", "girlfriend",
        "boyfriend", "astrology", "zodiac", "horoscope", "netflix", "anime",
        "fortnite", "minecraft", "valorant", "nba", "fifa", "weather", "recipe",
        "election", "president", "parliament", "senate", "politics", "political",
        "geopolitics", "tariff", "sanction", "resume", "joke"
    ]

    private static let blockedEnglishPhrases: [String] = [
        "write code", "fix my code", "source code", "sql query", "unit test",
        "pull request", "merge conflict", "machine learning", "neural network",
        "stock market", "stock price", "buy stocks", "crypto trading", "real estate",
        "tax return", "medical advice", "blood pressure", "chest pain", "side effects",
        "weight loss", "legal advice", "sue someone", "court case", "dating advice",
        "love letter", "video game", "weather forecast", "travel itinerary",
        "cooking recipe", "prime minister", "breaking news", "write an essay",
        "write essay", "write an email", "write email", "cover letter",
        "translate this", "poem about", "tell me a joke", "bedtime story"
    ]

    private static let blockedChineseSubstrings: [String] = [
        "写代码", "编程", "写个程序", "算法题", "刷题", "前端", "后端", "数据库", "爬虫", "机器学习",
        "股票", "炒股", "基金", "投资", "理财", "比特币", "虚拟币", "加密货币", "房价", "报税",
        "看病", "诊断", "症状", "处方", "吃什么药", "药效", "发烧", "感冒", "癌症", "血压", "血糖", "减肥",
        "起诉", "律师", "官司", "离婚", "法律咨询", "判刑", "签证",
        "恋爱", "谈恋爱", "相亲", "分手", "星座", "算命", "八卦", "电影", "追剧", "游戏", "攻略",
        "王者荣耀", "原神", "天气", "旅游", "菜谱", "做饭", "美食",
        "政治", "选举", "总统", "国际新闻", "时政", "战争",
        "写作文", "写邮件", "求职信", "写简历", "翻译这段", "写首诗", "讲个笑话", "写小说"
    ]

    private static let allowedEnglishTokens: Set<String> = [
        "book", "books", "bookbinding", "bookbinder", "bind", "bindery", "binding", "binder",
        "signature", "signatures", "fold", "folds", "folding", "spine", "spines",
        "caliper", "overhang", "turnin", "cloth", "buckram", "board", "boards",
        "millboard", "chipboard", "davey", "grain", "thread", "threads", "linen",
        "kettle", "coptic", "french", "folio", "quarto", "octavo", "sheet", "sheets",
        "paper", "gsm", "paste", "pva", "glue", "adhesive", "mull", "endpaper", "endpapers",
        "press", "pressing", "trim", "trimming", "cut", "cutting", "sew", "sewing",
        "stitch", "stitching", "awl", "bone", "hinge", "hinges", "groove", "grooves",
        "quobizen", "spec", "specs", "tab", "bench", "sight", "camera", "layout",
        "page", "pages", "cover", "covers", "case", "casing", "wrap", "wrapping",
        "waste", "swell", "reticle", "square", "squareness", "textblock", "zine",
        "notebook", "journal", "sketchbook", "canvas", "tape", "tapes", "cord", "cords",
        "headband", "backing", "rounding", "miter", "mitering", "creep"
    ]

    private static let allowedEnglishPhrases: [String] = [
        "turn-in", "turn in", "text block", "book cloth", "bone folder", "french link",
        "sight bench", "sheets to buy", "case cloth", "signature plan", "paper stock", "text stock"
    ]

    private static let allowedChineseSubstrings: [String] = [
        "书", "装帧", "装订", "折页", "折数", "书帖", "书脊", "书背", "纸", "克重",
        "丝缕", "纹路", "包布", "布面", "灰板", "纸板", "板材", "包边", "飘口", "线",
        "锁线", "胶", "白胶", "浆糊", "压平", "压书", "裁切", "切纸", "裁纸", "针",
        "锥", "骨刀", "开本", "对开", "四开", "八开", "封壳", "封面", "环衬", "书口",
        "打孔", "手工本", "画册", "笔记本", "本子", "参数", "尺寸", "怎么用", "计算",
        "功能", "quobizen", "厚度", "页数", "膨胀", "线胀", "卡尺"
    ]

    private static let contextualEnglishTokens: Set<String> = [
        "why", "how", "thick", "thin", "narrow", "wide", "change", "adjust",
        "recommend", "better", "safe", "risk", "crack", "wrinkle", "size",
        "dimension", "dimensions", "value", "values", "setting", "settings"
    ]

    private static let contextualEnglishPhrases: [String] = [
        "is this", "this book", "too thick", "too thin", "too narrow", "too wide",
        "should i", "what should", "is it okay", "is it ok", "will it", "how much"
    ]

    private static let contextualChineseSubstrings: [String] = [
        "这个", "这本", "厚不厚", "薄不薄", "改多少", "调多少", "合适吗",
        "行不行", "为什么", "怎么改", "怎么做", "建议", "合理吗", "有没有问题"
    ]

    static func isInScope(_ rawQuestion: String, hasContextBook: Bool) -> Bool {
        let trimmed = rawQuestion.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return false }

        let lowered = trimmed.lowercased()
        let tokens = tokenizeEnglish(lowered)

        if containsExplicitOffTopic(lowered: lowered, tokens: tokens) {
            return false
        }

        if containsBinderyTopic(lowered: lowered, tokens: tokens) {
            return true
        }

        if hasContextBook && containsContextualFollowUp(lowered: lowered, tokens: tokens) {
            return true
        }

        return false
    }

    static func containsChinese(_ text: String) -> Bool {
        text.unicodeScalars.contains { scalar in
            (0x4E00...0x9FFF).contains(scalar.value) || (0x3400...0x4DBF).contains(scalar.value)
        }
    }

    static func refusalMessage(for question: String) -> String {
        if containsChinese(question) {
            return "QuobiZen AI 仅回答手工书装帧与 QuobiZen 应用相关问题。本次本地拦截不计入每日 20 次配额。"
        }
        return "QuobiZen AI only answers questions about hand bookbinding and using QuobiZen. This local scope check was not counted against your daily limit."
    }

    private static func containsExplicitOffTopic(lowered: String, tokens: Set<String>) -> Bool {
        if !tokens.isDisjoint(with: blockedEnglishTokens) {
            return true
        }
        if blockedEnglishPhrases.contains(where: { lowered.contains($0) }) {
            return true
        }
        if blockedChineseSubstrings.contains(where: { lowered.contains($0) }) {
            return true
        }
        return false
    }

    private static func containsBinderyTopic(lowered: String, tokens: Set<String>) -> Bool {
        if !tokens.isDisjoint(with: allowedEnglishTokens) {
            return true
        }
        if allowedEnglishPhrases.contains(where: { lowered.contains($0) }) {
            return true
        }
        if allowedChineseSubstrings.contains(where: { lowered.contains($0) }) {
            return true
        }
        return false
    }

    private static func containsContextualFollowUp(lowered: String, tokens: Set<String>) -> Bool {
        if !tokens.isDisjoint(with: contextualEnglishTokens) {
            return true
        }
        if contextualEnglishPhrases.contains(where: { lowered.contains($0) }) {
            return true
        }
        if contextualChineseSubstrings.contains(where: { lowered.contains($0) }) {
            return true
        }
        return false
    }

    private static func tokenizeEnglish(_ lowered: String) -> Set<String> {
        var result: Set<String> = []
        var current = ""
        for scalar in lowered.unicodeScalars {
            if CharacterSet.alphanumerics.contains(scalar) && scalar.isASCII {
                current.unicodeScalars.append(scalar)
            } else if !current.isEmpty {
                result.insert(current)
                current.removeAll(keepingCapacity: true)
            }
        }
        if !current.isEmpty {
            result.insert(current)
        }
        return result
    }
}

struct BinderyAIQuotaStore {
    let dailyLimit: Int
    private let defaults: UserDefaults
    private let defaultsKey: String
    private let keychainService: String
    private let keychainAccount: String
    private let readKeychainRecord: () -> String?
    private let writeKeychainRecord: (String) -> Void
    private let now: () -> Date

    init(
        dailyLimit: Int = 20,
        defaults: UserDefaults = .standard,
        keychainService: String = "com.QuobiZen.app.aiquota",
        keychainAccount: String = "daily_quota_v1",
        readKeychainRecord: (() -> String?)? = nil,
        writeKeychainRecord: ((String) -> Void)? = nil,
        now: @escaping () -> Date = Date.init
    ) {
        self.dailyLimit = dailyLimit
        self.defaults = defaults
        self.defaultsKey = "\(keychainService).\(keychainAccount)"
        self.keychainService = keychainService
        self.keychainAccount = keychainAccount
        self.readKeychainRecord = readKeychainRecord ?? {
            Self.readKeychain(service: keychainService, account: keychainAccount)
        }
        self.writeKeychainRecord = writeKeychainRecord ?? { payload in
            Self.writeKeychain(payload, service: keychainService, account: keychainAccount)
        }
        self.now = now
    }

    func currentCount() -> Int {
        let today = Self.dayKey(for: now())
        let defaultsRaw = defaults.string(forKey: defaultsKey)
        let keychainRaw = readKeychainRecord()

        let defaultsEntry = Self.parse(defaultsRaw)
        let keychainEntry = Self.parse(keychainRaw)

        let defaultsCount = (defaultsEntry?.day == today) ? max(0, defaultsEntry?.count ?? 0) : 0
        let keychainCount = (keychainEntry?.day == today) ? max(0, keychainEntry?.count ?? 0) : 0
        let resolved = min(dailyLimit, max(defaultsCount, keychainCount))

        let payload = Self.encode(day: today, count: resolved)
        if defaultsRaw != payload && (defaultsRaw != nil || resolved > 0) {
            defaults.set(payload, forKey: defaultsKey)
        }
        if keychainRaw != payload && (keychainRaw != nil || resolved > 0) {
            writeKeychainRecord(payload)
        }

        return resolved
    }

    @discardableResult
    func increment() -> Int {
        let today = Self.dayKey(for: now())
        let next = min(dailyLimit, currentCount() + 1)
        let payload = Self.encode(day: today, count: next)
        defaults.set(payload, forKey: defaultsKey)
        writeKeychainRecord(payload)
        return next
    }

    static func dayKey(for date: Date) -> String {
        let formatter = DateFormatter()
        formatter.calendar = Calendar.autoupdatingCurrent
        formatter.timeZone = TimeZone.autoupdatingCurrent
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: date)
    }

    private static func encode(day: String, count: Int) -> String {
        "\(day)|\(count)"
    }

    private static func parse(_ raw: String?) -> (day: String, count: Int)? {
        guard let raw else { return nil }
        let parts = raw.split(separator: "|", maxSplits: 1, omittingEmptySubsequences: false)
        guard parts.count == 2, let count = Int(parts[1]) else { return nil }
        return (String(parts[0]), count)
    }

    private static func readKeychain(service: String, account: String) -> String? {
        let query: [CFString: Any] = [
            kSecClass: kSecClassGenericPassword,
            kSecAttrService: service,
            kSecAttrAccount: account,
            kSecReturnData: true,
            kSecMatchLimit: kSecMatchLimitOne
        ]
        var item: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &item)
        guard status == errSecSuccess, let data = item as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }

    private static func writeKeychain(_ value: String, service: String, account: String) {
        guard let data = value.data(using: .utf8) else { return }
        let query: [CFString: Any] = [
            kSecClass: kSecClassGenericPassword,
            kSecAttrService: service,
            kSecAttrAccount: account
        ]
        let attributes: [CFString: Any] = [
            kSecValueData: data,
            kSecAttrAccessible: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        ]
        let updateStatus = SecItemUpdate(query as CFDictionary, attributes as CFDictionary)
        if updateStatus == errSecItemNotFound {
            var addQuery = query
            addQuery[kSecValueData] = data
            addQuery[kSecAttrAccessible] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
            _ = SecItemAdd(addQuery as CFDictionary, nil)
        }
    }
}

enum BinderyAIJSONExtractor {
    static func extractJSONObjectData(from rawContent: String) -> Data? {
        var text = rawContent.trimmingCharacters(in: .whitespacesAndNewlines)

        // Strip optional <think>...</think> reasoning block if emitted by a reasoning-capable model.
        if let openRange = text.range(of: "<think>"),
           let closeRange = text.range(of: "</think>", range: openRange.upperBound..<text.endIndex) {
            text.removeSubrange(openRange.lowerBound..<closeRange.upperBound)
            text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        }

        // Strip optional markdown code fences (```json ... ``` or ``` ... ```).
        if text.hasPrefix("```") {
            if let firstNewline = text.firstIndex(of: "\n") {
                text = String(text[text.index(after: firstNewline)...])
            }
            if let closingFence = text.range(of: "```", options: .backwards) {
                text = String(text[..<closingFence.lowerBound])
            }
            text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        }

        guard let start = text.firstIndex(of: "{"),
              let end = text.lastIndex(of: "}"),
              start <= end else {
            return nil
        }

        let jsonSlice = String(text[start...end])
        return jsonSlice.data(using: .utf8)
    }
}

enum BinderyAILocalRules {
    static let engineName = "Local Bindery Rules"

    static func critique(book: BoundBook, fallbackReason: String? = nil) -> BinderyAICritiqueResult {
        let totalSheets = BindingMath.totalSheets(perSignature: book.sheetsPerSignature, signatures: book.signatureCount)
        let totalPages = BindingMath.totalPages(folds: book.folds, perSignature: book.sheetsPerSignature, signatures: book.signatureCount)
        let pageSize = BindingMath.pageSize(width: book.sheetWidth, height: book.sheetHeight, folds: book.folds)
        let rawSpine = BindingMath.spineInches(caliper: book.caliper, sheetCount: totalSheets)
        let board = BindingMath.boardSize(pageWidth: pageSize.width, pageHeight: pageSize.height, overhang: book.overhang)
        let caseCloth = BindingMath.caseSize(boardWidth: board.width, boardHeight: board.height, spine: rawSpine, turnIn: book.turnIn)

        var findings: [String] = []
        var patch = BinderyAIPatch()
        var severeCount = 0

        if book.folds == 3 && book.caliper >= 0.0055 {
            severeCount += 1
            findings.append("3 folds (octavo) on \(formatCaliper(book.caliper))\" stock risks head-fold gusseting and cracked fibers; switch to 2 folds (quarto) for cleaner creases.")
            patch.folds = 2
        }

        let effectiveFolds = patch.folds ?? book.folds
        let maxRecommendedSheets: Int = {
            switch effectiveFolds {
            case 3: return 4
            case 2: return 6
            default: return 8
            }
        }()
        if book.sheetsPerSignature > maxRecommendedSheets {
            if book.sheetsPerSignature >= maxRecommendedSheets + 4 {
                severeCount += 1
            }
            findings.append("\(book.sheetsPerSignature) sheets per signature at \(effectiveFolds) fold(s) creates heavy fore-edge creep; \(maxRecommendedSheets) sheets per signature folds flatter.")
            patch.sheetsPerSignature = maxRecommendedSheets
        }

        if book.turnIn < 0.5 {
            severeCount += 1
            findings.append("Cloth turn-in of \(BindingMath.inches(book.turnIn))\" is too narrow for secure mitered corners; widen to 0.75\".")
            patch.turnIn = 0.75
        } else if book.turnIn > 1.125 {
            findings.append("Cloth turn-in of \(BindingMath.inches(book.turnIn))\" is unusually deep and consumes extra bookcloth; 0.75\"–0.875\" is typical.")
            patch.turnIn = 0.875
        }

        if book.overhang < 0.0625 {
            findings.append("Board overhang of \(BindingMath.inches(book.overhang))\" leaves minimal edge protection; 0.125\" is a reliable standard square.")
            patch.overhang = 0.125
        } else if book.overhang > 0.25 {
            findings.append("Board overhang of \(BindingMath.inches(book.overhang))\" exposes corners to shelf wear; trim down to 0.1875\".")
            patch.overhang = 0.1875
        }

        if book.signatureCount >= 12 && book.caliper <= 0.0045 {
            findings.append("\(book.signatureCount) thin signatures will produce noticeable thread swell over the \(BindingMath.inches(rawSpine))\" raw spine; use fine linen thread (35/3–40/3) and nip firmly.")
        } else if rawSpine >= 1.75 {
            findings.append("A \(BindingMath.inches(rawSpine))\" spine benefits from linen sewing tapes plus rounding and backing to prevent textblock sag.")
        } else if book.signatureCount == 1 {
            findings.append("Single-signature structure behaves like a pamphlet stitch; add signatures if you intend a multi-section cased spine.")
        }

        let prunedPatch = patch.pruned(relativeTo: book)
        let verdict: String
        let summary: String

        if severeCount > 0 {
            verdict = "CAUTION"
            summary = "Local bindery checks flagged structural risks before cutting (\(totalPages) pp, \(BindingMath.inches(rawSpine))\" raw spine). Review the suggested patch."
        } else if prunedPatch != nil || !findings.isEmpty {
            verdict = "ADJUST"
            summary = "Spec is workable (\(BindingMath.inches(pageSize.width)) x \(BindingMath.inches(pageSize.height))\" pages, \(totalPages) pp), with minor tuning recommended before cutting."
        } else {
            verdict = "READY"
            summary = "Balanced hand-binding spec: \(BindingMath.inches(pageSize.width)) x \(BindingMath.inches(pageSize.height))\" pages, \(totalPages) pp, \(BindingMath.inches(rawSpine))\" raw spine, \(BindingMath.inches(caseCloth.width)) x \(BindingMath.inches(caseCloth.height))\" case cloth."
            findings.append("Fold count (\(book.folds)) and \(formatCaliper(book.caliper))\" caliper align cleanly without excessive spine bulk.")
            findings.append("Board square (\(BindingMath.inches(book.overhang))\") and cloth turn-in (\(BindingMath.inches(book.turnIn))\") sit inside workshop tolerances.")
        }

        if let fallbackReason, !fallbackReason.isEmpty {
            findings.append("\(fallbackReason) (Not counted against your daily AI quota.)")
        }

        return BinderyAICritiqueResult(
            inScope: true,
            verdict: verdict,
            summary: summary,
            findings: findings,
            patch: prunedPatch,
            isAIGenerated: false,
            modelName: engineName
        )
    }

    static func answer(question: String, contextBook: BoundBook?) -> String {
        let lower = question.lowercased()
        if let book = contextBook {
            let critique = critique(book: book)
            let notes = critique.findings.prefix(2).joined(separator: " ")
            return "Offline local rules for \(book.name) (\(critique.verdict)): \(critique.summary) \(notes) Enable Cloud AI anytime in Bench → More (gear icon) for live assistant responses."
        }
        if lower.contains("fold") || lower.contains("crack") || lower.contains("spine") {
            return "Local bindery rule: 3 folds (octavo) on stock 0.0055\" or thicker risks head-fold gusseting and cracked fibers. Switch to 2 folds (quarto) or keep 4–6 sheets per signature to minimize fore-edge creep."
        }
        if lower.contains("grain") {
            return "Local bindery rule: paper grain should always run parallel to the book spine so pages turn smoothly and stay flat after gluing. Test by gently flexing a sheet along both axes—the softer bend runs parallel to the grain."
        }
        if lower.contains("turn-in") || lower.contains("cloth") || lower.contains("board") {
            return "Local bindery rule: cut case cloth with a 0.75\" turn-in around the two cover boards plus spine thickness and hinge gaps, and keep board overhang between 0.125\" and 0.1875\" for clean mitered corners."
        }
        if lower.contains("thread") || lower.contains("sew") || lower.contains("stitch") {
            return "Local bindery rule: use 18/3 to 25/3 waxed linen thread for 4–6 sheet signatures, or finer 35/3–40/3 thread when sewing 12+ thin signatures to control spine swell."
        }
        return "Local bindery guidance: use the Sheets, Boards, and Spec Sheet tabs for exact fold, signature, spine, and case-cloth dimensions. You can enable optional Cloud AI anytime in Bench → More (gear icon)."
    }

    private static func formatCaliper(_ value: Double) -> String {
        var text = String(format: "%.4f", BindingMath.round4(value))
        while text.last == "0" {
            text.removeLast()
        }
        if text.last == "." {
            text.removeLast()
        }
        return text
    }
}

@MainActor
final class BinderyAIService: ObservableObject {
    static let dailyLimit = 20
    static let cloudEngineDisplayName = "QuobiZen AI"
    static let aiConsentGrantedKey = "quobizen.ai.consent.granted.v1"
    static let aiConsentVersionKey = "quobizen.ai.consent.version"
    static let currentAIConsentVersion = "2026-12-10-v1"

    @Published private(set) var usedToday: Int = 0
    @Published private(set) var messages: [BinderyAIMessage] = []
    @Published private(set) var isBusy: Bool = false
    @Published private(set) var hasValidAIConsent: Bool = false
    @Published var lastError: String?

    var remainingToday: Int { max(0, Self.dailyLimit - usedToday) }
    var isQuotaExhausted: Bool { remainingToday == 0 }
    var isRemoteConfigured: Bool {
        URL(string: resolvedEndpoint) != nil
    }

    private let quotaStore: BinderyAIQuotaStore
    private let consentDefaults: UserDefaults
    private let endpointOverride: String?
    private let transport: (URLRequest) async throws -> (Data, URLResponse)

    private static let defaultEndpoint = "https://quobizen.com/v1/bindery/critique"

    init() {
        self.quotaStore = BinderyAIQuotaStore(dailyLimit: Self.dailyLimit)
        self.consentDefaults = UserDefaults.standard
        self.endpointOverride = nil
        self.transport = { request in
            try await URLSession.shared.data(for: request)
        }
        self.usedToday = quotaStore.currentCount()
        self.hasValidAIConsent = Self.readValidAIConsent(from: consentDefaults)
    }

    init(
        quotaStore: BinderyAIQuotaStore,
        endpoint: String = "https://quobizen.com/v1/bindery/critique",
        consentDefaults: UserDefaults = .standard,
        transport: @escaping (URLRequest) async throws -> (Data, URLResponse)
    ) {
        self.quotaStore = quotaStore
        self.consentDefaults = consentDefaults
        self.endpointOverride = endpoint
        self.transport = transport
        self.usedToday = quotaStore.currentCount()
        self.hasValidAIConsent = Self.readValidAIConsent(from: consentDefaults)
    }

    private static func readValidAIConsent(from defaults: UserDefaults) -> Bool {
        let granted = defaults.bool(forKey: aiConsentGrantedKey)
        let version = defaults.string(forKey: aiConsentVersionKey)
        return granted && version == currentAIConsentVersion
    }

    func refreshAIConsentState() {
        hasValidAIConsent = Self.readValidAIConsent(from: consentDefaults)
    }

    func grantAIConsent() {
        consentDefaults.set(true, forKey: Self.aiConsentGrantedKey)
        consentDefaults.set(Self.currentAIConsentVersion, forKey: Self.aiConsentVersionKey)
        hasValidAIConsent = true
    }

    func revokeAIConsent() {
        consentDefaults.set(false, forKey: Self.aiConsentGrantedKey)
        consentDefaults.removeObject(forKey: Self.aiConsentVersionKey)
        hasValidAIConsent = false
    }

    func refreshQuotaIfNewDay() {
        usedToday = quotaStore.currentCount()
        refreshAIConsentState()
    }

    func critique(book: BoundBook) async -> BinderyAICritiqueResult {
        refreshQuotaIfNewDay()
        lastError = nil

        guard hasValidAIConsent else {
            return BinderyAILocalRules.critique(
                book: book,
                fallbackReason: "Cloud AI data sharing is off, so local bindery rules ran on this iPhone."
            )
        }

        if isQuotaExhausted {
            let notice = "Daily AI limit reached (\(Self.dailyLimit)/\(Self.dailyLimit)). Resets tomorrow."
            lastError = notice
            return BinderyAICritiqueResult(
                inScope: true,
                verdict: "CAUTION",
                summary: notice,
                findings: ["You have used all \(Self.dailyLimit) AI queries for today. Your quota resets automatically at midnight local time."],
                patch: nil,
                isAIGenerated: false,
                modelName: "Daily Limit"
            )
        }

        guard isRemoteConfigured else {
            return BinderyAILocalRules.critique(
                book: book,
                fallbackReason: "Cloud AI endpoint is unavailable, so local bindery rules ran instead."
            )
        }

        isBusy = true
        defer { isBusy = false }

        do {
            let reply = try await requestCompletion(
                systemPrompt: Self.critiqueSystemPrompt,
                userPrompt: Self.formatBookSpec(book)
            )
            guard let jsonData = BinderyAIJSONExtractor.extractJSONObjectData(from: reply.content) else {
                throw BinderyAIError.invalidJSON
            }
            let decoded = try JSONDecoder().decode(CritiquePayload.self, from: jsonData)
            usedToday = quotaStore.increment()

            let prunedPatch = decoded.patch?.pruned(relativeTo: book)
            let normalizedVerdict = Self.normalizeVerdict(decoded.verdict, hasPatch: prunedPatch != nil)
            let cleanedSummary = decoded.summary.trimmingCharacters(in: .whitespacesAndNewlines)
            let cleanedFindings = decoded.findings
                .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                .filter { !$0.isEmpty }

            return BinderyAICritiqueResult(
                inScope: decoded.inScope,
                verdict: normalizedVerdict,
                summary: cleanedSummary.isEmpty ? "AI bindery critique completed." : cleanedSummary,
                findings: cleanedFindings,
                patch: prunedPatch,
                isAIGenerated: true,
                modelName: reply.engine
            )
        } catch {
            lastError = "Cloud AI unavailable (\(Self.shortError(error))). Showing local bindery rules (not counted)."
            return BinderyAILocalRules.critique(
                book: book,
                fallbackReason: "Cloud AI request failed (\(Self.shortError(error))), so local bindery rules ran instead."
            )
        }
    }

    func ask(question: String, contextBook: BoundBook?) async {
        refreshQuotaIfNewDay()
        let trimmed = question.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        lastError = nil

        if !BinderyAIScopeGuard.isInScope(trimmed, hasContextBook: contextBook != nil) {
            messages.append(
                BinderyAIMessage(
                    question: trimmed,
                    answer: BinderyAIScopeGuard.refusalMessage(for: trimmed),
                    isInScope: false,
                    isAIGenerated: false,
                    modelName: "Scope Guard"
                )
            )
            return
        }

        guard hasValidAIConsent else {
            let localAnswer = BinderyAILocalRules.answer(question: trimmed, contextBook: contextBook)
            messages.append(
                BinderyAIMessage(
                    question: trimmed,
                    answer: localAnswer,
                    isInScope: true,
                    isAIGenerated: false,
                    modelName: BinderyAILocalRules.engineName
                )
            )
            return
        }

        if isQuotaExhausted {
            let notice = BinderyAIScopeGuard.containsChinese(trimmed)
                ? "今日 20 次 AI 配额已用完，将于次日自动重置。"
                : "Daily AI limit reached (\(Self.dailyLimit)/\(Self.dailyLimit)). Resets tomorrow."
            lastError = notice
            messages.append(
                BinderyAIMessage(
                    question: trimmed,
                    answer: notice,
                    isInScope: true,
                    isAIGenerated: false,
                    modelName: "Daily Limit"
                )
            )
            return
        }

        guard isRemoteConfigured else {
            let localAnswer = BinderyAILocalRules.answer(question: trimmed, contextBook: contextBook)
            messages.append(
                BinderyAIMessage(
                    question: trimmed,
                    answer: localAnswer,
                    isInScope: true,
                    isAIGenerated: false,
                    modelName: BinderyAILocalRules.engineName
                )
            )
            return
        }

        isBusy = true
        defer { isBusy = false }

        do {
            var userPrompt = "Question: \(trimmed)"
            if let contextBook {
                userPrompt += "\n\nActive QuobiZen Book Context:\n\(Self.formatBookSpec(contextBook))"
            }
            let reply = try await requestCompletion(
                systemPrompt: Self.askSystemPrompt,
                userPrompt: userPrompt
            )
            let finalAnswer: String
            let inScope: Bool
            if let jsonData = BinderyAIJSONExtractor.extractJSONObjectData(from: reply.content),
               let decoded = try? JSONDecoder().decode(AskPayload.self, from: jsonData) {
                let cleanedAnswer = decoded.answer.trimmingCharacters(in: .whitespacesAndNewlines)
                inScope = decoded.inScope
                if !cleanedAnswer.isEmpty {
                    finalAnswer = cleanedAnswer
                } else if !decoded.inScope {
                    finalAnswer = "QuobiZen AI only answers questions about bookbinding and using QuobiZen."
                } else {
                    finalAnswer = "No answer returned."
                }
            } else {
                let plain = reply.content.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !plain.isEmpty else {
                    throw BinderyAIError.emptyContent
                }
                inScope = true
                finalAnswer = plain
            }
            usedToday = quotaStore.increment()

            messages.append(
                BinderyAIMessage(
                    question: trimmed,
                    answer: finalAnswer,
                    isInScope: inScope,
                    isAIGenerated: true,
                    modelName: reply.engine
                )
            )
        } catch {
            let reason = Self.shortError(error)
            let notice = BinderyAIScopeGuard.containsChinese(trimmed)
                ? "云端 AI 暂时不可用（\(reason)），本次未扣减每日 20 次配额，以下为本地装帧规则参考：\n\(BinderyAILocalRules.answer(question: trimmed, contextBook: contextBook))"
                : "Could not reach QuobiZen AI (\(reason)). Not counted against your daily limit.\n\n\(BinderyAILocalRules.answer(question: trimmed, contextBook: contextBook))"
            lastError = "Cloud AI unavailable (\(reason)). Showing local bindery guidance."
            messages.append(
                BinderyAIMessage(
                    question: trimmed,
                    answer: notice,
                    isInScope: true,
                    isAIGenerated: false,
                    modelName: BinderyAILocalRules.engineName
                )
            )
        }
    }

    func clearHistory() {
        messages = []
        lastError = nil
    }

    // MARK: - Configuration & Networking

    private var resolvedEndpoint: String {
        let raw = endpointOverride ?? ""
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? Self.defaultEndpoint : trimmed
    }

    private func requestCompletion(systemPrompt: String, userPrompt: String) async throws -> (content: String, engine: String) {
        // Transport-level fail-closed guard: never transmit outbound AI payloads without valid versioned user consent.
        guard hasValidAIConsent,
              Self.readValidAIConsent(from: consentDefaults),
              UserDefaults.standard.bool(forKey: Self.aiConsentGrantedKey) || consentDefaults !== UserDefaults.standard else {
            throw BinderyAIError.consentRequired
        }

        guard let url = URL(string: resolvedEndpoint) else {
            throw BinderyAIError.invalidEndpoint
        }

        let payload = CritiqueProxyRequest(
            messages: [
                ChatMessage(role: "system", content: systemPrompt),
                ChatMessage(role: "user", content: userPrompt)
            ],
            maxTokens: 700,
            temperature: 0.2
        )

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 25
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("no-store", forHTTPHeaderField: "Cache-Control")
        request.setValue("granted", forHTTPHeaderField: "X-AI-Consent")
        request.httpBody = try JSONEncoder().encode(payload)

        let (data, response) = try await transport(request)
        guard let http = response as? HTTPURLResponse else {
            throw BinderyAIError.invalidResponse
        }
        guard (200...299).contains(http.statusCode) else {
            throw BinderyAIError.httpStatus(http.statusCode)
        }

        let completion = try JSONDecoder().decode(CritiqueProxyResponse.self, from: data)
        guard completion.ok,
              let content = completion.content?.trimmingCharacters(in: .whitespacesAndNewlines),
              !content.isEmpty else {
            throw BinderyAIError.emptyContent
        }
        return (content: content, engine: Self.cloudEngineDisplayName)
    }

    // MARK: - Prompts & Formatting

    private static let critiqueSystemPrompt = """
    You are QuobiZen AI, a master hand-bookbinding technical auditor inside the QuobiZen iOS app.
    Stay strictly within hand bookbinding specifications and QuobiZen bench calculations.
    Audit folds, paper caliper vs fold creasing, sheets per signature creep, sewing swell, board overhang (squares), and cloth turn-in.
    Write concise, practical workshop English matching the app UI. Keep summary and each finding under 25 words.
    Return STRICT raw JSON only (no markdown fences, no extra text) using this exact schema:
    {"inScope":true,"verdict":"READY|ADJUST|CAUTION","summary":"1-2 concise sentences","findings":["2-4 concrete observations"],"patch":{"folds":null,"sheetsPerSignature":null,"signatureCount":null,"caliper":null,"overhang":null,"turnIn":null}}
    Rules for patch:
    - Set any unchanged field to null.
    - Keep every non-null value within QuobiZen legal bounds: folds 1..3, sheetsPerSignature 2..16, signatureCount 1..40, caliper 0.001..0.02, overhang 0..0.5, turnIn 0.25..1.5.
    """

    private static let askSystemPrompt = """
    You are QuobiZen AI, a specialist assistant strictly limited to hand bookbinding craft and using the QuobiZen iOS app (Books list, Folds, Signature Plan, Spine, Boards, Case Cloth, Sheets to Buy, Sight Bench camera alignment, Book Editor).
    Scope lock: Refuse ANY question unrelated to bookbinding or QuobiZen (coding, stocks/investing, medicine, law, politics, news, romance, gaming, general writing, trivia).
    Language rule: Always reply in the exact same language as the user's question (Chinese question -> Chinese answer; English question -> English answer).
    Brevity rule: Keep the answer practical, plain text (no markdown headers), under 120 English words or 180 Chinese characters.
    Return STRICT raw JSON only (no markdown fences, no extra text) using this exact schema:
    {"inScope":true,"answer":"concise practical answer"}
    If the question is out of scope, return:
    {"inScope":false,"answer":"QuobiZen AI only answers questions about bookbinding and using QuobiZen."}
    """

    private static func formatBookSpec(_ book: BoundBook) -> String {
        let pagesPerSheet = BindingMath.pagesPerSheet(folds: book.folds)
        let page = BindingMath.pageSize(width: book.sheetWidth, height: book.sheetHeight, folds: book.folds)
        let totalSheets = BindingMath.totalSheets(perSignature: book.sheetsPerSignature, signatures: book.signatureCount)
        let totalPages = BindingMath.totalPages(folds: book.folds, perSignature: book.sheetsPerSignature, signatures: book.signatureCount)
        let rawSpine = BindingMath.spineInches(caliper: book.caliper, sheetCount: totalSheets)
        let board = BindingMath.boardSize(pageWidth: page.width, pageHeight: page.height, overhang: book.overhang)
        let caseCloth = BindingMath.caseSize(boardWidth: board.width, boardHeight: board.height, spine: rawSpine, turnIn: book.turnIn)
        let foldLabel = book.folds == 1 ? "Folio" : (book.folds == 2 ? "Quarto" : "Octavo")
        let notes = book.notes.trimmingCharacters(in: .whitespacesAndNewlines)

        return """
        Book: \(book.name) (\(book.status.title))
        Parent Sheet: \(BindingMath.inches(book.sheetWidth)) x \(BindingMath.inches(book.sheetHeight)) in
        Folds: \(book.folds) (\(foldLabel), \(pagesPerSheet) pages/sheet) -> Folded Page: \(BindingMath.inches(page.width)) x \(BindingMath.inches(page.height)) in
        Signatures: \(book.sheetsPerSignature) sheets/signature x \(book.signatureCount) signatures = \(totalSheets) sheets (\(totalPages) pages)
        Paper Caliper: \(String(format: "%.4f", book.caliper)) in -> Raw Spine (excluding thread swell): \(BindingMath.inches(rawSpine)) in
        Board Overhang: \(BindingMath.inches(book.overhang)) in -> Cut Board: \(BindingMath.inches(board.width)) x \(BindingMath.inches(board.height)) in
        Cloth Turn-In: \(BindingMath.inches(book.turnIn)) in -> Case Cloth Cut: \(BindingMath.inches(caseCloth.width)) x \(BindingMath.inches(caseCloth.height)) in
        Notes: \(notes.isEmpty ? "None" : notes)
        """
    }

    private static func normalizeVerdict(_ raw: String, hasPatch: Bool) -> String {
        switch raw.trimmingCharacters(in: .whitespacesAndNewlines).uppercased() {
        case "READY": return "READY"
        case "ADJUST": return "ADJUST"
        case "CAUTION": return "CAUTION"
        default: return hasPatch ? "ADJUST" : "READY"
        }
    }

    private static func shortError(_ error: Error) -> String {
        if let aiError = error as? BinderyAIError {
            return aiError.shortDescription
        }
        if let urlError = error as? URLError {
            switch urlError.code {
            case .timedOut: return "request timed out"
            case .notConnectedToInternet, .networkConnectionLost: return "offline"
            default: return "network error \(urlError.code.rawValue)"
            }
        }
        return "invalid response"
    }

    // MARK: - Wire Models

    private struct CritiqueProxyRequest: Encodable {
        let messages: [ChatMessage]
        let maxTokens: Int
        let temperature: Double

        enum CodingKeys: String, CodingKey {
            case messages
            case maxTokens = "max_tokens"
            case temperature
        }
    }

    private struct ChatMessage: Codable {
        let role: String
        let content: String
    }

    private struct CritiqueProxyResponse: Decodable {
        let ok: Bool
        let content: String?
        let engine: String?
        let error: String?
    }

    private struct CritiquePayload: Decodable {
        let inScope: Bool
        let verdict: String
        let summary: String
        let findings: [String]
        let patch: BinderyAIPatch?
    }

    private struct AskPayload: Decodable {
        let inScope: Bool
        let answer: String
    }

    private enum BinderyAIError: Error {
        case consentRequired
        case invalidEndpoint
        case invalidResponse
        case httpStatus(Int)
        case emptyContent
        case invalidJSON

        var shortDescription: String {
            switch self {
            case .consentRequired: return "consent required"
            case .invalidEndpoint: return "bad endpoint"
            case .invalidResponse: return "bad response"
            case .httpStatus(let code): return "HTTP \(code)"
            case .emptyContent: return "empty response"
            case .invalidJSON: return "malformed JSON"
            }
        }
    }
}
