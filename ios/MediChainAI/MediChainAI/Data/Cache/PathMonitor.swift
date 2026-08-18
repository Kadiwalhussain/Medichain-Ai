import Foundation
import Network
import Observation

@MainActor
@Observable
final class PathMonitor {
    /// False until the first `NWPathMonitor` callback (or when a test injects a known state).
    var hasResolved = false
    var isSatisfied = false
    var isCellular = false

    /// Confirmed offline — not "still waiting on the first path update".
    var isOffline: Bool { hasResolved && !isSatisfied }

    private let monitor: NWPathMonitor?

    init(live: Bool = true, isSatisfied: Bool = false) {
        self.isSatisfied = isSatisfied
        // Injected monitors already know the path; live ones stay unknown until the first callback.
        self.hasResolved = !live
        guard live else {
            monitor = nil
            return
        }
        let monitor = NWPathMonitor()
        self.monitor = monitor
        monitor.pathUpdateHandler = { [weak self] path in
            let satisfied = path.status == .satisfied
            let cellular = path.usesInterfaceType(.cellular)
            Task { @MainActor [weak self] in
                self?.isSatisfied = satisfied
                self?.isCellular = cellular
                self?.hasResolved = true
            }
        }
        monitor.start(queue: DispatchQueue(label: "ai.medichain.path"))
    }

    deinit {
        monitor?.cancel()
    }
}
