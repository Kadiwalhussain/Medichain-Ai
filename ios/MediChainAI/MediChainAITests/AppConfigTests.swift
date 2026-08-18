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
}
