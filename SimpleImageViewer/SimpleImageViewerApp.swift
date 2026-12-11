import AppKit
import SwiftUI

@main
struct SimpleImageViewerApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @ObservedObject private var language = LanguageManager.shared

    var body: some Scene {
        // Single `Window` (not WindowGroup): closing must not spawn a replacement.
        Window(language.t(.appName), id: "main") {
            ContentView()
                .environmentObject(appDelegate.session)
                .environmentObject(language)
                .id(language.preference)
                // Claim Finder open on this window so the scene activates (system
                // path). Do not call openApplication on ourselves — that is slow
                // and can relaunch Flip after Quit.
                .handlesExternalEvents(preferring: ["*"], allowing: ["*"])
        }
        .defaultSize(width: 1100, height: 740)
        .commands {
            FlipCommands(session: appDelegate.session, language: language)
        }
    }
}

private struct FlipCommands: Commands {
    @ObservedObject var session: ImageSession
    @ObservedObject var language: LanguageManager

    var body: some Commands {
        // CommandsBuilder only accepts 10 children; split file vs view menus.
        FlipFileCommands(session: session, language: language)
        FlipViewCommands(session: session, language: language)
    }
}

private struct FlipFileCommands: Commands {
    @ObservedObject var session: ImageSession
    @ObservedObject var language: LanguageManager

    var body: some Commands {
        CommandGroup(replacing: .appInfo) {
            Button(language.t(.aboutApp)) {
                showAboutPanel()
            }
            Button(language.t(.visitWebsite)) {
                openProductWebsite()
            }
            Divider()
            Button(language.t(.setDefaultMenu)) {
                Task { await DefaultImageApp.confirmAndApply() }
            }
        }

        CommandGroup(replacing: .newItem) {
            Button(language.t(.openImage)) {
                session.openPanelForImage()
            }
            .keyboardShortcut("o", modifiers: .command)

            Button(language.t(.openFolder)) {
                session.openPanelForFolder()
            }
            .keyboardShortcut("o", modifiers: [.command, .shift])

            Button(language.t(.newFromClipboard)) {
                session.newFromClipboard()
            }
            .keyboardShortcut("n", modifiers: .command)
        }

        CommandGroup(after: .newItem) {
            Button(language.t(.moveToTrashEllipsis)) {
                session.requestDelete()
            }
            .keyboardShortcut(.delete, modifiers: [])
            .disabled(!session.hasImage || session.selectedMarkupID != nil)
        }

        CommandGroup(replacing: .saveItem) {
            Button(language.t(.save)) {
                session.saveInPlace()
            }
            .keyboardShortcut("s", modifiers: .command)
            .disabled(!session.isDirty)

            Button(language.t(.saveAsEllipsis)) {
                session.saveAs()
            }
            .keyboardShortcut("s", modifiers: [.command, .option])
            .disabled(!session.hasImage)

            Button(language.t(.convertFormatEllipsis)) {
                session.convertFormat()
            }
            .keyboardShortcut("e", modifiers: [.command, .shift])
            .disabled(!session.hasImage)
        }

        CommandGroup(replacing: .printItem) {
            Button(language.t(.printEllipsis)) {
                session.printCurrent()
            }
            .keyboardShortcut("p", modifiers: .command)
            .disabled(!session.hasImage)
        }

        CommandGroup(replacing: .undoRedo) {
            Button(language.t(.undoEdit)) {
                if session.undoTextEditorIfNeeded() { return }
                session.undoLastEdit()
            }
            .keyboardShortcut("z", modifiers: .command)
            .disabled(!session.isDirty && !session.isEditingMarkupText)
        }

        CommandGroup(replacing: .pasteboard) {
            Button(language.t(.copyImage)) {
                session.copyImage()
            }
            .keyboardShortcut("c", modifiers: .command)
            .disabled(!session.hasImage)

            Button(language.t(.copyPath)) {
                session.copyCurrentPath()
            }
            .disabled(!session.hasImage)

            Button(language.t(.selectAll)) {
                session.selectEntireImage()
            }
            .keyboardShortcut("a", modifiers: .command)
            .disabled(!session.hasImage)
        }
    }
}

