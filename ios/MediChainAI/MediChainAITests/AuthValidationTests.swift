import XCTest
@testable import MediChainAI

final class AuthValidationTests: XCTestCase {
    func testNameBounds() {
        XCTAssertNotNil(AuthValidation.nameError("A"))
        XCTAssertNil(AuthValidation.nameError("Al"))
        XCTAssertNotNil(AuthValidation.nameError(String(repeating: "a", count: 81)))
    }

    func testEmail() {
        XCTAssertNotNil(AuthValidation.emailError("not-an-email"))
        XCTAssertNil(AuthValidation.emailError("patient@demo.medichain"))
    }

    func testPasswordLetterAndNumber() {
        XCTAssertEqual(AuthValidation.passwordError("short"), "Password must be at least 8 characters")
        XCTAssertEqual(AuthValidation.passwordError("longenough"), "Password must include a number")
        XCTAssertEqual(AuthValidation.passwordError("12345678"), "Password must include a letter")
        XCTAssertNil(AuthValidation.passwordError("Demo1234"))
    }

    func testConfirmPassword() {
        XCTAssertEqual(
            AuthValidation.confirmPasswordError(password: "Demo1234", confirm: "other"),
            "Passwords do not match"
        )
        XCTAssertNil(AuthValidation.confirmPasswordError(password: "Demo1234", confirm: "Demo1234"))
    }

    func testLoginPasswordRequired() {
        XCTAssertEqual(AuthValidation.loginPasswordError(""), "Password is required")
        XCTAssertNil(AuthValidation.loginPasswordError("x"))
    }
}

final class WalletAddressTests: XCTestCase {
    func testNormalizeLowercasesAndAcceptsBareHex() {
        let mixed = "0x742d35Cc6634C0532925a3b844Bc9e7595f0bEb0"
        XCTAssertEqual(
            WalletAddress.normalize(mixed),
            "0x742d35cc6634c0532925a3b844bc9e7595f0beb0"
        )
        XCTAssertEqual(
            WalletAddress.normalize("1111111111111111111111111111111111111111"),
            "0x1111111111111111111111111111111111111111"
        )
    }

    func testRejectsInvalid() {
        XCTAssertNil(WalletAddress.normalize("0x1234"))
        XCTAssertNil(WalletAddress.normalize("not-a-wallet"))
    }

    func testGenerateIsLowercaseHex() {
        let address = WalletAddress.generate()
        XCTAssertEqual(address.count, 42)
        XCTAssertTrue(WalletAddress.isValid(address))
        XCTAssertEqual(address, address.lowercased())
        XCTAssertTrue(address.hasPrefix("0x"))
    }
}
