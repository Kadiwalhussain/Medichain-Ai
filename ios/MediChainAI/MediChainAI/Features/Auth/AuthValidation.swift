import Foundation

enum AuthValidation {
    static let demoPassword = "Demo1234"

    static func nameError(_ name: String) -> String? {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.count < 2 { return "Name must be at least 2 characters" }
        if trimmed.count > 80 { return "Name is too long" }
        return nil
    }

    static func emailError(_ email: String) -> String? {
        let trimmed = email.trimmingCharacters(in: .whitespacesAndNewlines)
        let pattern = "^[A-Z0-9._%+-]+@[A-Z0-9.-]+\\.[A-Z]{2,}$"
        if trimmed.range(of: pattern, options: [.regularExpression, .caseInsensitive]) == nil {
            return "Enter a valid email address"
        }
        return nil
    }

    static func passwordError(_ password: String) -> String? {
        if password.count < 8 { return "Password must be at least 8 characters" }
        if password.range(of: "[A-Za-z]", options: .regularExpression) == nil {
            return "Password must include a letter"
        }
        if password.range(of: "[0-9]", options: .regularExpression) == nil {
            return "Password must include a number"
        }
        return nil
    }

    static func confirmPasswordError(password: String, confirm: String) -> String? {
        if password != confirm { return "Passwords do not match" }
        return nil
    }

    static func loginPasswordError(_ password: String) -> String? {
        password.isEmpty ? "Password is required" : nil
    }

    static func accountErrors(name: String, email: String, password: String, confirm: String) -> [Field: String] {
        var errors: [Field: String] = [:]
        if let nameError = nameError(name) { errors[.name] = nameError }
        if let emailError = emailError(email) { errors[.email] = emailError }
        if let passwordError = passwordError(password) { errors[.password] = passwordError }
        if let confirmError = confirmPasswordError(password: password, confirm: confirm) {
            errors[.confirmPassword] = confirmError
        }
        return errors
    }

    enum Field: Hashable {
        case name, email, password, confirmPassword
    }
}
