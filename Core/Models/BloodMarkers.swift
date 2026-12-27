import Foundation

// MARK: - Categories

public enum BloodMarkerCategory: String, Codable, CaseIterable, Sendable, Identifiable {
    case heart
    case metabolic
    case inflammation
    case hormones
    case nutrients
    case liverKidney
    case bloodCount

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .heart: return "Heart Health"
        case .metabolic: return "Metabolic"
        case .inflammation: return "Inflammation"
        case .hormones: return "Hormones"
        case .nutrients: return "Nutrients"
        case .liverKidney: return "Liver & Kidney"
        case .bloodCount: return "Blood Count"
        }
    }

    public var symbol: String {
        switch self {
        case .heart: return "heart.fill"
        case .metabolic: return "bolt.fill"
        case .inflammation: return "flame.fill"
        case .hormones: return "waveform.path.ecg"
        case .nutrients: return "leaf.fill"
        case .liverKidney: return "cross.vial.fill"
        case .bloodCount: return "drop.fill"
        }
    }
}

// MARK: - Ranges & status

public struct MarkerRange: Sendable {
    public let optimalLow: Double?
    public let optimalHigh: Double?
    public let referenceLow: Double?
    public let referenceHigh: Double?

    public init(
        optimalLow: Double? = nil,
        optimalHigh: Double? = nil,
        referenceLow: Double? = nil,
        referenceHigh: Double? = nil
    ) {
        self.optimalLow = optimalLow
        self.optimalHigh = optimalHigh
        self.referenceLow = referenceLow
        self.referenceHigh = referenceHigh
    }
}

public enum BloodMarkerStatus: String, Sendable {
    case optimal
    case borderline
    case outOfRange

    public var label: String {
        switch self {
        case .optimal: return "Optimal"
        case .borderline: return "Borderline"
        case .outOfRange: return "Out of range"
        }
    }

    /// Lower rank = needs more attention (used for sorting).
    public var attentionRank: Int {
        switch self {
        case .outOfRange: return 0
        case .borderline: return 1
        case .optimal: return 2
        }
    }
}

// MARK: - Definition

public struct BloodMarkerDefinition: Identifiable, Sendable {
    public let id: String
    public let name: String
    public let category: BloodMarkerCategory
    public let unit: String
    public let decimals: Int
    public let explanation: String
    /// Default adult range, also used when profile sex is not specified.
    public let range: MarkerRange
    public let maleRange: MarkerRange?
    public let femaleRange: MarkerRange?

    public init(
        id: String,
        name: String,
        category: BloodMarkerCategory,
        unit: String,
        decimals: Int = 1,
        explanation: String,
        range: MarkerRange,
        maleRange: MarkerRange? = nil,
        femaleRange: MarkerRange? = nil
    ) {
        self.id = id
        self.name = name
        self.category = category
        self.unit = unit
        self.decimals = decimals
        self.explanation = explanation
        self.range = range
        self.maleRange = maleRange
        self.femaleRange = femaleRange
    }

    public var isSexSpecific: Bool {
        maleRange != nil || femaleRange != nil
    }

    public func range(for sex: BiologicalSex) -> MarkerRange {
        switch sex {
        case .male: return maleRange ?? range
        case .female: return femaleRange ?? range
        case .unspecified: return range
        }
    }

    public func status(for value: Double, sex: BiologicalSex = .unspecified) -> BloodMarkerStatus {
        let r = range(for: sex)
        if let low = r.referenceLow, value < low { return .outOfRange }
        if let high = r.referenceHigh, value > high { return .outOfRange }
        if let low = r.optimalLow, value < low { return .borderline }
        if let high = r.optimalHigh, value > high { return .borderline }
        return .optimal
    }

    public func optimalRangeText(for sex: BiologicalSex = .unspecified) -> String {
        let r = range(for: sex)
        return Self.rangeText(low: r.optimalLow, high: r.optimalHigh, decimals: decimals, unit: unit)
    }

    public func referenceRangeText(for sex: BiologicalSex = .unspecified) -> String {
        let r = range(for: sex)
        return Self.rangeText(low: r.referenceLow, high: r.referenceHigh, decimals: decimals, unit: unit)
    }

