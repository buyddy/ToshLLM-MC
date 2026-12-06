// ToshLLM - run LLMs locally on Intel Macs with AMD GPUs
// Copyright (C) 2026 Engelbert Delgado <engeldlgado@gmail.com>
// SPDX-License-Identifier: GPL-3.0-or-later

import SwiftUI
import AppKit

extension View {
    @ViewBuilder
    func hiddenChatToolbarBackground() -> some View {
        if #available(macOS 15.0, *) {
            toolbarBackgroundVisibility(.hidden, for: .windowToolbar)
        } else {
            toolbarBackground(.hidden, for: .windowToolbar)
        }
    }
}

/// Applies the same title-bar treatment used by native document windows while
/// leaving the content and sidebar responsible for their own backgrounds.
struct ChatWindowConfigurator: NSViewRepresentable {
    func makeNSView(context: Context) -> NSView {
        WindowConfigurationView()
    }

    func updateNSView(_ nsView: NSView, context: Context) {
        (nsView as? WindowConfigurationView)?.requestConfiguration()
    }
}

private final class WindowConfigurationView: NSView {
    private var needsConfiguration = false

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        requestConfiguration()
    }

    func requestConfiguration() {
        guard window != nil, !needsConfiguration else { return }
        needsConfiguration = true
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            self.needsConfiguration = false
            self.applyConfiguration()
        }
    }

    private func applyConfiguration() {
        guard let window else { return }
        if !window.styleMask.contains(.fullSizeContentView) {
            window.styleMask.insert(.fullSizeContentView)
        }
        if !window.titlebarAppearsTransparent {
            window.titlebarAppearsTransparent = true
        }
        if window.titleVisibility != .hidden {
            window.titleVisibility = .hidden
        }
        if window.titlebarSeparatorStyle != .none {
            window.titlebarSeparatorStyle = .none
        }
        if let toolbar = window.toolbar, toolbar.showsBaselineSeparator {
            toolbar.showsBaselineSeparator = false
        }
        if window.isOpaque {
            window.isOpaque = false
        }
        if window.backgroundColor != .clear {
            window.backgroundColor = .clear
        }
    }
}