private struct FlipViewCommands: Commands {
    @ObservedObject var session: ImageSession
    @ObservedObject var language: LanguageManager

    var body: some Commands {
        CommandMenu(language.t(.imageMenu)) {
            Button(language.t(.rotateLeft)) {
                session.apply(.rotateLeft)
            }
            .keyboardShortcut("l", modifiers: .command)
            .disabled(!session.hasImage)

            Button(language.t(.rotateRight)) {
                session.apply(.rotateRight)
            }
            .keyboardShortcut("r", modifiers: .command)
            .disabled(!session.hasImage)

            Divider()

            Button(language.t(.flipHorizontal)) {
                session.apply(.flipHorizontal)
            }
            .disabled(!session.hasImage)

            Button(language.t(.flipVertical)) {
                session.apply(.flipVertical)
            }
            .disabled(!session.hasImage)

            Divider()

            Button(language.t(.crop)) {
                if session.cropSelection != nil {
                    session.applyCrop()
                } else {
                    session.setMarkupTool(.crop)
                }
            }
            .keyboardShortcut("k", modifiers: .command)
            .disabled(!session.hasImage)

            Button(language.t(.adjustColor)) {
                session.beginColorAdjust()
            }
            .disabled(!session.hasImage)

            Button(language.t(.adjustSize)) {
                session.showAdjustSize = true
            }
            .disabled(!session.hasImage)

            Button(language.t(.inspector)) {
                session.showInspector.toggle()
            }
            .keyboardShortcut("i", modifiers: .command)
            .disabled(!session.hasImage)

            Button(language.t(.removeBackground)) {
                session.removeBackground()
            }
            .disabled(!session.hasImage)

            Divider()

            Button(language.t(.toolBrowse)) {
                session.setMarkupTool(.browse)
            }
            .disabled(!session.hasImage)
            Button(language.t(.toolPen)) {
                session.setMarkupTool(.pen)
            }
            .disabled(!session.hasImage)
            Button(language.t(.toolLine)) {
                session.setMarkupTool(.line)
            }
            .disabled(!session.hasImage)
            Button(language.t(.toolArrow)) {
                session.setMarkupTool(.arrow)
            }
            .disabled(!session.hasImage)
            Button(language.t(.toolRect)) {
                session.setMarkupTool(.rect)
            }
            .disabled(!session.hasImage)
            Button(language.t(.toolRoundRect)) {
                session.setMarkupTool(.roundRect)
            }
            .disabled(!session.hasImage)
            Button(language.t(.toolOval)) {
                session.setMarkupTool(.oval)
            }
            .disabled(!session.hasImage)
            Button(language.t(.toolHighlight)) {
                session.setMarkupTool(.highlight)
            }
            .disabled(!session.hasImage)
            Button(language.t(.toolText)) {
                session.setMarkupTool(.text)
            }
            .disabled(!session.hasImage)

            Divider()

            Button(language.t(.revertEdits)) {
                session.revertEdits()
            }
            .disabled(!session.isDirty)
        }

        CommandGroup(replacing: .help) {
            Button(language.t(.flipHelp)) {
                showHelpPanel()
            }
            .keyboardShortcut("?", modifiers: .command)

            Button(language.t(.visitWebsite)) {
                openProductWebsite()
            }
        }

        CommandMenu(language.t(.viewMenu)) {
            Button(language.t(.previousImage)) {
                session.navigate(.previous)
            }
            .keyboardShortcut(.leftArrow, modifiers: [])
            .disabled(!session.canNavigate)

            Button(language.t(.nextImage)) {
                session.navigate(.next)
            }
            .keyboardShortcut(.rightArrow, modifiers: [])
            .disabled(!session.canNavigate)

            Divider()

            Button(language.t(.zoomIn)) {
                session.requestZoom(.in)
            }
            .keyboardShortcut("=", modifiers: .command)
            .disabled(!session.hasImage)

            Button(language.t(.zoomOut)) {
                session.requestZoom(.out)
            }
            .keyboardShortcut("-", modifiers: .command)
            .disabled(!session.hasImage)

            Button(language.t(.fitToWindow)) {
                session.requestZoom(.fit)
            }
            .keyboardShortcut("0", modifiers: .command)
            .disabled(!session.hasImage)

            Button(language.t(.actualSize)) {
                session.requestZoom(.actual)
            }
            .keyboardShortcut("1", modifiers: .command)
            .disabled(!session.hasImage)

            Divider()

            Button(session.isSlideshow ? language.t(.stopSlideshow) : language.t(.startSlideshow)) {
                session.toggleSlideshow()
            }
            .keyboardShortcut("s", modifiers: [.command, .shift])
            .disabled(!session.hasImage)
        }

        CommandMenu(language.t(.languageMenu)) {
            ForEach(LanguagePreference.allCases) { pref in
                Button((language.preference == pref ? "✓ " : "    ") + pref.menuTitle) {
                    language.preference = pref
                    session.refreshWindowTitle()
                }
            }
        }
    }
}


