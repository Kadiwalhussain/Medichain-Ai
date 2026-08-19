import XCTest
@testable import MediChainAI

final class AppConfigTests: XCTestCase {
    func testDebugDefaultsMatchDesignKeys() {
        let config = AppConfig.debugDefaults
        XCTAssertEqual(config.apiBaseURL.absoluteString, "http://127.0.0.1:3000")
        XCTAssertEqual(config.publicOrigin.absoluteString, "http://127.0.0.1:3000")
        XCTAssertTrue(config.allowLocalhost)
        XCTAssertEqual(config.backend, .fixture)
        XCTAssertEqual(config.targetChainId, 80002)
        XCTAssertTrue(config.clientVersionHeader.hasPrefix("ios/"))
    }

    func testFromBundleReadsInfoKeys() {
        let config = AppConfig.fromBundle(.main)
        XCTAssertFalse(config.apiBaseURL.absoluteString.isEmpty)
        XCTAssertFalse(config.publicOrigin.absoluteString.isEmpty)
        XCTAssertEqual(config.targetChainId, AppConfig.polygonAmoyChainId)
        XCTAssertTrue(APIBackend.allCases.contains(config.backend))
    }

    func testBackendRawValues() {
        XCTAssertEqual(APIBackend.fixture.rawValue, "fixture")
        XCTAssertEqual(APIBackend.next.rawValue, "next")
        XCTAssertEqual(APIBackend.mongo.rawValue, "mongo")
    }

    func testFixtureDemoOrigin() {
        XCTAssertEqual(AppConfig.fixtureDemoOrigin.host, "demo.medichain.local")
    }

    func testReleaseDefaultsNeverUseLocalhost() {
        let config = AppConfig.releaseDefaults
        XCTAssertEqual(config.apiBaseURL.scheme, "https")
        XCTAssertEqual(config.publicOrigin.scheme, "https")
        XCTAssertNotEqual(config.apiBaseURL.host, "127.0.0.1")
        XCTAssertNotEqual(config.apiBaseURL.host, "localhost")
        XCTAssertFalse(config.allowLocalhost)
        XCTAssertEqual(config.backend, .next)
    }

    func testCleartextRejectedUnlessAllowLocalhost() {
        let httpLocal = URL(static: "http://127.0.0.1:3000")
        let https = URL(static: "https://medichain.ai")
        XCTAssertNil(AppConfig.cleartextRejection(for: https, allowLocalhost: false))
        XCTAssertNil(AppConfig.cleartextRejection(for: httpLocal, allowLocalhost: true))
        XCTAssertNotNil(AppConfig.cleartextRejection(for: httpLocal, allowLocalhost: false))
        XCTAssertFalse(AppConfig.releaseDefaults.allowLocalhost)
        XCTAssertNil(
            AppConfig.cleartextRejection(
                for: AppConfig.releaseDefaults.apiBaseURL,
                allowLocalhost: AppConfig.releaseDefaults.allowLocalhost
            )
        )
    }

    func testBundleFallbackMatchesCompilation() {
        let fallback = AppConfig.bundleFallback
        #if DEBUG
        XCTAssertEqual(fallback, AppConfig.debugDefaults)
        #else
        XCTAssertEqual(fallback, AppConfig.releaseDefaults)
        #endif
    }
}
