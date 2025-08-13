import Cocoa
import Foundation
import CoreGraphics
import IOKit.hid
import UserNotifications
import SwiftUI

// MARK: - Observable Data Model
class ActivityData: ObservableObject {
    @Published var keystrokeCount: Int = 0
    @Published var mouseClickCount: Int = 0
    @Published var lastActivityTime: Date = Date()
    
    func updateKeystroke() {
        keystrokeCount += 1
        lastActivityTime = Date()
    }
    
    func updateMouseClick() {
        mouseClickCount += 1
        lastActivityTime = Date()
    }
    
    func updateActivity() {
        lastActivityTime = Date()
    }
}

class ActivityTrackerApp: NSObject, NSApplicationDelegate {
    
    // MARK: - Properties
    private var statusItem: NSStatusItem?
    private var popover: NSPopover?
    private var eventMonitor: Any?
    private var isTracking = false
    
    // Data model
    let activityData = ActivityData()
    
    // Main window
    private var mainWindow: NSWindow?
    private var mainWindowController: NSWindowController?
    
    // Database
    private var databasePath: String {
        let homeDir = FileManager.default.homeDirectoryForCurrentUser
        return homeDir.appendingPathComponent("Library/Application Support/ActivityTracker/activity.db").path
    }
    
    // Settings
    private var settingsPath: String {
        let homeDir = FileManager.default.homeDirectoryForCurrentUser
        return homeDir.appendingPathComponent("Library/Application Support/ActivityTracker/settings.plist").path
    }
    
    // MARK: - Application Delegate
    func applicationDidFinishLaunching(_ notification: Notification) {
        print("Activity Tracker starting...")
        
        // Запрашиваем разрешение на уведомления только при первом запуске
        if isFirstLaunch() {
            requestNotificationPermission()
        }
        
        setupDatabase()
        setupStatusBar()
        setupMainWindow()
        setupActivityMonitoring()
        setupLaunchAgent()
        
        // Проверяем разрешения только при первом запуске
        if isFirstLaunch() {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { [weak self] in
                self?.checkPermissions()
            }
            markFirstLaunchComplete()
        } else {
            // При последующих запусках просто логируем статус разрешений
            logPermissionStatus()
        }
        
        print("Activity Tracker started successfully")
    }
    
    func applicationWillTerminate(_ notification: Notification) {
        stopActivityMonitoring()
        print("Activity Tracker stopping...")
    }
    
    // MARK: - First Launch Detection
    private func isFirstLaunch() -> Bool {
        let defaults = UserDefaults.standard
        return !defaults.bool(forKey: "hasLaunchedBefore")
    }
    
    private func markFirstLaunchComplete() {
        let defaults = UserDefaults.standard
        defaults.set(true, forKey: "hasLaunchedBefore")
        defaults.synchronize()
    }
    