@MainActor
private func showAboutPanel() {
    let lang = LanguageManager.shared
    let credits = NSMutableAttributedString(string: lang.t(.aboutCredits) + "\n")
    let linkText = "https://www.ak129.cn/flip/"
    let link = NSMutableAttributedString(string: linkText)
    let fullRange = NSRange(location: 0, length: link.length)
    link.addAttribute(.link, value: "https://www.ak129.cn/flip/", range: fullRange)
    link.addAttribute(.foregroundColor, value: NSColor.linkColor, range: fullRange)
    credits.append(link)

    NSApp.orderFrontStandardAboutPanel(options: [
        .applicationName: "Flip",
        .credits: credits,
        .version: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? AppVersion.currentMarketing
    ])
}

@MainActor
private func openProductWebsite() {
    if let url = URL(string: "https://www.ak129.cn/flip/") {
        NSWorkspace.shared.open(url)
    }
}

/// In-app Help: same `tipsMessage` as the launch dialog (no Help Book / `.help` bundle).
@MainActor
private func showHelpPanel() {
    let lang = LanguageManager.shared
    let alert = NSAlert()
    alert.alertStyle = .informational
    alert.messageText = lang.t(.tipsTitle)
    alert.informativeText = lang.t(.tipsMessage)
    alert.addButton(withTitle: lang.t(.tipsGotIt))
    alert.addButton(withTitle: lang.t(.visitWebsite))

    NSApp.activate(ignoringOtherApps: true)
    if alert.runModal() == .alertSecondButtonReturn {
        openProductWebsite()
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let session = ImageSession()

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSWindow.allowsAutomaticWindowTabbing = false
        ViewerWindow.requestFront()
        LaunchPrompts.start()
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        ViewerWindow.cancelPending()
        return true
    }

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        session.confirmDiscardIfNeeded() ? .terminateNow : .terminateCancel
    }

    func applicationWillTerminate(_ notification: Notification) {
        ViewerWindow.cancelPending()
    }

    func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool {
        true
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        ViewerWindow.requestFront()
        return true
    }

    /// Finder "Open With", double-click, and files dropped on the Dock icon / app.
    func application(_ application: NSApplication, open urls: [URL]) {
        guard let url = urls.first else { return }
        session.open(url)
        ViewerWindow.requestFront()
    }
}

/// Raise the existing viewer window. Never relaunch via Launch Services.
@MainActor
enum ViewerWindow {
    private static var cancelled = false

    static func cancelPending() {
        cancelled = true
    }

    static func requestFront() {
        guard !cancelled else { return }
        raiseNow()
        DispatchQueue.main.async {
            guard !cancelled else { return }
            raiseNow()
        }
    }

    static func fulfillPendingIfNeeded() {
        guard !cancelled else { return }
        raiseNow()
    }

    static func raiseNow() {
        guard !cancelled else { return }
        NSApp.activate()
        guard let window = mainWindow() else { return }
        if window.isMiniaturized {
            window.deminiaturize(nil)
        }
        window.makeKeyAndOrderFront(nil)
    }

    static func mainWindow() -> NSWindow? {
        let candidates = NSApp.windows.filter { !$0.isSheet && $0.canBecomeKey && $0.frame.width > 100 }
        if let named = candidates.first(where: { $0.frameAutosaveName == "Flip.Main" }) {
            return named
        }
        return candidates.first(where: \.isVisible) ?? candidates.first
    }
}
