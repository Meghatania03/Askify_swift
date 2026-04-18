//
//  Date+Relative.swift
//  Askify
//
//  Adds a human-readable relative time string to Date, e.g. "3h ago", "2d ago".
//

import Foundation

extension Date {
    /// Returns a short relative time string like "just now", "5m ago", "3h ago", "2d ago".
    var relativeString: String {
        let now = Date()
        let seconds = Int(now.timeIntervalSince(self))
        
        if seconds < 60 {
            return "just now"
        }
        
        let minutes = seconds / 60
        if minutes < 60 {
            return "\(minutes)m ago"
        }
        
        let hours = minutes / 60
        if hours < 24 {
            return "\(hours)h ago"
        }
        
        let days = hours / 24
        if days < 30 {
            return "\(days)d ago"
        }
        
        let months = days / 30
        if months < 12 {
            return "\(months)mo ago"
        }
        
        let years = months / 12
        return "\(years)y ago"
    }
}
