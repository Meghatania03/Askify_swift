//
//  String+Validation.swift
//  Askify
//
//  Validation helpers for usernames and other text inputs.
//

import Foundation

extension String {
    /// Username must be 3-20 characters, only letters, numbers, and underscores.
    var isValidUsername: Bool {
        let pattern = "^[a-zA-Z0-9_]{3,20}$"
        return range(of: pattern, options: .regularExpression) != nil
    }
    
    /// Basic email format check (not exhaustive — Firebase does real validation).
    var isValidEmail: Bool {
        let pattern = "[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,}"
        return range(of: pattern, options: .regularExpression) != nil
    }
    
    /// Trims whitespace and checks if anything remains.
    var isNotBlank: Bool {
        !trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
    
    /// Returns the string with leading/trailing whitespace removed.
    var trimmed: String {
        trimmingCharacters(in: .whitespacesAndNewlines)
    }
    
    /// Returns the first N characters, appending "…" if truncated.
    func truncated(to maxLength: Int) -> String {
        if count <= maxLength { return self }
        return String(prefix(maxLength)) + "…"
    }
}