    // MARK: - Notification Permission
    private func requestNotificationPermission() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, error in
            if granted {
                print("Notification permission granted")
            } else {
                print("Notification permission denied: \(error?.localizedDescription ?? "Unknown error")")
            }
        }
    }
    
    // MARK: - Main Window Setup
    private func setupMainWindow() {
        let contentView = MainContentView()
            .environmentObject(activityData)
        
        mainWindow = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 600, height: 500),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        
        mainWindow?.title = "Activity Tracker"
        mainWindow?.center()
        mainWindow?.isReleasedWhenClosed = false
        mainWindow?.contentView = NSHostingView(rootView: contentView)
        
        mainWindowController = NSWindowController(window: mainWindow)
        mainWindowController?.showWindow(nil)
        
        NSApp.activate(ignoringOtherApps: true)
        
        print("Main window created")
    }
    
    // MARK: - Setup Methods
    private func setupDatabase() {
        let dbDirectory = URL(fileURLWithPath: databasePath).deletingLastPathComponent()
        
        do {
            try FileManager.default.createDirectory(at: dbDirectory, withIntermediateDirectories: true)
            
            // Create SQLite database
            let db = try Connection(databasePath)
            
            try db.run("""
                CREATE TABLE IF NOT EXISTS activity_log (
                    id INTEGER PRIMARY KEY AUTOINCREMENT,
                    timestamp DATETIME DEFAULT CURRENT_TIMESTAMP,
                    activity_type TEXT,
                    details TEXT,
                    session_id TEXT
                )
            """)
            
            try db.run("""
                CREATE TABLE IF NOT EXISTS keystrokes (
                    id INTEGER PRIMARY KEY AUTOINCREMENT,
                    timestamp DATETIME DEFAULT CURRENT_TIMESTAMP,
                    key_code INTEGER,
                    key_name TEXT,
                    app_name TEXT,
                    session_id TEXT
                )
            """)
            
            try db.run("""
                CREATE TABLE IF NOT EXISTS mouse_activity (
                    id INTEGER PRIMARY KEY AUTOINCREMENT,
                    timestamp DATETIME DEFAULT CURRENT_TIMESTAMP,
                    x_position INTEGER,
                    y_position INTEGER,
                    button INTEGER,
                    session_id TEXT
                )
            """)
            
            print("Database initialized at: \(databasePath)")
            
        } catch {
            print("Database setup error: \(error)")
        }
    }
    
    private func setupStatusBar() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        
        if let button = statusItem?.button {
            button.title = "AT"
            button.action = #selector(toggleMainWindow)
            button.target = self
            button.toolTip = "Activity Tracker - Click to show main window"
        }
        
        setupPopover()
        print("Status bar item created")
    }
    
    private func setupPopover() {
        popover = NSPopover()
        popover?.contentSize = NSSize(width: 300, height: 200)
        popover?.behavior = .transient
        
        let popoverContent = PopoverContentView()
            .environmentObject(activityData)
        popover?.contentViewController = NSHostingController(rootView: popoverContent)
    }
    
    private func setupActivityMonitoring() {
        startActivityMonitoring()
    }
    
    private func setupLaunchAgent() {
        let launchAgentDir = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/LaunchAgents")
        
        let plistPath = launchAgentDir.appendingPathComponent("com.activitytracker.plist")
        
        let plistContent = """
        <?xml version="1.0" encoding="UTF-8"?>
        <!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
        <plist version="1.0">
        <dict>
            <key>Label</key>
            <string>com.activitytracker</string>
            <key>ProgramArguments</key>
            <array>
                <string>\(Bundle.main.executablePath!)</string>
            </array>
            <key>RunAtLoad</key>
            <true/>
            <key>KeepAlive</key>
            <true/>
            <key>StandardOutPath</key>
            <string>\(FileManager.default.homeDirectoryForCurrentUser.path)/Library/Logs/ActivityTracker.log</string>
            <key>StandardErrorPath</key>
            <string>\(FileManager.default.homeDirectoryForCurrentUser.path)/Library/Logs/ActivityTracker.log</string>
        </dict>
        </plist>
        """
        
        do {
            try FileManager.default.createDirectory(at: launchAgentDir, withIntermediateDirectories: true)
            try plistContent.write(to: plistPath, atomically: true, encoding: .utf8)
            print("Launch agent created at: \(plistPath.path)")
        } catch {
            print("Failed to create launch agent: \(error)")
        }
    }
    
    // MARK: - Permissions
    private func checkPermissions() {
        let accessibilityEnabled = AXIsProcessTrusted()
        let inputMonitoringEnabled = checkInputMonitoringPermission()
        
        print("Permission check (first launch):")
        print("   - Accessibility: \(accessibilityEnabled ? "OK" : "MISSING")")
        print("   - Input Monitoring: \(inputMonitoringEnabled ? "OK" : "MISSING")")
        
        // Отложенная проверка разрешений, чтобы избежать проблем с UI
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) { [weak self] in
            if !accessibilityEnabled || !inputMonitoringEnabled {
                self?.showPermissionsAlert()
            } else {
                self?.showPermissionsGrantedNotification()
            }
        }
    }
    
    private func logPermissionStatus() {
        let accessibilityEnabled = AXIsProcessTrusted()
        let inputMonitoringEnabled = checkInputMonitoringPermission()
        
        print("Permission status (subsequent launch):")
        print("   - Accessibility: \(accessibilityEnabled ? "OK" : "MISSING")")
        print("   - Input Monitoring: \(inputMonitoringEnabled ? "OK" : "MISSING")")
        
        // Если разрешения отсутствуют, показываем уведомление только один раз
        if !accessibilityEnabled || !inputMonitoringEnabled {
            let defaults = UserDefaults.standard
            let hasShownPermissionReminder = defaults.bool(forKey: "hasShownPermissionReminder")
            
            if !hasShownPermissionReminder {
                DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) { [weak self] in
                    self?.showPermissionReminder()
                }
                defaults.set(true, forKey: "hasShownPermissionReminder")
                defaults.synchronize()
            }
        }
    }
    
    private func checkInputMonitoringPermission() -> Bool {
        // Check if we have input monitoring permission
        let testEvent = CGEvent(mouseEventSource: nil, mouseType: .leftMouseDown, mouseCursorPosition: CGPoint.zero, mouseButton: .left)
        return testEvent != nil
    }
    
    private func showPermissionsAlert() {
        DispatchQueue.main.async { [weak self] in
            let alert = NSAlert()
            alert.messageText = "Permissions Required"
            alert.informativeText = """
            Activity Tracker needs permissions to monitor activity:
            
            Accessibility - for activity tracking
            Input Monitoring - for keyboard and mouse tracking
            
            Click 'Settings' to open Security & Privacy preferences.
            """
            alert.addButton(withTitle: "Settings")
            alert.addButton(withTitle: "Cancel")
            alert.alertStyle = .warning
            
            let response = alert.runModal()
            if response == .alertFirstButtonReturn {
                self?.openSystemPreferences()
            }
        }
    }
    
    private func showPermissionReminder() {
        DispatchQueue.main.async { [weak self] in
            let alert = NSAlert()
            alert.messageText = "Permissions Reminder"
            alert.informativeText = """
            Some permissions are still missing for optimal functionality.
            
            You can grant permissions anytime in System Preferences > Security & Privacy > Privacy
            
            Accessibility and Input Monitoring permissions are recommended for full activity tracking.
            """
            alert.addButton(withTitle: "Settings")
            alert.addButton(withTitle: "OK")
            alert.alertStyle = .informational
            
            let response = alert.runModal()
            if response == .alertFirstButtonReturn {
                self?.openSystemPreferences()
            }
        }
    }
    
    private func showPermissionsGrantedNotification() {
        let content = UNMutableNotificationContent()
        content.title = "Activity Tracker"
        content.body = "All permissions granted! Application is working."
        content.sound = UNNotificationSound.default
        
        let request = UNNotificationRequest(identifier: "permissions", content: content, trigger: nil)
        UNUserNotificationCenter.current().add(request) { error in
            if let error = error {
                print("Failed to show notification: \(error)")
            }
        }
    }
    
    private func openSystemPreferences() {
        let script = """
        tell application "System Preferences"
            activate
            set current pane to pane id "com.apple.preference.security"
        end tell
        """
        
        if let scriptObject = NSAppleScript(source: script) {
            var error: NSDictionary?
            scriptObject.executeAndReturnError(&error)
            if let error = error {
                print("Failed to open System Preferences: \(error)")
            }
        }
    }
    
    // MARK: - Activity Monitoring
    private func startActivityMonitoring() {
        isTracking = true
        
        // Monitor keystrokes - multiple event types for better coverage
        NSEvent.addGlobalMonitorForEvents(matching: .keyDown) { [weak self] event in
            self?.handleKeystroke(event)
        }
        
        NSEvent.addGlobalMonitorForEvents(matching: .flagsChanged) { [weak self] event in
            // Track modifier key changes as activity
            self?.handleModifierKeyChange(event)
        }
        
        // Monitor mouse clicks
        NSEvent.addGlobalMonitorForEvents(matching: .leftMouseDown) { [weak self] event in
            self?.handleMouseClick(event)
        }
        
        NSEvent.addGlobalMonitorForEvents(matching: .rightMouseDown) { [weak self] event in
            self?.handleMouseClick(event)
        }
        
        NSEvent.addGlobalMonitorForEvents(matching: .otherMouseDown) { [weak self] event in
            self?.handleMouseClick(event)
        }
        
        // Monitor mouse movement
        NSEvent.addGlobalMonitorForEvents(matching: .mouseMoved) { [weak self] event in
            self?.handleMouseMove(event)
        }
        
        print("Activity monitoring started with enhanced keyboard tracking")
    }
    
    private func stopActivityMonitoring() {
        isTracking = false
        print("Activity monitoring stopped")
    }
    
    // MARK: - Event Handlers
    private func handleKeystroke(_ event: NSEvent) {
        print("Keystroke detected: keyCode=\(event.keyCode), characters='\(event.characters ?? "")', modifierFlags=\(event.modifierFlags.rawValue)")
        
        // Update data model
        DispatchQueue.main.async { [weak self] in
            self?.activityData.updateKeystroke()
        }
        
        // Log to database with more details
        let appName = getCurrentAppName()
        logKeystroke(event.keyCode, keyName: event.characters ?? "", appName: appName)
        
        // Update UI
        DispatchQueue.main.async { [weak self] in
            self?.updateStatusBar()
        }
    }
    
    private func handleMouseClick(_ event: NSEvent) {
        print("Mouse click detected: button=\(event.buttonNumber), location=(\(event.locationInWindow.x), \(event.locationInWindow.y))")
        
        // Update data model
        DispatchQueue.main.async { [weak self] in
            self?.activityData.updateMouseClick()
        }
        
        // Log to database
        logMouseActivity(event.locationInWindow.x, y: event.locationInWindow.y, button: event.buttonNumber)
        
        // Update UI
        DispatchQueue.main.async { [weak self] in
            self?.updateStatusBar()
        }
    }
    
    private func handleMouseMove(_ event: NSEvent) {
        DispatchQueue.main.async { [weak self] in
            self?.activityData.updateActivity()
        }
    }
    
    // MARK: - Helper Methods
    private func getCurrentAppName() -> String {
        let workspace = NSWorkspace.shared
        if let frontmostApp = workspace.frontmostApplication {
            return frontmostApp.localizedName ?? "Unknown"
        }
        return "Unknown"
    }
    
    // MARK: - Database Logging
    private func logKeystroke(_ keyCode: UInt16, keyName: String) {
        do {
            let db = try Connection(databasePath)
            let sessionId = getSessionId()
            
            try db.run("""
                INSERT INTO keystrokes (key_code, key_name, session_id)
                VALUES (?, ?, ?)
            """, keyCode, keyName, sessionId)
            
        } catch {
            print("Failed to log keystroke: \(error)")
        }
    }
    
    private func logKeystroke(_ keyCode: UInt16, keyName: String, appName: String) {
        do {
            let db = try Connection(databasePath)
            let sessionId = getSessionId()
            
            try db.run("""
                INSERT INTO keystrokes (key_code, key_name, app_name, session_id)
                VALUES (?, ?, ?, ?)
            """, keyCode, keyName, appName, sessionId)
            
            print("Keystroke logged to database: keyCode=\(keyCode), app=\(appName)")
            
        } catch {
            print("Failed to log keystroke: \(error)")
        }
    }
    
    private func logMouseActivity(_ x: CGFloat, y: CGFloat, button: Int) {
        do {
            let db = try Connection(databasePath)
            let sessionId = getSessionId()
            
            try db.run("""
                INSERT INTO mouse_activity (x_position, y_position, button, session_id)
                VALUES (?, ?, ?, ?)
            """, Int(x), Int(y), button, sessionId)
            
        } catch {
            print("Failed to log mouse activity: \(error)")
        }
    }
    
    private func getSessionId() -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: Date())
    }
    
    // MARK: - UI Updates
    private func updateStatusBar() {
        if let button = statusItem?.button {
            let timeSinceLastActivity = Int(Date().timeIntervalSince(activityData.lastActivityTime))
            
            if timeSinceLastActivity < 60 {
                button.title = "AT"
                button.toolTip = "Active - last activity: \(timeSinceLastActivity) sec ago"
            } else if timeSinceLastActivity < 300 {
                button.title = "AT"
                button.toolTip = "Recent activity - last activity: \(timeSinceLastActivity) sec ago"
            } else {
                button.title = "AT"
                button.toolTip = "Inactive - last activity: \(timeSinceLastActivity) sec ago"
            }
        }
    }
    
    @objc private func toggleMainWindow() {
        if let window = mainWindow {
            if window.isVisible {
                window.orderOut(nil)
            } else {
                window.makeKeyAndOrderFront(nil)
                NSApp.activate(ignoringOtherApps: true)
            }
        }
    }
    
    @objc private func togglePopover() {
        if let popover = popover {
            if popover.isShown {
                popover.performClose(nil)
            } else {
                if let button = statusItem?.button {
                    popover.show(relativeTo: button.bounds, of: button, preferredEdge: NSRectEdge.minY)
                }
            }
        }
    }
}

