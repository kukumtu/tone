import SwiftUI

struct OnboardingView: View {
    @Environment(AppModel.self) private var model
    @State private var showConnectSheet = false

    var body: some View {
        ZStack {
            Theme.bg.ignoresSafeArea()
            VStack(spacing: 0) {
                Spacer(minLength: 16)
                ringMark
                    .padding(.bottom, 20)
                Text("TONE")
                    .font(Theme.display(44, .black))
                    .kerning(5)
                    .foregroundStyle(Theme.textPrimary)
                Text("AUTONOMIC READINESS & RECOVERY")
                    .font(Theme.label(11, .heavy))
                    .kerning(2.0)
                    .foregroundStyle(Theme.teal)
                    .padding(.top, 10)

                VStack(spacing: 10) {
                    featureRow(
                        icon: "waveform.path.ecg",
                        color: Theme.teal,
                        title: "ANS balance & stress",
                        text: "HRV/RHR ratio, RSA proxy, overnight HR recovery and multi-signal early warnings."
                    )
                    featureRow(
                        icon: "flame.fill",
                        color: Theme.orange,
                        title: "Training & recovery capacity",
                        text: "Acute:chronic workload, recovery debt and 7-day versus 30-day readiness trends."
                    )
                    featureRow(
                        icon: "bed.double.fill",
                        color: Theme.purple,
                        title: "Sleep architecture insights",
                        text: "Sleep regularity, stage-specific heart rate and sleep-versus-recovery gap."
                    )
                    featureRow(
                        icon: "square.grid.3x3.fill",
                        color: Theme.accent,
                        title: "Personal baseline analytics",
                        text: "Radar, deviation bars, heatmap and recovery scatter — all against your own 30-day baseline."
                    )
                }
                .padding(.top, 20)
                .padding(.horizontal, 18)

                Spacer(minLength: 12)

                VStack(spacing: 10) {
                    Button {
                        showConnectSheet = true
                    } label: {
                        Text("CONNECT GOOGLE HEALTH")
                            .font(Theme.label(12, .heavy))
                            .kerning(1.5)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 15)
                            .background(Capsule().fill(Theme.teal))
                            .foregroundStyle(Color(hex: 0x05101C))
                    }
                    Button {
                        model.startDemo()
                    } label: {
                        Text("EXPLORE WITH DEMO DATA")
                            .font(Theme.label(11, .heavy))
                            .kerning(1.3)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(Capsule().fill(Theme.card))
                            .overlay(Capsule().stroke(Theme.stroke, lineWidth: 1))
                            .foregroundStyle(Theme.textPrimary)
                    }
                }
                .padding(.horizontal, 22)
                .padding(.bottom, 24)
            }
        }
        .sheet(isPresented: $showConnectSheet) {
            ConnectSheet()
        }
    }

    private var ringMark: some View {
        ZStack {
            Circle()
                .stroke(Color.white.opacity(0.06), lineWidth: 11)
            Circle()
                .trim(from: 0, to: 0.82)
                .stroke(Theme.teal, style: StrokeStyle(lineWidth: 11, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .shadow(color: Theme.teal.opacity(0.4), radius: 6)
            Circle()
                .stroke(Color.white.opacity(0.06), lineWidth: 11)
                .padding(22)
            Circle()
                .trim(from: 0, to: 0.64)
                .stroke(Theme.accent, style: StrokeStyle(lineWidth: 11, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .padding(22)
            Circle()
                .stroke(Color.white.opacity(0.06), lineWidth: 11)
                .padding(44)
            Circle()
                .trim(from: 0, to: 0.9)
                .stroke(Theme.green, style: StrokeStyle(lineWidth: 11, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .padding(44)
            Image(systemName: "waveform.path.ecg")
                .font(.system(size: 22, weight: .bold))
                .foregroundStyle(Theme.textPrimary)
        }
        .frame(width: 156, height: 156)
    }

    private func featureRow(icon: String, color: Color, title: String, text: String) -> some View {
        HStack(alignment: .top, spacing: 11) {
            ZStack {
                Circle().fill(color.opacity(0.14)).frame(width: 34, height: 34)
                Image(systemName: icon)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(color)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(title.uppercased())
                    .font(Theme.label(10, .heavy))
                    .kerning(0.9)
                    .foregroundStyle(Theme.textPrimary)
                Text(text)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(Theme.textSecondary)
            }
            Spacer(minLength: 0)
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Theme.card))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Theme.stroke.opacity(0.65), lineWidth: 1))
    }
}