    public static func formatValue(_ value: Double, decimals: Int) -> String {
        String(format: decimals == 0 ? "%.0f" : (decimals == 1 ? "%.1f" : "%.2f"), value)
    }

    private static func rangeText(low: Double?, high: Double?, decimals: Int, unit: String) -> String {
        let suffix = unit.isEmpty ? "" : " \(unit)"
        if let low, let high {
            return "\(formatValue(low, decimals: decimals))–\(formatValue(high, decimals: decimals))\(suffix)"
        }
        if let low {
            return "≥ \(formatValue(low, decimals: decimals))\(suffix)"
        }
        if let high {
            return "≤ \(formatValue(high, decimals: decimals))\(suffix)"
        }
        return "—"
    }
}

// MARK: - Catalog

public enum BloodMarkerCatalog {
    private static func r(
        _ optimalLow: Double?,
        _ optimalHigh: Double?,
        _ referenceLow: Double?,
        _ referenceHigh: Double?
    ) -> MarkerRange {
        MarkerRange(
            optimalLow: optimalLow,
            optimalHigh: optimalHigh,
            referenceLow: referenceLow,
            referenceHigh: referenceHigh
        )
    }

    public static let all: [BloodMarkerDefinition] = [
        // Heart health
        BloodMarkerDefinition(
            id: "apob",
            name: "ApoB",
            category: .heart,
            unit: "mg/dL",
            decimals: 0,
            explanation: "Apolipoprotein B counts the cholesterol-carrying particles that can build up in artery walls. Lower is generally better for long-term heart risk.",
            range: r(nil, 90, nil, 100)
        ),
        BloodMarkerDefinition(
            id: "ldl",
            name: "LDL Cholesterol",
            category: .heart,
            unit: "mg/dL",
            decimals: 0,
            explanation: "Often called “bad” cholesterol. Lower levels reduce the long-term risk of plaque building up in arteries.",
            range: r(nil, 100, nil, 130)
        ),
        BloodMarkerDefinition(
            id: "hdl",
            name: "HDL Cholesterol",
            category: .heart,
            unit: "mg/dL",
            decimals: 0,
            explanation: "Often called “good” cholesterol. It helps carry cholesterol away from arteries; higher is generally better.",
            range: r(50, nil, 40, nil),
            maleRange: r(50, nil, 40, nil),
            femaleRange: r(60, nil, 50, nil)
        ),
        BloodMarkerDefinition(
            id: "triglycerides",
            name: "Triglycerides",
            category: .heart,
            unit: "mg/dL",
            decimals: 0,
            explanation: "A type of blood fat used for energy. High levels are linked with heart risk and can reflect alcohol, refined carbs or insulin resistance.",
            range: r(nil, 100, nil, 150)
        ),
        BloodMarkerDefinition(
            id: "totalCholesterol",
            name: "Total Cholesterol",
            category: .heart,
            unit: "mg/dL",
            decimals: 0,
            explanation: "The combined amount of cholesterol carried in LDL, HDL and other particles. Context with LDL and HDL matters more than this number alone.",
            range: r(120, 200, 100, 240)
        ),
        BloodMarkerDefinition(
            id: "lpa",
            name: "Lp(a)",
            category: .heart,
            unit: "nmol/L",
            decimals: 0,
            explanation: "Lipoprotein(a) is a largely genetic cholesterol particle. Higher levels add to heart risk independently of LDL.",
            range: r(nil, 75, nil, 125)
        ),

        // Metabolic
        BloodMarkerDefinition(
            id: "glucose",
            name: "Fasting Glucose",
            category: .metabolic,
            unit: "mg/dL",
            decimals: 0,
            explanation: "Blood sugar after an overnight fast. It is one of the earliest signals of how well your body handles glucose.",
            range: r(70, 90, 60, 100)
        ),
        BloodMarkerDefinition(
            id: "hba1c",
            name: "HbA1c",
            category: .metabolic,
            unit: "%",
            decimals: 1,
            explanation: "Reflects average blood sugar over the last two to three months. Higher values indicate more glucose exposure over time.",
            range: r(4.5, 5.3, 4.0, 5.6)
        ),
        BloodMarkerDefinition(
            id: "insulin",
            name: "Fasting Insulin",
            category: .metabolic,
            unit: "µIU/mL",
            decimals: 1,
            explanation: "Insulin lets cells take up glucose. A high fasting level can signal insulin resistance even when glucose still looks normal.",
            range: r(2, 8, nil, 19)
        ),
        BloodMarkerDefinition(
            id: "tsh",
            name: "TSH",
            category: .metabolic,
            unit: "µIU/mL",
            decimals: 2,
            explanation: "Thyroid-stimulating hormone tells the thyroid how hard to work. It is the main screening marker for an under- or over-active thyroid.",
            range: r(0.5, 2.5, 0.4, 4.0)
        ),
        BloodMarkerDefinition(
            id: "freeT4",
            name: "Free T4",
            category: .metabolic,
            unit: "ng/dL",
            decimals: 1,
            explanation: "The active free portion of thyroxine, the main thyroid hormone. Read together with TSH to understand thyroid function.",
            range: r(1.0, 1.5, 0.8, 1.8)
        ),

        // Inflammation
        BloodMarkerDefinition(
            id: "hscrp",
            name: "hs-CRP",
            category: .inflammation,
            unit: "mg/L",
            decimals: 1,
            explanation: "High-sensitivity C-reactive protein is a general marker of low-grade inflammation. It can rise with infection, poor sleep, stress or training load.",
            range: r(nil, 1.0, nil, 3.0)
        ),
        BloodMarkerDefinition(
            id: "homocysteine",
            name: "Homocysteine",
            category: .inflammation,
            unit: "µmol/L",
            decimals: 1,
            explanation: "An amino acid by-product tied to B-vitamin status and vascular health. Elevated levels are often discussed with folate, B12 and B6.",
            range: r(5, 9, 4, 15)
        ),

        // Hormones
        BloodMarkerDefinition(
            id: "totalTestosterone",
            name: "Total Testosterone",
            category: .hormones,
            unit: "ng/dL",
            decimals: 0,
            explanation: "The main male sex hormone, also present in smaller amounts in women. It supports muscle, bone, mood and energy; ranges differ strongly by sex.",
            range: r(300, 900, 100, 1000),
            maleRange: r(500, 900, 300, 1000),
            femaleRange: r(30, 70, 15, 75)
        ),
        BloodMarkerDefinition(
            id: "freeTestosterone",
            name: "Free Testosterone",
            category: .hormones,
            unit: "pg/mL",
            decimals: 1,
            explanation: "The small fraction of testosterone not bound to proteins, and therefore available to tissues. Ranges differ strongly by sex.",
            range: r(6, 25, 0.3, 30),
            maleRange: r(10, 25, 6.5, 30),
            femaleRange: r(0.8, 2.5, 0.3, 3.5)
        ),
        BloodMarkerDefinition(
            id: "cortisol",
            name: "Cortisol (AM)",
            category: .hormones,
            unit: "µg/dL",
            decimals: 1,
            explanation: "The main stress hormone, normally highest in the morning. Timing matters: compare with the lab’s collection time.",
            range: r(10, 18, 6, 23)
        ),
        BloodMarkerDefinition(
            id: "dheaS",
            name: "DHEA-S",
            category: .hormones,
            unit: "µg/dL",
            decimals: 0,
            explanation: "An adrenal hormone used as a precursor for sex hormones. Levels decline with age and differ by sex.",
            range: r(100, 450, 35, 500),
            maleRange: r(200, 450, 100, 500),
            femaleRange: r(100, 300, 35, 430)
        ),
        BloodMarkerDefinition(
            id: "estradiol",
            name: "Estradiol",
            category: .hormones,
            unit: "pg/mL",
            decimals: 1,
            explanation: "The main estrogen. In women levels change widely across the menstrual cycle; in men it helps regulate bone and sexual health.",
            range: r(10, 60, 5, 80),
            maleRange: r(10, 40, 10, 50),
            femaleRange: r(50, 250, 30, 400)
        ),

        // Nutrients
        BloodMarkerDefinition(
            id: "vitaminD",
            name: "Vitamin D (25-OH)",
            category: .nutrients,
            unit: "ng/mL",
            decimals: 0,
            explanation: "A hormone-like vitamin involved in bone, muscle and immune health. Low levels are common with limited sun exposure.",
            range: r(40, 70, 30, 100)
        ),
        BloodMarkerDefinition(
            id: "b12",
            name: "Vitamin B12",
            category: .nutrients,
            unit: "pg/mL",
            decimals: 0,
            explanation: "Needed for red blood cells and nerve function. Low levels can cause fatigue, tingling and cognitive changes.",
            range: r(400, 900, 200, 1100)
        ),
        BloodMarkerDefinition(
            id: "folate",
            name: "Folate",
            category: .nutrients,
            unit: "ng/mL",
            decimals: 1,
            explanation: "A B vitamin important for DNA repair and red blood cell production. It works closely with vitamin B12.",
            range: r(10, nil, 4.4, nil)
        ),
        BloodMarkerDefinition(
            id: "ferritin",
            name: "Ferritin",
            category: .nutrients,
            unit: "ng/mL",
            decimals: 0,
            explanation: "The main storage form of iron. Low ferritin suggests depleted iron stores; very high levels can reflect inflammation.",
            range: r(50, 300, 15, 400),
            maleRange: r(100, 300, 30, 400),
            femaleRange: r(40, 150, 15, 200)
        ),
        BloodMarkerDefinition(
            id: "iron",
            name: "Serum Iron",
            category: .nutrients,
            unit: "µg/dL",
            decimals: 0,
            explanation: "The amount of iron circulating in blood at the time of the draw. It varies through the day and is best read with ferritin.",
            range: r(80, 140, 60, 170)
        ),

        // Liver & kidney
        BloodMarkerDefinition(
            id: "alt",
            name: "ALT",
            category: .liverKidney,
            unit: "U/L",
            decimals: 0,
            explanation: "Alanine aminotransferase is a liver enzyme. It can rise with fatty liver, alcohol, medications or recent hard training.",
            range: r(10, 25, 7, 40)
        ),
        BloodMarkerDefinition(
            id: "ast",
            name: "AST",
            category: .liverKidney,
            unit: "U/L",
            decimals: 0,
            explanation: "Aspartate aminotransferase is found in liver and muscle. It helps interpret liver and muscle stress alongside ALT.",
            range: r(10, 25, 7, 40)
        ),
        BloodMarkerDefinition(
            id: "ggt",
            name: "GGT",
            category: .liverKidney,
            unit: "U/L",
            decimals: 0,
            explanation: "A liver and bile-duct enzyme that is sensitive to alcohol and bile flow. Useful context with ALT and AST.",
            range: r(8, 30, 5, 50)
        ),
        BloodMarkerDefinition(
            id: "albumin",
            name: "Albumin",
            category: .liverKidney,
            unit: "g/dL",
            decimals: 1,
            explanation: "The main protein made by the liver. It helps keep fluid in blood vessels and reflects liver and nutritional status.",
            range: r(4.2, 5.0, 3.5, 5.2)
        ),
        BloodMarkerDefinition(
            id: "creatinine",
            name: "Creatinine",
            category: .liverKidney,
            unit: "mg/dL",
            decimals: 2,
            explanation: "A waste product of muscle breakdown cleared by the kidneys. Higher values can indicate reduced kidney filtration.",
            range: r(0.7, 1.1, 0.6, 1.3),
            maleRange: r(0.8, 1.1, 0.7, 1.3),
            femaleRange: r(0.6, 0.95, 0.6, 1.1)
        ),
        BloodMarkerDefinition(
            id: "egfr",
            name: "eGFR",
            category: .liverKidney,
            unit: "mL/min/1.73m²",
            decimals: 0,
            explanation: "An estimate of how much blood the kidneys filter each minute. Higher is generally better; it is calculated from creatinine and age.",
            range: r(90, nil, 60, nil)
        ),
        BloodMarkerDefinition(
            id: "bun",
            name: "BUN",
            category: .liverKidney,
            unit: "mg/dL",
            decimals: 0,
            explanation: "Blood urea nitrogen is a waste product cleared by the kidneys. It can also rise with dehydration or a high-protein diet.",
            range: r(10, 18, 7, 20)
        ),

        // Blood count
        BloodMarkerDefinition(
            id: "hemoglobin",
            name: "Hemoglobin",
            category: .bloodCount,
            unit: "g/dL",
            decimals: 1,
            explanation: "The oxygen-carrying protein in red blood cells. Low levels can indicate anemia; high levels can reflect dehydration or altitude.",
            range: r(12.5, 17.0, 12.0, 17.5),
            maleRange: r(14.5, 17.0, 13.5, 17.5),
            femaleRange: r(12.5, 15.0, 12.0, 15.5)
        ),
        BloodMarkerDefinition(
            id: "hematocrit",
            name: "Hematocrit",
            category: .bloodCount,
            unit: "%",
            decimals: 0,
            explanation: "The percentage of blood volume made up of red blood cells. It tracks with hemoglobin and hydration.",
            range: r(38, 49, 36, 52),
            maleRange: r(43, 49, 41, 52),
            femaleRange: r(38, 44, 36, 47)
        ),
        BloodMarkerDefinition(
            id: "wbc",
            name: "White Blood Cells",
            category: .bloodCount,
            unit: "K/µL",
            decimals: 1,
            explanation: "Immune cells that fight infection. Higher counts often mean an active infection, inflammation or stress response.",
            range: r(4.5, 8.0, 4.0, 11.0)
        ),
        BloodMarkerDefinition(
            id: "platelets",
            name: "Platelets",
            category: .bloodCount,
            unit: "K/µL",
            decimals: 0,
            explanation: "Cell fragments that help blood clot. They can shift with inflammation, iron status and some infections.",
            range: r(200, 350, 150, 450)
        )
    ]