// MARK: - SwiftUI Views
struct SplashScreenView: View {
    @Binding var logoScale: CGFloat
    @Binding var logoOpacity: Double
    @Binding var textOpacity: Double
    @Binding var progressOpacity: Double
    @Binding var progressValue: Double
    
    var body: some View {
        ZStack {
            // Градиентный фон
            LinearGradient(
                gradient: Gradient(colors: [
                    Color(red: 0.1, green: 0.1, blue: 0.2),
                    Color(red: 0.2, green: 0.2, blue: 0.4)
                ]),
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()
            
            VStack(spacing: 30) {
                Spacer()
                
                // Логотип
                VStack(spacing: 20) {
                    // Используем системную иконку как логотип
                    Image(systemName: "chart.bar.fill")
                        .font(.system(size: 80))
                        .foregroundColor(.white)
                        .scaleEffect(logoScale)
                        .opacity(logoOpacity)
                        .shadow(color: .white.opacity(0.3), radius: 10, x: 0, y: 0)
                    
                    Text("Activity Tracker")
                        .font(.system(size: 36, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                        .opacity(textOpacity)
                        .shadow(color: .black.opacity(0.3), radius: 2, x: 0, y: 1)
                    
                    Text("Professional Activity Monitoring")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundColor(.white.opacity(0.8))
                        .opacity(textOpacity)
                }
                
                // Progress bar
                VStack(spacing: 10) {
                    ProgressView(value: progressValue, total: 1.0)
                        .progressViewStyle(LinearProgressViewStyle(tint: .white))
                        .scaleEffect(x: 1.0, y: 2.0, anchor: .center)
                        .frame(width: 200)
                        .opacity(progressOpacity)
                    
                    Text("Initializing...")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(.white.opacity(0.7))
                        .opacity(progressOpacity)
                }
                
                Spacer()
                
                // Копирайт
                VStack(spacing: 8) {
                    Text("Developed by SystematicLabs")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(.white.opacity(0.7))
                    
                    Text("© 2025 All rights reserved")
                        .font(.system(size: 12))
                        .foregroundColor(.white.opacity(0.5))
                }
                .opacity(textOpacity)
                .padding(.bottom, 30)
            }
        }
        .frame(width: 500, height: 400)
        .onAppear {
            // Анимация логотипа
            withAnimation(.easeOut(duration: 1.0)) {
                logoScale = 1.0
                logoOpacity = 1.0
            }
            
            // Анимация текста
            withAnimation(.easeOut(duration: 1.0).delay(0.3)) {
                textOpacity = 1.0
            }
            
            // Анимация прогресс-бара
            withAnimation(.easeOut(duration: 0.5).delay(0.6)) {
                progressOpacity = 1.0
            }
            
            // Анимация прогресса
            withAnimation(.easeInOut(duration: 2.0).delay(0.8)) {
                progressValue = 1.0
            }
        }
    }
}

struct MainContentView: View {
    @EnvironmentObject var activityData: ActivityData
    @State private var currentTime = Date()
    @State private var showSplash = true
    @State private var logoScale: CGFloat = 0.8
    @State private var logoOpacity: Double = 0.0
    @State private var textOpacity: Double = 0.0
    @State private var progressOpacity: Double = 0.0
    @State private var progressValue: Double = 0.0
    
    var body: some View {
        ZStack {
            if showSplash {
                // Splash Screen
                SplashScreenView(
                    logoScale: $logoScale,
                    logoOpacity: $logoOpacity,
                    textOpacity: $textOpacity,
                    progressOpacity: $progressOpacity,
                    progressValue: $progressValue
                )
                .onAppear {
                    startSplashAnimation()
                }
            } else {
                // Main Content
                VStack(spacing: 20) {
                    HStack {
                        Image(systemName: "chart.bar.fill")
                            .font(.title)
                        Text("Activity Tracker")
                            .font(.title)
                            .fontWeight(.bold)
                    }
                    
                    VStack(spacing: 15) {
                        StatCard(
                            title: "Keystrokes",
                            value: "\(activityData.keystrokeCount)",
                            icon: "keyboard",
                            color: .blue
                        )
                        
                        StatCard(
                            title: "Mouse Clicks",
                            value: "\(activityData.mouseClickCount)",
                            icon: "cursorarrow.click",
                            color: .green
                        )
                        
                        StatCard(
                            title: "Last Activity",
                            value: timeAgoString(from: activityData.lastActivityTime),
                            icon: "clock",
                            color: .orange
                        )
                    }
                    
                    Spacer()
                    
                    VStack(spacing: 8) {
                        HStack {
                            Text("Real-time monitoring active")
                                .foregroundColor(.secondary)
                            Spacer()
                            Text(currentTime, style: .time)
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        
                        // Копирайт
                        HStack {
                            Text("Developed by SystematicLabs")
                                .font(.caption2)
                                .foregroundColor(.secondary)
                            Spacer()
                            Text("© 2025")
                                .font(.caption2)
                                .foregroundColor(.secondary)
                        }
                    }
                }
                .padding()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .onAppear {
                    // Update time every second
                    Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { _ in
                        currentTime = Date()
                    }
                }
            }
        }
    }
    
    private func startSplashAnimation() {
        // Анимация логотипа
        withAnimation(.easeOut(duration: 1.0)) {
            logoScale = 1.0
            logoOpacity = 1.0
        }
        
        // Анимация текста
        withAnimation(.easeOut(duration: 1.0).delay(0.3)) {
            textOpacity = 1.0
        }
        
        // Анимация прогресс-бара
        withAnimation(.easeOut(duration: 0.5).delay(0.6)) {
            progressOpacity = 1.0
        }
        
        // Анимация прогресса
        withAnimation(.easeInOut(duration: 2.0).delay(0.8)) {
            progressValue = 1.0
        }
        
        // Переход к основному интерфейсу через 4 секунды
        DispatchQueue.main.asyncAfter(deadline: .now() + 4.0) {
            withAnimation(.easeInOut(duration: 0.5)) {
                showSplash = false
            }
        }
    }
    
    private func timeAgoString(from date: Date) -> String {
        let timeInterval = Date().timeIntervalSince(date)
        
        if timeInterval < 60 {
            return "Just now"
        } else if timeInterval < 3600 {
            let minutes = Int(timeInterval / 60)
            return "\(minutes) min ago"
        } else {
            let hours = Int(timeInterval / 3600)
            return "\(hours) hours ago"
        }
    }
}

struct StatCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color
    
    var body: some View {
        HStack {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(color)
                .frame(width: 30)
            
            VStack(alignment: .leading) {
                Text(title)
                    .font(.caption)
                    .foregroundColor(.secondary)
                Text(value)
                    .font(.title2)
                    .fontWeight(.semibold)
            }
            
            Spacer()
        }
        .padding()
        .background(Color(.controlBackgroundColor))
        .cornerRadius(8)
    }
}

struct PopoverContentView: View {
    @EnvironmentObject var activityData: ActivityData
    
    var body: some View {
        VStack(spacing: 10) {
            Text("Activity Summary")
                .font(.headline)
            
            HStack {
                VStack {
                    Text("\(activityData.keystrokeCount)")
                        .font(.title2)
                        .fontWeight(.bold)
                    Text("Keystrokes")
                        .font(.caption)
                }
                
                Spacer()
                
                VStack {
                    Text("\(activityData.mouseClickCount)")
                        .font(.title2)
                        .fontWeight(.bold)
                    Text("Clicks")
                        .font(.caption)
                }
            }
            
            Divider()
            
            Text("Last activity: \(timeAgoString(from: activityData.lastActivityTime))")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding()
        .frame(width: 200)
    }
    
    private func timeAgoString(from date: Date) -> String {
        let timeInterval = Date().timeIntervalSince(date)
        
        if timeInterval < 60 {
            return "Just now"
        } else if timeInterval < 3600 {
            let minutes = Int(timeInterval / 60)
            return "\(minutes) min ago"
        } else {
            let hours = Int(timeInterval / 3600)
            return "\(hours) hours ago"
        }
    }
}

// MARK: - SQLite Support
import SQLite3

struct Connection {
    private var db: OpaquePointer?
    
    init(_ path: String) throws {
        if sqlite3_open(path, &db) != SQLITE_OK {
            throw DatabaseError.openFailed
        }
    }
    
    func run(_ sql: String, _ values: Any...) throws {
        var statement: OpaquePointer?
        
        if sqlite3_prepare_v2(db, sql, -1, &statement, nil) != SQLITE_OK {
            throw DatabaseError.prepareFailed
        }
        
        defer {
            sqlite3_finalize(statement)
        }
        
        for (index, value) in values.enumerated() {
            let idx = Int32(index + 1)
            
            switch value {
            case let string as String:
                sqlite3_bind_text(statement, idx, string, -1, nil)
            case let int as Int:
                sqlite3_bind_int64(statement, idx, Int64(int))
            case let int64 as Int64:
                sqlite3_bind_int64(statement, idx, int64)
            default:
                sqlite3_bind_null(statement, idx)
            }
        }
        
        if sqlite3_step(statement) != SQLITE_DONE {
            throw DatabaseError.executionFailed
        }
    }
}

enum DatabaseError: Error {
    case openFailed
    case prepareFailed
    case executionFailed
}
