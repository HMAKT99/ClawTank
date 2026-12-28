// The two macOS permissions a remote session needs, watched so the menu bar can warn about a
// missing one while someone is still at the Mac.

import ApplicationServices
import Combine
import Foundation
import os

@MainActor
final class PermissionMonitor: ObservableObject {
    enum Permission: CaseIterable, Identifiable {
        case screenRecording, accessibility

        var id: Self { self }

        var title: String {
            switch self {
            case .screenRecording: "Screen Recording"
            case .accessibility: "Accessibility"
            }
        }

        /// What a remote user loses without it.
        var consequence: String {
            switch self {
            case .screenRecording: "remote clients can't see the screen"
            case .accessibility: "remote keyboard and mouse won't work"
            }
        }

        var settingsURL: URL? {
            let pane = self == .screenRecording ? "Privacy_ScreenCapture" : "Privacy_Accessibility"
            return URL(string: "x-apple.systempreferences:com.apple.preference.security?\(pane)")
        }
    }

    @Published private(set) var missing: [Permission] = []

    private let isGranted: (Permission) -> Bool
    private var timer: AnyCancellable?

    init(isGranted: @escaping (Permission) -> Bool = PermissionMonitor.systemGrant) {
        self.isGranted = isGranted
        refresh()
        timer = Timer.publish(every: 2, on: .main, in: .common).autoconnect()
            .sink { [weak self] _ in self?.refresh() }
    }

    func refresh() {
        let now = Permission.allCases.filter { !isGranted($0) }
        guard now != missing else { return }
        missing = now
        Logger(subsystem: "dev.clawtank.ClawTank", category: "permissions").notice(
            "Missing permissions: \(now.map(\.title).joined(separator: ", "), privacy: .public)")
    }

    /// Checks without prompting. macOS may report a new Screen Recording grant only after
    /// ClawTank is reopened.
    nonisolated static func systemGrant(_ permission: Permission) -> Bool {
        switch permission {
        case .screenRecording: CGPreflightScreenCaptureAccess()
        case .accessibility: AXIsProcessTrusted()
        }
    }
}
