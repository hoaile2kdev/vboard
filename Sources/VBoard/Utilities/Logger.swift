//
//  Logger.swift
//  VBoard
//

import Foundation
import os

enum AppLog {
    static let general = Logger(subsystem: "com.local.VBoard", category: "general")
    static let tap = Logger(subsystem: "com.local.VBoard", category: "event-tap")
}

extension Notification.Name {
    static let hotkeyRecordingStateChanged = Notification.Name("VBoard.hotkeyRecordingStateChanged")
}
