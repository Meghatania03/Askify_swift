//
//  Logger.swift
//  Askify
//
//  Simple logging wrapper — avoids print() in production paths.
//  Uses Apple's os.Logger for structured, filterable logs.
//

import Foundation
import OSLog

/// Centralized logger. Usage: AppLogger.shared.info("message")
final class AppLogger {
    static let shared = AppLogger()
    private let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "com.askify", category: "app")
    
    private init() {}
    
    func info(_ message: String) {
        logger.info("\(message, privacy: .public)")
    }
    
    func error(_ message: String) {
        logger.error("\(message, privacy: .public)")
    }
    
    func debug(_ message: String) {
        logger.debug("\(message, privacy: .public)")
    }
}
