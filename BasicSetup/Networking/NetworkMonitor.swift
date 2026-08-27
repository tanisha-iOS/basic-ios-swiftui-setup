import Foundation
import Network
import Observation

// Advisory only — APIManager does NOT consult this before firing a request; NWPathMonitor can lag reality (captive portals, VPNs).
@MainActor
@Observable
final class NetworkMonitor {

    static let shared = NetworkMonitor()

    private(set) var isConnected = true

    private let monitor = NWPathMonitor()
    private let queue = DispatchQueue(label: "com.basicsetup.networkmonitor")

    private init() {}

    func startMonitoring() {
        monitor.pathUpdateHandler = { [weak self] path in
            let connected = path.status == .satisfied
            Task { @MainActor in
                self?.isConnected = connected
            }
        }
        monitor.start(queue: queue)
    }

    func stopMonitoring() {
        monitor.cancel()
    }
}
