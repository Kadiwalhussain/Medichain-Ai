import Foundation
import SwiftUI

enum AppRoute: Equatable, Hashable, Sendable {
    case welcome
    case auth(AuthPlaceholderMode)
    case wallet
    case roleShell(Role)
    case previewGallery
}

@MainActor
@Observable
final class AppEnvironment {
    var config: AppConfig
    var route: AppRoute
    var previewRole: Role

    init(
        config: AppConfig = .fromBundle(),
        route: AppRoute = .welcome,
        previewRole: Role = .patient
    ) {
        self.config = config
        self.route = route
        self.previewRole = previewRole
    }

    func openWelcome() {
        route = .welcome
    }

    func openAuth(_ mode: AuthPlaceholderMode) {
        route = .auth(mode)
    }

    func openWallet() {
        route = .wallet
    }

    func enterDemo(role: Role) {
        previewRole = role
        route = .roleShell(role)
    }

    func openPreviewGallery() {
        route = .previewGallery
    }

    func signOut() {
        previewRole = .patient
        route = .welcome
    }
}

enum AuthPlaceholderMode: String, Equatable, Hashable, Sendable {
    case login
    case register
}
