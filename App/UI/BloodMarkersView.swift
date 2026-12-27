import SwiftUI

struct BloodMarkersView: View {
    @Environment(AppModel.self) private var model
    @State private var showAdd = false
    @State private var editingPanel: BloodTestPanel?

    private var summary: BloodMarkerSummary? { model.bloodSummary }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                if let summary, !summary.results.isEmpty {
                    heroCard(summary)
                    if !summary.attentionResults.isEmpty {
                        attentionCard(summary)
                    }
                    ForEach(BloodMarkerCategory.allCases) { category in
                        let results = summary.results(in: category)
                        if !results.isEmpty {
                            categoryCard(category: category, results: results)
                        }
                    }
                    panelsCard()
                } else {
                    emptyCard
                }
                disclaimer
            }
            .padding(.horizontal, 15)
            .padding(.top, 8)
            .padding(.bottom, 26)
        }
        .toneScreen()
        .navigationTitle("Blood Test Markers")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showAdd = true
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 14, weight: .bold))
                }
                .accessibilityLabel("Add blood test")
            }
        }
        .sheet(isPresented: $showAdd) {
            BloodPanelEditorView(existing: nil)
        }
        .sheet(item: $editingPanel) { panel in
            BloodPanelEditorView(existing: panel)
        }
    }

    // MARK: - Empty

    private var emptyCard: some View {
        SectionCard(
            "Blood Test Markers",
            subtitle: "Record lab results manually and compare each marker with common optimal and standard reference ranges.",
            accent: Theme.pink
        ) {
            VStack(spacing: 12) {
                EmptyDataHint(text: "No blood tests logged yet. Add your latest lab panel — ApoB, LDL, HbA1c, hs-CRP, vitamin D, testosterone and more.")
                addButton(title: "ADD BLOOD TEST") {
                    showAdd = true
                }
            }
        }
    }

    // MARK: - Hero

    private func heroCard(_ s: BloodMarkerSummary) -> some View {
        let accent: Color = s.outOfRangeCount > 0 ? Theme.red : (s.borderlineCount > 0 ? Theme.yellow : Theme.green)
        let statusTitle: String
        if s.outOfRangeCount > 0 {
            statusTitle = "Markers need attention"
        } else if s.borderlineCount > 0 {
            statusTitle = "Some markers to watch"
        } else {
            statusTitle = "All markers optimal"
        }

        return HeroCard(accent: accent) {
            VStack(spacing: 14) {
                HStack {
                    Text("BLOOD TEST MARKERS")
                        .font(Theme.label(10, .heavy))
                        .kerning(1.7)
                        .foregroundStyle(Theme.textSecondary)
                    Spacer()
                    if let date = s.lastPanelDate {
                        PillBadge(text: "Last test \(Fmt.dayShort(date))", color: accent)
                    }
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text(statusTitle)
                        .font(Theme.display(27, .heavy))
                        .foregroundStyle(Theme.textPrimary)
                        .lineLimit(2)
                        .minimumScaleFactor(0.75)
                    Text("\(s.optimalCount) of \(s.results.count) tracked markers in the optimal range · \(s.panelCount) panel\(s.panelCount == 1 ? "" : "s")")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Theme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                HStack(spacing: 8) {
                    StatTile(label: "Optimal", value: "\(s.optimalCount)", sub: "markers", color: Theme.green)
                    StatTile(label: "Borderline", value: "\(s.borderlineCount)", sub: "watch", color: Theme.yellow)
                    StatTile(label: "Out of range", value: "\(s.outOfRangeCount)", sub: "flagged", color: Theme.red)
                }

                addButton(title: "ADD TEST") {
                    showAdd = true
                }
            }
        }
    }

    private func addButton(title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 7) {
                Image(systemName: "plus.circle.fill")
                Text(title)
                    .font(Theme.label(11, .heavy))
                    .kerning(1.2)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(Capsule().fill(Theme.teal.opacity(0.16)))
            .overlay(Capsule().stroke(Theme.teal.opacity(0.55), lineWidth: 1))
            .foregroundStyle(Theme.teal)
        }
        .buttonStyle(.plain)
    }

    // MARK: - Attention

    private func attentionCard(_ s: BloodMarkerSummary) -> some View {
        SectionCard(
            "Needs Attention",
            subtitle: "Out-of-range and borderline markers, most important first.",
            accent: Theme.yellow
        ) {
            markerRows(s.attentionResults)
        }
    }

    // MARK: - Categories

    private func categoryCard(category: BloodMarkerCategory, results: [BloodMarkerResult]) -> some View {
        SectionCard(
            category.label,
            subtitle: "\(results.count) marker\(results.count == 1 ? "" : "s") tracked",
            accent: Theme.bloodCategoryColor(category)
        ) {
            markerRows(results)
        }
    }

    @ViewBuilder
    private func markerRows(_ results: [BloodMarkerResult]) -> some View {
        VStack(spacing: 0) {
            ForEach(results.indices, id: \.self) { index in
                NavigationLink {
                    BloodMarkerDetailView(result: results[index])
                } label: {
                    markerRow(results[index])
                }
                .buttonStyle(.plain)
                if index < results.count - 1 {
                    Rectangle()
                        .fill(Theme.hairline.opacity(0.8))
                        .frame(height: 1)
                }
            }
        }
    }

    private func markerRow(_ result: BloodMarkerResult) -> some View {
        let def = result.definition
        let statusColor = Theme.bloodStatusColor(result.status)
        return HStack(alignment: .center, spacing: 10) {
            VStack(alignment: .leading, spacing: 5) {
                Text(def.name)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Theme.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                HStack(spacing: 6) {
                    PillBadge(text: result.status.label, color: statusColor)
                    if let delta = result.delta, abs(delta) > 0.0001 {
                        Text("\(Fmt.signed(delta, digits: def.decimals)) vs prior")
                            .font(Theme.label(9, .semibold))
                            .foregroundStyle(Theme.textTertiary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }
                }
            }
            Spacer(minLength: 4)
            VStack(alignment: .trailing, spacing: 4) {
                HStack(alignment: .firstTextBaseline, spacing: 3) {
                    Text(BloodMarkerDefinition.formatValue(result.latest.value, decimals: def.decimals))
                        .font(Theme.display(18, .bold))
                        .monospacedDigit()
                        .foregroundStyle(statusColor)
                    Text(def.unit)
                        .font(Theme.label(8, .bold))
                        .foregroundStyle(Theme.textTertiary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
                Text("Optimal \(def.optimalRangeText(for: model.sex))")
                    .font(Theme.label(9, .semibold))
                    .foregroundStyle(Theme.textTertiary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            Image(systemName: "chevron.right")
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(Theme.textTertiary)
        }
        .padding(.vertical, 7)
        .contentShape(Rectangle())
    }

    // MARK: - Panel history

    private func panelsCard() -> some View {
        let panels = model.bloodPanels.sorted { $0.date > $1.date }
        return SectionCard(
            "Test History",
            subtitle: "Tap a panel to edit or delete it.",
            accent: Theme.accent
        ) {
            VStack(spacing: 0) {
                ForEach(panels) { panel in
                    Button {
                        editingPanel = panel
                    } label: {
                        HStack(spacing: 10) {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(Fmt.dayTitle(panel.date))
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(Theme.textPrimary)
                                Text("\(panel.date) · \(panel.labName.isEmpty ? "Lab panel" : panel.labName) · \(panel.markerCount) markers")
                                    .font(Theme.label(9, .semibold))
                                    .foregroundStyle(Theme.textSecondary)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.75)
                            }
                            Spacer(minLength: 8)
                            Image(systemName: "square.and.pencil")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(Theme.accent)
                        }
                        .padding(.vertical, 9)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    if panel.id != panels.last?.id {
                        Rectangle()
                            .fill(Theme.hairline.opacity(0.8))
                            .frame(height: 1)
                    }
                }
            }
        }
    }

    // MARK: - Disclaimer

    private var disclaimer: some View {
        Text("Reference ranges are common adult optimal/standard ranges for education only and vary by lab, age and sex. Tone is not a medical device; discuss flagged results with your clinician.")
            .font(.system(size: 10, weight: .medium))
            .foregroundStyle(Theme.textTertiary)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 8)
            .padding(.top, 2)
    }
}

// MARK: - Marker detail

struct BloodMarkerDetailView: View {
    @Environment(AppModel.self) private var model
    let result: BloodMarkerResult

    private var def: BloodMarkerDefinition { result.definition }
    private var statusColor: Color { Theme.bloodStatusColor(result.status) }
    private var categoryColor: Color { Theme.bloodCategoryColor(def.category) }
    private var points: [ChartPoint] {
        result.history.compactMap { ChartPoint(key: $0.date, value: $0.value) }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                summaryCard
                historyCard
                contextCard
            }
            .padding(.horizontal, 15)
            .padding(.top, 8)
            .padding(.bottom, 26)
        }
        .toneScreen()
        .navigationTitle(def.name)
        .navigationBarTitleDisplayMode(.inline)
    }

    private var summaryCard: some View {
        HeroCard(accent: statusColor) {
            VStack(spacing: 14) {
                HStack {
                    HStack(spacing: 6) {
                        Image(systemName: def.category.symbol)
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(categoryColor)
                        Text(def.category.label.uppercased())
                            .font(Theme.label(10, .heavy))
                            .kerning(1.3)
                            .foregroundStyle(Theme.textSecondary)
                    }
                    Spacer()
                    PillBadge(text: result.status.label, color: statusColor)
                }

                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(BloodMarkerDefinition.formatValue(result.latest.value, decimals: def.decimals))
                        .font(Theme.display(54, .black))
                        .monospacedDigit()
                        .foregroundStyle(Theme.textPrimary)
                    Text(def.unit)
                        .font(Theme.label(11, .bold))
                        .foregroundStyle(Theme.textSecondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                    Spacer(minLength: 6)
                    VStack(alignment: .trailing, spacing: 3) {
                        Text("LATEST")
                            .font(Theme.label(8, .heavy))
                            .kerning(1.0)
                            .foregroundStyle(Theme.textSecondary)
                        Text(Fmt.dayShort(result.latest.date))
                            .font(Theme.display(15, .bold))
                            .foregroundStyle(Theme.textPrimary)
                        if let delta = result.delta, abs(delta) > 0.0001 {
                            Text("\(Fmt.signed(delta, digits: def.decimals)) vs previous")
                                .font(Theme.label(9, .semibold))
                                .foregroundStyle(Theme.textSecondary)
                                .lineLimit(1)
                                .minimumScaleFactor(0.75)
                        }
                    }
                }

                VStack(spacing: 10) {
                    InfoRow(
                        label: "Optimal range",
                        value: def.optimalRangeText(for: model.sex),
                        color: Theme.green
                    )
                    InfoRow(
                        label: "Standard reference",
                        value: def.referenceRangeText(for: model.sex),
                        color: Theme.textPrimary
                    )
                }

                if def.isSexSpecific {
                    HStack(spacing: 7) {
                        Image(systemName: "person.fill")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(Theme.accent)
                        Text("Ranges tailored to profile sex: \(model.sex.label). Change it in Settings to update.")
                            .font(.system(size: 10.5, weight: .semibold))
                            .foregroundStyle(Theme.textSecondary)
                        Spacer(minLength: 0)
                    }
                }
            }
        }
    }

    private var historyCard: some View {
        let readings = Array(result.history.reversed())
        return SectionCard(
            "Trend",
            subtitle: "\(result.history.count) reading\(result.history.count == 1 ? "" : "s") across recorded panels.",
            accent: statusColor
        ) {
            VStack(alignment: .leading, spacing: 12) {
                if points.count >= 2 {
                    LineChartView(points: points, color: statusColor, height: 150)
                } else {
                    EmptyDataHint(text: "Add another panel containing this marker to see a trend.")
                }

                ForEach(readings.indices, id: \.self) { index in
                    let point = readings[index]
                    let pointStatus = def.status(for: point.value, sex: model.sex)
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text(Fmt.dayTitle(point.date))
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(Theme.textPrimary)
                            .lineLimit(1)
                        Text(point.date)
                            .font(Theme.label(9, .semibold))
                            .foregroundStyle(Theme.textTertiary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                        Spacer(minLength: 6)
                        Text("\(BloodMarkerDefinition.formatValue(point.value, decimals: def.decimals)) \(def.unit)")
                            .font(Theme.display(14, .bold))
                            .monospacedDigit()
                            .foregroundStyle(Theme.textPrimary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                        Text(pointStatus.label)
                            .font(Theme.label(9, .heavy))
                            .foregroundStyle(Theme.bloodStatusColor(pointStatus))
                            .frame(width: 76, alignment: .trailing)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                    }
                    if index < readings.count - 1 {
                        Rectangle()
                            .fill(Theme.hairline.opacity(0.8))
                            .frame(height: 1)
                    }
                }
            }
        }
    }

    private var contextCard: some View {
        SectionCard("What This Marker Means", accent: categoryColor) {
            VStack(alignment: .leading, spacing: 10) {
                Text(def.explanation)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Theme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                Text("Optimal and reference ranges are common adult values for education only; labs differ. A single flagged value is not a diagnosis — discuss persistent or out-of-range results with your clinician.")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(Theme.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

// MARK: - Add / edit panel

struct BloodPanelEditorView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var confirmDelete = false

    let existing: BloodTestPanel?
    @State private var date: Date
    @State private var labName: String
    @State private var notes: String
    @State private var values: [String: String]

    init(existing: BloodTestPanel?) {
        self.existing = existing
        let initialDate = existing.flatMap { DayKey.date(from: $0.date) } ?? Date()
        _date = State(initialValue: initialDate)
        _labName = State(initialValue: existing?.labName ?? "")
        _notes = State(initialValue: existing?.notes ?? "")
        var initial: [String: String] = [:]
        if let existing {
            for (id, value) in existing.values {
                let decimals = BloodMarkerCatalog.marker(id: id)?.decimals ?? 1
                initial[id] = BloodMarkerDefinition.formatValue(value, decimals: decimals)
            }
        }
        _values = State(initialValue: initial)
    }

    private var parsedValues: [String: Double] {
        var result: [String: Double] = [:]
        for (id, raw) in values {
            let cleaned = raw
                .trimmingCharacters(in: .whitespacesAndNewlines)
                .replacingOccurrences(of: ",", with: ".")
            guard !cleaned.isEmpty, let value = Double(cleaned), value.isFinite else { continue }
            result[id] = value
        }
        return result
    }

    private var dateRange: ClosedRange<Date> {
        Date(timeIntervalSince1970: 0)...Date()
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    detailsCard
                    ForEach(BloodMarkerCategory.allCases) { category in
                        categoryCard(category)
                    }
                    saveArea
                }
                .padding(.horizontal, 15)
                .padding(.top, 8)
                .padding(.bottom, 30)
            }
            .background(Theme.bg.ignoresSafeArea())
            .navigationTitle(existing == nil ? "Add Blood Test" : "Edit Blood Test")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
        .preferredColorScheme(.dark)
        .confirmationDialog("Delete this blood test panel?", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Delete", role: .destructive) {
                if let existing {
                    model.deleteBloodPanel(id: existing.id)
                }
                dismiss()
            }
            Button("Cancel", role: .cancel) {}
        }
    }

    private var detailsCard: some View {
        SectionCard("Test Details", subtitle: "Enter only the markers your lab reported — blanks are ignored.", accent: Theme.teal) {
            VStack(spacing: 10) {
                DatePicker("Test date", selection: $date, in: dateRange, displayedComponents: .date)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Theme.textPrimary)
                textField("Lab or provider (optional)", text: $labName)
                textField("Notes (optional)", text: $notes)
            }
        }
    }

    private func textField(_ placeholder: String, text: Binding<String>) -> some View {
        TextField(placeholder, text: text)
            .font(.system(size: 13, weight: .medium))
            .foregroundStyle(Theme.textPrimary)
            .padding(.horizontal, 11)
            .padding(.vertical, 10)
            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Theme.cardElevated.opacity(0.75)))
            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(Theme.stroke.opacity(0.6), lineWidth: 1))
    }

    private func categoryCard(_ category: BloodMarkerCategory) -> some View {
        let markers = BloodMarkerCatalog.markers(in: category)
        return SectionCard(category.label, accent: Theme.bloodCategoryColor(category)) {
            VStack(spacing: 10) {
                ForEach(markers) { def in
                    HStack(alignment: .center, spacing: 8) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(def.name)
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(Theme.textPrimary)
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                            Text("Optimal \(def.optimalRangeText(for: model.sex))")
                                .font(Theme.label(8, .semibold))
                                .foregroundStyle(Theme.textTertiary)
                                .lineLimit(1)
                                .minimumScaleFactor(0.7)
                        }
                        Spacer(minLength: 4)
                        TextField("–", text: valueBinding(for: def.id))
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .font(.system(size: 13, weight: .semibold))
                            .monospacedDigit()
                            .foregroundStyle(Theme.textPrimary)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 8)
                            .frame(width: 78)
                            .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Theme.cardElevated.opacity(0.75)))
                            .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(Theme.stroke.opacity(0.6), lineWidth: 1))
                        Text(def.unit)
                            .font(Theme.label(8, .bold))
                            .foregroundStyle(Theme.textTertiary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.65)
                            .frame(width: 54, alignment: .leading)
                    }
                }
            }
        }
    }

    private func valueBinding(for id: String) -> Binding<String> {
        Binding(
            get: { values[id] ?? "" },
            set: { values[id] = $0 }
        )
    }

    private var saveArea: some View {
        VStack(spacing: 10) {
            Button {
                save()
            } label: {
                Text("\(existing == nil ? "SAVE TEST" : "SAVE CHANGES") · \(parsedValues.count) MARKER\(parsedValues.count == 1 ? "" : "S")")
                    .font(Theme.label(11, .heavy))
                    .kerning(1.2)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(Capsule().fill(Theme.teal.opacity(parsedValues.isEmpty ? 0.3 : 1)))
                    .foregroundStyle(Color(hex: 0x06101E))
            }
            .buttonStyle(.plain)
            .disabled(parsedValues.isEmpty)

            if parsedValues.isEmpty {
                Text("Enter at least one marker value to save this panel.")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(Theme.textSecondary)
                    .frame(maxWidth: .infinity, alignment: .center)
            }

            if existing != nil {
                Button(role: .destructive) {
                    confirmDelete = true
                } label: {
                    Text("Delete This Panel")
                        .font(Theme.label(11, .heavy))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(Capsule().fill(Theme.red.opacity(0.15)))
                        .overlay(Capsule().stroke(Theme.red.opacity(0.5), lineWidth: 1))
                        .foregroundStyle(Theme.red)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.top, 4)
    }

    private func save() {
        let parsed = parsedValues
        guard !parsed.isEmpty else { return }
        let panel = BloodTestPanel(
            id: existing?.id ?? UUID().uuidString,
            date: DayKey.string(from: date),
            labName: labName.trimmingCharacters(in: .whitespacesAndNewlines),
            notes: notes.trimmingCharacters(in: .whitespacesAndNewlines),
            values: parsed
        )
        model.saveBloodPanel(panel)
        dismiss()
    }
}
