import Foundation
import Network
import Observation

@MainActor
@Observable
final class PathMonitor {
    var isSatisfied = true
    var isCellular = false

    private let monitor: NWPathMonitor?

    init(live: Bool = true) {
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
            }
        }
        monitor.start(queue: DispatchQueue(label: "ai.medichain.path"))
    }

    deinit {
        monitor?.cancel()
    }
}
