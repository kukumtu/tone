import SwiftUI

struct SettingsView: View {
    @Environment(AppModel.self) private var model
    @State private var showConnectSheet = false
    @State private var confirmReset = false
    @State private var confirmDemoEnd = false

    var body: some View {
        @Bindable var model = model
        NavigationStack {
            ZStack {
                Theme.bg.ignoresSafeArea()
                Form {
                    headerSection
                    guideSection
                    connectionSection
                    syncSection(model: $model)
                    aiInsightsSection
                    notificationsSection
                    profileSection(model: $model)
                    calculationSection(model: $model)
                    demoSection
                    dataSection
                    aboutSection
                }
                .scrollContentBackground(.hidden)
                .background(Theme.bg)
                .tint(Theme.teal)
                .listRowBackground(Theme.card)
                .listRowSeparatorTint(Theme.hairline)
                .listSectionSpacing(16)
                .environment(\.defaultMinListRowHeight, 44)
            }
            .toolbar(.hidden, for: .navigationBar)
            .sheet(isPresented: $showConnectSheet) {
                ConnectSheet()
            }
        }
    }

    private func sectionTitle(_ text: String) -> some View {
        Text(text.uppercased())
            .font(Theme.label(10, .heavy))
            .kerning(1.5)
            .foregroundStyle(Theme.textSecondary)
            .textCase(nil)
    }

    private var headerSection: some View {
        Section {
            VStack(alignment: .leading, spacing: 4) {
                Text("TONE")
                    .font(Theme.label(11, .heavy))
                    .kerning(2.6)
                    .foregroundStyle(Theme.teal)
                Text("Settings")
                    .font(Theme.display(30, .heavy))
                    .foregroundStyle(Theme.textPrimary)
            }
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
            .listRowInsets(EdgeInsets(top: 4, leading: 4, bottom: 4, trailing: 4))
        }
    }

    private var guideSection: some View {
        Section {
            NavigationLink {
                MetricsGuideView()
            } label: {
                HStack(spacing: 11) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(Theme.teal.opacity(0.15))
                            .frame(width: 30, height: 30)
                        Image(systemName: "book.fill")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(Theme.teal)
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Text("What each value means")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(Theme.textPrimary)
                        Text("Guide to every score, metric and threshold")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(Theme.textSecondary)
                    }
                }
                .padding(.vertical, 2)
            }

