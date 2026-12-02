//
//  main.swift
//  VBoard
//
//  Pure AppKit menu bar entry point (arm64 macOS)
//

import Cocoa

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let delegate = AppDelegate()
app.delegate = delegate
app.run()