    private static let byID: [String: BloodMarkerDefinition] = Dictionary(
        uniqueKeysWithValues: all.map { ($0.id, $0) }
    )

    public static func marker(id: String) -> BloodMarkerDefinition? {
        byID[id]
    }

    public static func markers(in category: BloodMarkerCategory) -> [BloodMarkerDefinition] {
        all.filter { $0.category == category }
    }
}

// MARK: - Panels

public struct BloodTestPanel: Codable, Identifiable, Sendable {
    public var id: String
    /// Test date as "yyyy-MM-dd".
    public var date: String
    public var labName: String
    public var notes: String
    /// Marker id → measured value in the marker's catalog unit.
    public var values: [String: Double]

    public init(
        id: String = UUID().uuidString,
        date: String,
        labName: String = "",
        notes: String = "",
        values: [String: Double] = [:]
    ) {
        self.id = id
        self.date = date
        self.labName = labName
        self.notes = notes
        self.values = values
    }

    public var markerCount: Int { values.count }
}

public final class BloodTestStore {
    public private(set) var panels: [BloodTestPanel] = []
    public let fileURL: URL

    public init(directory: URL, filename: String = "bloodtests.json") {
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        self.fileURL = directory.appendingPathComponent(filename)
        load()
    }

    public func load() {
        guard let data = try? Data(contentsOf: fileURL),
              let decoded = try? JSONDecoder().decode([BloodTestPanel].self, from: data) else { return }
        panels = decoded
    }

    @discardableResult
    public func save() -> Bool {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        guard let data = try? encoder.encode(panels) else { return false }
        do {
            try data.write(to: fileURL, options: .atomic)
            return true
        } catch {
            return false
        }
    }

    public var sortedPanels: [BloodTestPanel] {
        panels.sorted { a, b in
            if a.date != b.date { return a.date < b.date }
            return a.id < b.id
        }
    }

    public func upsert(_ panel: BloodTestPanel) {
        if let index = panels.firstIndex(where: { $0.id == panel.id }) {
            panels[index] = panel
        } else {
            panels.append(panel)
        }
    }

    public func delete(id: String) {
        panels.removeAll { $0.id == id }
    }

    public func replaceAll(_ newPanels: [BloodTestPanel]) {
        panels = newPanels
    }

    public func wipe() {
        panels = []
        try? FileManager.default.removeItem(at: fileURL)
    }
}
