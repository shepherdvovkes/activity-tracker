# Activity Tracker - User Guide

## Overview

Activity Tracker is a modern macOS application that monitors your computer activity in real-time. It tracks keystrokes, mouse clicks, and mouse movements, providing you with detailed statistics about your computer usage.

## Getting Started

### First Launch

1. **Run the application**:
   ```bash
   ./ActivityTracker.app/Contents/MacOS/ActivityTracker
   ```

2. **Main window appears**: You'll see a window with live statistics showing:
   - Keystrokes count
   - Mouse clicks count
   - Last activity time
   - Current time

3. **Status bar icon**: Look for "AT" in your menu bar (top-right of screen)

### Permissions

The app may request permissions for:
- **Accessibility**: Required for activity tracking
- **Input Monitoring**: Required for keyboard and mouse monitoring

If prompted:
1. Click "Settings" in the permission dialog
2. Go to System Preferences > Security & Privacy > Privacy
3. Add ActivityTracker to the lists for:
   - Accessibility
   - Input Monitoring

## Interface

### Main Window

The main window displays real-time statistics:

```
┌─────────────────────────────────────┐
│ 📊 Activity Tracker                 │
├─────────────────────────────────────┤
│ ⌨️  Keystrokes: 1,234              │
│ 🖱️  Mouse Clicks: 567              │
│ ⏰  Last Activity: Just now         │
├─────────────────────────────────────┤
│ Real-time monitoring active         │
│ Current time: 4:25:30 PM           │
└─────────────────────────────────────┘
```

**Features:**
- **Persistent**: Window stays open and visible
- **Real-time updates**: Numbers update as you use your computer
- **Resizable**: You can resize the window as needed
- **Always on top**: Option to keep window visible

### Status Bar

The status bar shows "AT" icon with tooltips:

- **Hover over "AT"**: Shows activity status
- **Click "AT"**: Shows/hides main window
- **Status indicators**:
  - Active: Recent activity (within 1 minute)
  - Recent: Activity 1-5 minutes ago
  - Inactive: No activity for 5+ minutes

## Data Collection

### What's Tracked

1. **Keystrokes**: Every key press on your keyboard
2. **Mouse Clicks**: Left and right mouse button clicks
3. **Mouse Movement**: General mouse activity
4. **Timestamps**: When each activity occurred

### What's NOT Tracked

- **Key content**: Only counts presses, not what you type
- **Screenshots**: No screen capture
- **Network data**: No internet activity monitoring
- **File access**: No file system monitoring

### Data Storage

All data is stored locally in:
```
~/Library/Application Support/ActivityTracker/activity.db
```

**Database tables:**
- `keystrokes`: Individual key presses
- `mouse_activity`: Mouse clicks and positions
- `activity_log`: General activity events

## Usage Scenarios

### Productivity Monitoring

Track your work patterns:
- How many keystrokes per day
- Mouse activity patterns
- Active vs inactive periods

### Time Tracking

Use the "Last Activity" feature to:
- Monitor breaks from work
- Track focus periods
- Identify productivity patterns

### Data Analysis

Export data for analysis:
```bash
sqlite3 ~/Library/Application\ Support/ActivityTracker/activity.db
```

## Auto-Start

The app automatically:
- Creates a Launch Agent for auto-start
- Runs when you log into your Mac
- Continues monitoring in background

**Location**: `~/Library/LaunchAgents/com.activitytracker.plist`

## Troubleshooting

### App Won't Start

```bash
# Check permissions
chmod +x ActivityTracker.app/Contents/MacOS/ActivityTracker

# Remove quarantine
xattr -rd com.apple.quarantine ActivityTracker.app

# Check logs
tail -f ~/Library/Logs/ActivityTracker.log
```

### No Activity Tracking

1. **Check permissions**:
   - System Preferences > Security & Privacy > Privacy
   - Ensure ActivityTracker is in Accessibility and Input Monitoring

