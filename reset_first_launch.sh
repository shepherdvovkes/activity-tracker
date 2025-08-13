#!/bin/bash

# Reset First Launch Settings
# This script resets the first launch settings to test the permission flow

echo "🔄 Resetting Activity Tracker first launch settings..."
echo "=================================================="

# Stop the application if running
echo "🛑 Stopping Activity Tracker..."
pkill -f ActivityTracker || true

# Reset UserDefaults
echo "🗑️  Clearing UserDefaults..."
defaults delete com.systematiclabs.activitytracker hasLaunchedBefore 2>/dev/null || true
defaults delete com.systematiclabs.activitytracker hasShownPermissionReminder 2>/dev/null || true

# Clear any cached settings
echo "🧹 Clearing cached settings..."
rm -f ~/Library/Preferences/com.systematiclabs.activitytracker.plist 2>/dev/null || true

echo ""
echo "✅ Settings reset complete!"
echo ""
echo "📋 What was reset:"
echo "   • First launch flag"
echo "   • Permission reminder flag"
echo "   • Cached preferences"
echo ""
echo "🚀 Next time you run ActivityTracker, it will behave like a first launch:"
echo "   • Show permission requests"
echo "   • Display splash screen"
echo "   • Request notification permissions"
echo ""
echo "To test, run: ./ActivityTracker.app/Contents/MacOS/ActivityTracker"