            NavigationLink {
                DailySummaryView()
            } label: {
                HStack(spacing: 11) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(Theme.accent.opacity(0.15))
                            .frame(width: 30, height: 30)
                        Image(systemName: "doc.on.doc.fill")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(Theme.accent)
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Daily Summary")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(Theme.textPrimary)
                        Text("Copy a day's text snapshot for DeepSeek")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(Theme.textSecondary)
                    }
                }
                .padding(.vertical, 2)
            }
        } header: {
            sectionTitle("Help & Export")
        }
    }

    private var connectionSection: some View {
        Section {
            LabeledContent("Status") {
                HStack(spacing: 6) {
                    Circle()
                        .fill(model.isConnected ? Theme.green : Theme.textSecondary)
                        .frame(width: 7, height: 7)
                    Text((model.isConnected ? "Connected" : "Not connected").uppercased())
                        .font(Theme.label(10, .bold))
                        .kerning(0.5)
                }
            }
            if let name = model.profileName {
                LabeledContent("Account", value: name)
            }
            Button(model.isConnected ? "Reconnect" : "Connect Google Health") {
                showConnectSheet = true
            }
            if model.isConnected {
                Button("Disconnect", role: .destructive) {
                    model.disconnect()
                }
            }
        } header: {
            sectionTitle("Google Health")
        } footer: {
            Text("Tone reads your Google Health / Fitbit data directly on this iPhone. While your Google Cloud project is in Testing status, the sign-in expires every 7 days and must be renewed via Reconnect.")
        }
    }

    private func syncSection(model: Bindable<AppModel>) -> some View {
        Section {
            Button {
                Task { await self.model.syncNow() }
            } label: {
                HStack {
                    Text(self.model.syncing ? self.model.syncMessage : "Sync now")
                    Spacer()
                    if self.model.syncing { ProgressView() }
                }
            }
            .disabled(!self.model.isConnected || self.model.syncing)

            if let lastSync = self.model.lastSyncAt {
                LabeledContent("Last sync", value: Fmt.relative(lastSync))
            }

            Picker("Range (backfill)", selection: model.daysBack) {
                Text("30 days").tag(30)
                Text("60 days").tag(60)
                Text("90 days").tag(90)
                Text("120 days").tag(120)
                Text("180 days").tag(180)
            }
            Picker("Intraday heart rate", selection: model.hrDaysBack) {
                Text("14 days").tag(14)
                Text("28 days").tag(28)
                Text("42 days").tag(42)
            }

            NavigationLink("Sync log") {
                SyncLogView()
            }
        } header: {
            sectionTitle("Sync")
        } footer: {
            Text("Intraday heart rate powers ANS recovery slope, stage-specific HR, HR reserve usage and elevated-HR minutes. 28 days is recommended for training-load comparisons.")
        }
    }

    private var aiInsightsSection: some View {
        Section {
            SecureField("DeepSeek API key", text: Binding(
                get: { model.deepSeekAPIKey },
                set: { model.deepSeekAPIKey = $0 }
            ))
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
            Toggle("AI insights", isOn: Binding(
                get: { model.aiInsightsEnabled },
                set: { model.aiInsightsEnabled = $0 }
            ))
            .tint(Theme.teal)
            if !model.aiInsightCache.isEmpty {
                Button("Clear AI insight cache") {
                    model.clearAIInsightCache()
                }
            }
        } header: {
            sectionTitle("AI Insights (DeepSeek)")
        } footer: {
            Text("Optional. When enabled, opening an AI insight card sends that day's Tone summary (metrics, sleep, workouts, Tone Age, check-in tags — no Google account credentials) to DeepSeek's API using your own API key, stored in the Keychain. Insights are cached per day/page and refreshed when data changes. Responses are wellness suggestions, not medical advice. Get a key at platform.deepseek.com.")
        }
    }

    private var notificationsSection: some View {
        Section {
            Toggle("Readiness & bedtime reminders", isOn: Binding(
                get: { model.notificationsEnabled },
                set: { on in Task { await model.setNotifications(enabled: on) } }
            ))
            .tint(Theme.teal)
        } header: {
            sectionTitle("Notifications")
        } footer: {
            Text("Mornings: your readiness after the background sync, or a 7:30 reminder to open the app if iOS has not run the sync yet. Evenings: a warning 30 minutes before your recommended bedtime, with a Live Activity countdown on your Lock Screen and Dynamic Island. You also get a warning before the 7-day Google test connection expires. Everything is local; nothing is sent to a server.")
        }
    }

    private func profileSection(model: Bindable<AppModel>) -> some View {
        Section {
            Stepper(value: model.age, in: 14...90) {
                LabeledContent("Age", value: "\(self.model.age)")
            }
            Picker("Sex", selection: model.sex) {
                ForEach(BiologicalSex.allCases, id: \.self) { value in
                    Text(value.label).tag(value)
                }
            }
        } header: {
            sectionTitle("Profile")
        } footer: {
            Text("Age is used for automatic max heart rate (Tanaka formula) and heart-rate-reserve zones.")
        }
    }

    private func calculationSection(model: Bindable<AppModel>) -> some View {
        Section {
            Stepper(value: model.baseSleepNeedMinutes, in: 360...600, step: 15) {
                LabeledContent("Base sleep need", value: "\(Fmt.hm(model.wrappedValue.baseSleepNeedMinutes)) h")
            }
            if self.model.maxHROverride > 0 {
                Stepper(value: model.maxHROverride, in: 130...220, step: 1) {
                    LabeledContent("Max heart rate", value: "\(Int(model.wrappedValue.maxHROverride))")
                }
                Button("Determine max HR automatically") {
                    model.wrappedValue.maxHROverride = 0
                }
            } else {
                LabeledContent("Max heart rate", value: "\(Int(self.model.strainConfig.maxHR)) (automatic)")
                Button("Set max HR manually") {
                    model.wrappedValue.maxHROverride = self.model.strainConfig.maxHR.rounded()
                }
            }
        } header: {
            sectionTitle("Calculation")
        } footer: {
            Text("Readiness, ANS, training, sleep and cardio metrics recalculate immediately when these settings change.")
        }
    }

    private var demoSection: some View {
        Section("Demo mode") {
            if model.demoMode {
                LabeledContent("Status", value: "Active (generated data)")
                Button("End demo & delete data", role: .destructive) {
                    confirmDemoEnd = true
                }
                .confirmationDialog("Really delete demo data?", isPresented: $confirmDemoEnd, titleVisibility: .visible) {
                    Button("Delete", role: .destructive) { model.resetAll() }
                    Button("Cancel", role: .cancel) {}
                }
            } else {
                Button("Load demo data") {
                    model.startDemo()
                }
                .disabled(model.isConnected)
            }
        }
    }

    private var dataSection: some View {
        Section {
            Button("Delete all data", role: .destructive) {
                confirmReset = true
            }
            .confirmationDialog(
                "Delete all local data and the Google connection?",
                isPresented: $confirmReset,
                titleVisibility: .visible
            ) {
                Button("Delete everything", role: .destructive) {
                    model.disconnect()
                    model.resetAll()
                }
                Button("Cancel", role: .cancel) {}
            }
        } footer: {
            Text("All data lives exclusively on this iPhone (JSON in Application Support). There is no server and no analytics.")
        }
    }

    private var aboutSection: some View {
        Section("About") {
            LabeledContent("App", value: "Tone")
            LabeledContent("Data source", value: "Google Health API (v4)")
            Text("Tone turns Google Health / Fitbit signals into personal-baseline autonomic, stress, training, sleep and cardio insights. HRV/RHR ratio, RSA proxy, ACWR and composite indices are custom-derived indicators, not clinically validated measurements. This app is not a medical device.")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(Theme.textSecondary)
        }
    }
}

struct SyncLogView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        ZStack {
            Theme.bg.ignoresSafeArea()
            List {
                if model.syncLog.isEmpty {
                    Text("No sync in this session yet.")
                        .foregroundStyle(Theme.textSecondary)
                        .listRowBackground(Theme.card)
                } else {
                    ForEach(model.syncLog) { entry in
                        HStack(alignment: .top, spacing: 10) {
                            Image(systemName: entry.isError ? "exclamationmark.circle.fill" : "checkmark.circle.fill")
                                .foregroundStyle(entry.isError ? Theme.yellow : Theme.green)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(entry.metric)
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(Theme.textPrimary)
                                Text(entry.detail)
                                    .font(.system(size: 11, weight: .medium))
                                    .foregroundStyle(Theme.textSecondary)
                            }
                        }
                        .listRowBackground(Theme.card)
                        .listRowSeparatorTint(Theme.hairline)
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.bg)
        }
        .toneScreen()
        .navigationTitle("Sync log")
        .navigationBarTitleDisplayMode(.inline)
    }
}