2. **Restart the app**:
   ```bash
   pkill -f ActivityTracker
   ./ActivityTracker.app/Contents/MacOS/ActivityTracker
   ```

### Status Bar Icon Missing

- Check if app is running: `ps aux | grep ActivityTracker`
- Restart the application
- Ensure menu bar has space available

### Database Issues

```bash
# Check database
sqlite3 ~/Library/Application\ Support/ActivityTracker/activity.db ".tables"

# Reset database (if needed)
rm ~/Library/Application\ Support/ActivityTracker/activity.db
```

## Advanced Usage

### Command Line Control

```bash
# Start the app
./ActivityTracker.app/Contents/MacOS/ActivityTracker

# Stop the app
pkill -f ActivityTracker

# Check if running
ps aux | grep ActivityTracker

# View logs
tail -f ~/Library/Logs/ActivityTracker.log
```

### Data Export

Export data to CSV:
```bash
sqlite3 ~/Library/Application\ Support/ActivityTracker/activity.db \
  "SELECT timestamp, 'keystroke' as type, key_name as details FROM keystrokes 
   UNION ALL 
   SELECT timestamp, 'mouse_click' as type, 'button ' || button as details FROM mouse_activity 
   ORDER BY timestamp;" > activity_export.csv
```

### Custom Queries

```bash
# Total keystrokes today
sqlite3 ~/Library/Application\ Support/ActivityTracker/activity.db \
  "SELECT COUNT(*) FROM keystrokes WHERE DATE(timestamp) = DATE('now');"

# Activity by hour
sqlite3 ~/Library/Application\ Support/ActivityTracker/activity.db \
  "SELECT strftime('%H', timestamp) as hour, COUNT(*) as count 
   FROM keystrokes 
   WHERE DATE(timestamp) = DATE('now') 
   GROUP BY hour ORDER BY hour;"
```

## Privacy & Security

### Data Privacy

- **Local only**: All data stays on your computer
- **No network**: App never sends data anywhere
- **Your control**: You can delete data anytime
- **Transparent**: All tracking is visible in the app

### Security

- **Permissions required**: App only works with your consent
- **No keylogging**: Doesn't record what you type
- **No screenshots**: Never captures your screen
- **No file access**: Doesn't read your files

### Data Management

```bash
# Delete all data
rm ~/Library/Application\ Support/ActivityTracker/activity.db

# Backup data
cp ~/Library/Application\ Support/ActivityTracker/activity.db ~/Desktop/activity_backup.db
```

## Tips & Tricks

### Window Management

- **Keep visible**: Position window where you can see it
- **Resize**: Make it larger for better visibility
- **Minimize**: Use status bar icon to show/hide

### Productivity Tips

- **Monitor breaks**: Watch "Last Activity" to track focus
- **Set goals**: Aim for certain keystroke counts per day
- **Pattern analysis**: Use data to optimize work habits

### Performance

- **Lightweight**: App uses minimal system resources
- **Background**: Runs efficiently in background
- **No impact**: Doesn't affect computer performance

## Support

### Getting Help

1. **Check this guide** for common issues
2. **Review logs**: `tail -f ~/Library/Logs/ActivityTracker.log`
3. **Restart app**: Often fixes most issues
4. **Check permissions**: Most common cause of problems

### Common Questions

**Q: Is my data secure?**
A: Yes, all data is stored locally and never sent anywhere.

**Q: Does it slow down my computer?**
A: No, the app is very lightweight and efficient.

**Q: Can I stop tracking temporarily?**
A: Yes, just quit the app or close the main window.

**Q: How do I completely remove the app?**
A: Delete the app file and run: `rm -rf ~/Library/Application\ Support/ActivityTracker`

## Version Information

- **Current Version**: 1.0.0
- **Platform**: macOS 13.0+
- **Language**: Swift with SwiftUI
- **Database**: SQLite
- **License**: MIT

---

**Enjoy tracking your productivity with Activity Tracker!**
