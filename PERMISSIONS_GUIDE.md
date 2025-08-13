# Activity Tracker - Permissions Guide

## Overview

Activity Tracker implements a smart permission system that only requests permissions once during the first launch, providing a smooth user experience without repeated permission dialogs.

## Permission Flow

### First Launch
When the application is launched for the first time:

1. **Splash Screen** appears with SystematicLabs branding
2. **Notification Permission** is requested (optional)
3. **Permission Check** runs after splash screen
4. **Permission Dialog** appears if permissions are missing
5. **Settings** button opens System Preferences
6. **First Launch Flag** is set to prevent future requests

### Subsequent Launches
On all subsequent launches:

1. **Splash Screen** appears (without permission requests)
2. **Permission Status** is logged to console
3. **Reminder Dialog** appears only once if permissions are still missing
4. **Application** continues to work with available permissions

## Permission Types

### Required Permissions

#### Accessibility
- **Purpose**: Monitor user activity and system events
- **Location**: System Preferences > Security & Privacy > Privacy > Accessibility
- **Status**: Required for full functionality

#### Input Monitoring
- **Purpose**: Track keyboard and mouse input
- **Location**: System Preferences > Security & Privacy > Privacy > Input Monitoring
- **Status**: Required for full functionality

### Optional Permissions

#### Notifications
- **Purpose**: Show system notifications
- **Location**: System Preferences > Notifications & Focus > Activity Tracker
- **Status**: Optional, enhances user experience

## Technical Implementation

### First Launch Detection
```swift
private func isFirstLaunch() -> Bool {
    let defaults = UserDefaults.standard
    return !defaults.bool(forKey: "hasLaunchedBefore")
}

private func markFirstLaunchComplete() {
    let defaults = UserDefaults.standard
    defaults.set(true, forKey: "hasLaunchedBefore")
    defaults.synchronize()
}
```

### Permission Checking
```swift
private func checkPermissions() {
    let accessibilityEnabled = AXIsProcessTrusted()
    let inputMonitoringEnabled = checkInputMonitoringPermission()
    
    // Show permission dialog only on first launch
    if !accessibilityEnabled || !inputMonitoringEnabled {
        showPermissionsAlert()
    }
}
```

### Status Logging
```swift
private func logPermissionStatus() {
    let accessibilityEnabled = AXIsProcessTrusted()
    let inputMonitoringEnabled = checkInputMonitoringPermission()
    
    print("Permission status (subsequent launch):")
    print("   - Accessibility: \(accessibilityEnabled ? "OK" : "MISSING")")
    print("   - Input Monitoring: \(inputMonitoringEnabled ? "OK" : "MISSING")")
}
```

## User Experience

### First Launch Experience
1. **Splash Screen**: Beautiful animated splash with SystematicLabs branding
2. **Permission Request**: Clear explanation of why permissions are needed
3. **Settings Integration**: Direct link to System Preferences
4. **Graceful Handling**: App continues to work even without permissions

### Subsequent Launch Experience
1. **Quick Start**: No permission dialogs
2. **Status Logging**: Permission status logged to console
3. **Optional Reminder**: One-time reminder if permissions are missing
4. **Seamless Operation**: App works with available permissions

## Testing

### Reset First Launch
To test the first launch experience:

```bash
./reset_first_launch.sh
```

This script:
- Stops the application
- Clears UserDefaults
- Removes cached settings
- Allows testing of first launch flow

### Manual Reset
```bash
# Stop application
pkill -f ActivityTracker

# Clear settings
defaults delete com.systematiclabs.activitytracker hasLaunchedBefore
defaults delete com.systematiclabs.activitytracker hasShownPermissionReminder

# Restart application
./ActivityTracker.app/Contents/MacOS/ActivityTracker
```

## Console Output

### First Launch
```
Activity Tracker starting...
Permission check (first launch):
   - Accessibility: MISSING
   - Input Monitoring: OK
```

### Subsequent Launches
```
Activity Tracker starting...
Permission status (subsequent launch):
   - Accessibility: MISSING
   - Input Monitoring: OK
```

## Troubleshooting

### Permission Issues
1. **Check System Preferences**: Ensure ActivityTracker is in the permission lists
2. **Reset Settings**: Use `./reset_first_launch.sh` to test first launch
3. **Check Console**: Review permission status in console output
4. **Manual Grant**: Manually add ActivityTracker to permission lists

### App Behavior
- **Without Permissions**: App works with limited functionality
- **With Permissions**: Full activity tracking enabled
- **Partial Permissions**: App adapts to available permissions

## Best Practices

### For Users
1. **Grant Permissions**: Allow permissions for full functionality
2. **Check Settings**: Verify permissions in System Preferences
3. **Restart App**: Restart after granting permissions
4. **Contact Support**: If issues persist

### For Developers
1. **Test First Launch**: Use reset script to test permission flow
2. **Monitor Console**: Check permission status in logs
3. **Handle Gracefully**: App should work without permissions
4. **Clear Communication**: Explain why permissions are needed

## Security & Privacy

### Data Protection
- **Local Storage**: All data stored locally
- **No Network**: No data transmitted
- **Permission-Based**: Only tracks with user consent
- **Transparent**: All tracking visible in app

### User Control
- **Revoke Permissions**: Users can revoke permissions anytime
- **Delete Data**: Users can delete all tracked data
- **App Removal**: Complete removal removes all data
- **Privacy First**: Minimal data collection

---

**The permission system ensures a smooth user experience while respecting user privacy and system security.**
