# Activity Tracker - Splash Screen

## Overview

Activity Tracker features a beautiful, animated splash screen that appears when the application starts. The splash screen showcases the SystematicLabs branding and provides visual feedback during application initialization.

## Features

### Visual Design
- **Gradient Background**: Dark blue gradient for professional appearance
- **Animated Logo**: Large chart icon with scaling and opacity animations
- **Progress Bar**: Visual indication of initialization progress
- **Company Branding**: SystematicLabs copyright and branding

### Animation Sequence
1. **Logo Animation** (0-1s): Logo scales up and fades in
2. **Text Animation** (0.3-1.3s): Title and subtitle fade in
3. **Progress Bar** (0.6-1.1s): Progress bar appears
4. **Progress Animation** (0.8-2.8s): Progress bar fills up
5. **Auto-close** (4s): Splash screen closes automatically

## Technical Implementation

### SplashScreenView Structure
```swift
struct SplashScreenView: View {
    @State private var logoScale: CGFloat = 0.8
    @State private var logoOpacity: Double = 0.0
    @State private var textOpacity: Double = 0.0
    @State private var progressOpacity: Double = 0.0
    @State private var progressValue: Double = 0.0
    
    // View implementation with animations
}
```

### Key Components

#### Logo
- **Icon**: `chart.bar.fill` (SF Symbol)
- **Size**: 80pt
- **Color**: White with shadow effect
- **Animation**: Scale and opacity

#### Text Elements
- **Title**: "Activity Tracker" (36pt, bold, rounded)
- **Subtitle**: "Professional Activity Monitoring" (16pt, medium)
- **Animation**: Opacity fade-in

#### Progress Bar
- **Style**: Linear progress view
- **Color**: White
- **Size**: 200pt width, 2x height
- **Animation**: Opacity and value progression

#### Copyright
- **Company**: "Developed by SystematicLabs"
- **Copyright**: "© 2025 All rights reserved"
- **Style**: Medium weight, secondary opacity

## Branding Elements

### SystematicLabs Integration
- **Bundle Identifier**: `com.systematiclabs.activitytracker`
- **Copyright**: "Copyright © 2025 SystematicLabs. All rights reserved."
- **Company Name**: Displayed prominently on splash screen
- **Year**: Updated to 2025

### Visual Identity
- **Color Scheme**: Dark blue gradient background
- **Typography**: System fonts with rounded design
- **Icons**: SF Symbols for consistency
- **Shadows**: Subtle shadow effects for depth

## Customization

### Changing Colors
```swift
LinearGradient(
    gradient: Gradient(colors: [
        Color(red: 0.1, green: 0.1, blue: 0.2),  // Top color
        Color(red: 0.2, green: 0.2, blue: 0.4)   // Bottom color
    ]),
    startPoint: .topLeading,
    endPoint: .bottomTrailing
)
```

### Adjusting Timing
```swift
// Logo animation
withAnimation(.easeOut(duration: 1.0)) {
    logoScale = 1.0
    logoOpacity = 1.0
}

// Auto-close timing
DispatchQueue.main.asyncAfter(deadline: .now() + 4.0) {
    splashWindow.close()
}
```

### Modifying Text
```swift
Text("Activity Tracker")
    .font(.system(size: 36, weight: .bold, design: .rounded))

Text("Developed by SystematicLabs")
    .font(.system(size: 14, weight: .medium))
```

## Integration

### Application Launch
The splash screen is automatically shown when the application starts:

```swift
func applicationDidFinishLaunching(_ notification: Notification) {
    // Show splash screen first
    showSplashScreen()
    
    // Continue with other initialization
    setupDatabase()
    setupStatusBar()
    // ...
}
```

### Window Configuration
```swift
let splashWindow = NSWindow(
    contentRect: NSRect(x: 0, y: 0, width: 500, height: 400),
    styleMask: [.titled],
    backing: .buffered,
    defer: false
)

splashWindow.title = "Activity Tracker"
splashWindow.center()
splashWindow.level = .floating
splashWindow.isOpaque = false
splashWindow.backgroundColor = NSColor.clear
```

## Future Enhancements

### Potential Improvements
1. **Custom Logo**: Replace SF Symbol with actual SystematicLabs logo
2. **Loading States**: Show actual initialization progress
3. **Skip Option**: Allow users to skip splash screen
4. **Sound Effects**: Add subtle audio feedback
5. **Multiple Languages**: Localize text content

### Logo Integration
To use a custom logo image:
```swift
Image(nsImage: NSImage(named: "systematiclabs-logo")!)
    .resizable()
    .aspectRatio(contentMode: .fit)
    .frame(width: 120, height: 120)
```

## Accessibility

### VoiceOver Support
- All text elements are accessible
- Progress bar provides audio feedback
- Animations respect system accessibility settings

### High Contrast Mode
- Colors adapt to system high contrast settings
- Text remains readable in all modes
- Progress bar maintains visibility

## Performance

### Optimization
- **Lightweight**: Minimal resource usage
- **Smooth Animations**: 60fps animations
- **Quick Loading**: Fast initialization
- **Memory Efficient**: Proper cleanup after display

### Timing
- **Total Duration**: 4 seconds
- **Animation Duration**: 2.8 seconds
- **Fade-out**: 1.2 seconds
- **Auto-close**: Immediate after completion

---

**The splash screen provides a professional first impression while maintaining the SystematicLabs brand identity throughout the application.**
