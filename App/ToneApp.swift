import SwiftUI
import UIKit

@main
struct ToneApp: App {
    @State private var model = AppModel()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(model)
                .preferredColorScheme(.dark)
                .task {
                    await model.handleForeground()
                }
                .onReceive(NotificationCenter.default.publisher(for: UIApplication.significantTimeChangeNotification)) { _ in
                    Task { await model.handleForeground() }
                }
                .onReceive(Timer.publish(every: 3600, on: .main, in: .common).autoconnect()) { _ in
                    Task { await model.foregroundHourlyRefresh() }
                }
                .onChange(of: scenePhase) { _, phase in
                    switch phase {
                    case .background:
                        model.scheduleBackgroundRefresh()
                    case .active:
                        Task { await model.handleForeground() }
                    default:
                        break
                    }
                }
        }
        .backgroundTask(.appRefresh(AppModel.refreshTaskID)) {
            await model.performBackgroundRefresh()
        }
    }
}
