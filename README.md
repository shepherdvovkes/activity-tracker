# Activity Tracker for macOS

A modern, native macOS application for tracking user activity in real-time. Built with Swift and SwiftUI.

## Features

- **Real-time Activity Monitoring**: Tracks keystrokes, mouse clicks, and mouse movements
- **Modern SwiftUI Interface**: Clean, native macOS interface with real-time updates
- **Persistent Window**: Main window stays open to show live statistics
- **Status Bar Integration**: Quick access via status bar icon
- **Database Storage**: SQLite database for persistent data storage
- **Auto-start**: Automatically launches on system startup
- **Permission Management**: Handles macOS security permissions gracefully

## Screenshots

The application features:
- Main window with live statistics
- Status bar icon for quick access
- Popover with activity summary
- Real-time data visualization

## Installation

### Quick Install
```bash
./install_activity_tracker.sh
```

### Manual Install
1. Clone or download the repository
2. Compile the application:
   ```bash
   swiftc -o ActivityTracker.app/Contents/MacOS/ActivityTracker ActivityTracker/main.swift ActivityTracker/ActivityTracker.swift -framework Cocoa -framework Foundation -framework CoreGraphics -framework IOKit -framework SwiftUI
   ```
3. Run the application:
   ```bash
   ./ActivityTracker.app/Contents/MacOS/ActivityTracker
   ```

## Usage

### Main Window
The main window displays:
- **Keystrokes**: Total number of keystrokes tracked
- **Mouse Clicks**: Total number of mouse clicks tracked
- **Last Activity**: Time since last detected activity
- **Real-time Clock**: Current time display

### Status Bar
- Click the "AT" icon in the status bar to show/hide the main window
- Hover over the icon to see activity status
- Right-click for additional options

### Permissions
The application requires:
- **Accessibility**: For activity tracking
- **Input Monitoring**: For keyboard and mouse monitoring

When first launched, the app will guide you through granting these permissions.

## Technical Details

### Architecture
- **Language**: Swift
- **UI Framework**: SwiftUI
- **Database**: SQLite
- **Event Monitoring**: NSEvent global monitors
- **Data Model**: ObservableObject pattern for real-time updates

### File Structure
```
ActivityTracker/
├── ActivityTracker.swift    # Main application logic
├── main.swift              # Application entry point
└── Info.plist              # Application metadata

Data Storage:
├── ~/Library/Application Support/ActivityTracker/activity.db
├── ~/Library/LaunchAgents/com.activitytracker.plist
└── ~/Library/Logs/ActivityTracker.log
```

### Database Schema
```sql
-- Activity log table
CREATE TABLE activity_log (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    timestamp DATETIME DEFAULT CURRENT_TIMESTAMP,
    activity_type TEXT,
    details TEXT,
    session_id TEXT
);

-- Keystrokes table
CREATE TABLE keystrokes (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    timestamp DATETIME DEFAULT CURRENT_TIMESTAMP,
    key_code INTEGER,
    key_name TEXT,
    session_id TEXT
);

-- Mouse activity table
CREATE TABLE mouse_activity (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    timestamp DATETIME DEFAULT CURRENT_TIMESTAMP,
    x_position INTEGER,
    y_position INTEGER,
    button INTEGER,
    session_id TEXT
);
```

## Development

### Prerequisites
- macOS 13.0 or later
- Xcode Command Line Tools
- Swift 5.0 or later

### Building from Source
```bash
# Clone the repository
git clone <repository-url>
cd activity-tracker

# Compile the application
swiftc -o ActivityTracker.app/Contents/MacOS/ActivityTracker \
    ActivityTracker/main.swift \
    ActivityTracker/ActivityTracker.swift \
    -framework Cocoa \
    -framework Foundation \
    -framework CoreGraphics \
    -framework IOKit \
    -framework SwiftUI

# Run the application
./ActivityTracker.app/Contents/MacOS/ActivityTracker
```

### Key Components

#### ActivityData (ObservableObject)
Manages the application's data model with real-time updates:
- `keystrokeCount`: Total keystrokes
- `mouseClickCount`: Total mouse clicks
- `lastActivityTime`: Timestamp of last activity

#### MainContentView (SwiftUI)
Main application window with:
- Real-time statistics display
- Modern card-based UI
- Live clock updates

#### ActivityTrackerApp (NSApplicationDelegate)
Core application logic:
- Event monitoring setup
- Database management
- Permission handling
- Status bar integration

## Troubleshooting

### Common Issues

#### Application Won't Start
```bash
# Check permissions
chmod +x ActivityTracker.app/Contents/MacOS/ActivityTracker

# Remove quarantine
xattr -rd com.apple.quarantine ActivityTracker.app
```

#### No Activity Tracking
1. Check System Preferences > Security & Privacy > Privacy
2. Ensure ActivityTracker is added to:
   - Accessibility
   - Input Monitoring

#### Status Bar Icon Missing
- Restart the application
- Check if the app is running in background
- Verify status bar has space available

### Logs
Check application logs at:
```bash
tail -f ~/Library/Logs/ActivityTracker.log
```

### Database
View stored data:
```bash
sqlite3 ~/Library/Application\ Support/ActivityTracker/activity.db
```

## Security & Privacy

- **Local Storage**: All data is stored locally on your machine
- **No Network Access**: The application does not send data anywhere
- **Permission-Based**: Only tracks activity when permissions are granted
- **Transparent**: All tracking is visible in the main window

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Test thoroughly
5. Submit a pull request

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Support

For issues and questions:
1. Check the troubleshooting section
2. Review the logs
3. Open an issue on GitHub

## Version History

- **v1.0.0**: Initial release with SwiftUI interface
- Real-time activity tracking
- Modern macOS interface
- Database storage
- Auto-start functionality
