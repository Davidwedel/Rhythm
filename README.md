# Rhythm BPM

A Qt/C++ cross-platform mobile application that detects BPM (beats per minute) by analyzing shake patterns from the device's accelerometer.

## Features

- **Shake-based BPM Detection**: Shake your device to the beat of a song, and the app calculates the BPM
- **Real-time BPM Display**: See the BPM update in real-time as you shake
- **Android Overlay**: When the app goes to background on Android, a floating overlay shows the current BPM over other apps
- **iOS Support**: Full foreground support on iOS (overlays not supported due to platform restrictions)
- **Visual Feedback**: Pulse animation on each detected shake

## How It Works

1. The app uses the device's accelerometer to detect shake motions
2. Each shake is timestamped
3. The intervals between shakes are analyzed to calculate BPM using median interval
4. BPM is calculated using the most recent shakes (up to 10) within the last 10 seconds
5. BPM resets to 0 if no shakes detected for 3 seconds
6. Valid BPM range: 30-300 BPM

## Requirements

### Development
- Qt 5.15 or later with the following modules:
  - Qt Quick
  - Qt Sensors
  - Qt AndroidExtras (for Android)
- Android SDK (for Android builds)
- Xcode (for iOS builds)

### Runtime
- Android 6.0 (API 23) or later
- iOS 11.0 or later
- Device with accelerometer sensor

## Building

### Android

1. Open Qt Creator
2. Load `RhythmBPM.pro`
3. Select an Android kit
4. Build and run
5. On first run, grant the "Draw over other apps" permission when prompted

Alternatively, use qmake from command line:
```bash
qmake RhythmBPM.pro
make
make install INSTALL_ROOT=/path/to/android/build
androiddeployqt --input android-RhythmBPM-deployment-settings.json --output /path/to/android/build
```

### iOS

1. Open Qt Creator
2. Load `RhythmBPM.pro`
3. Select an iOS kit
4. Build and run

Alternatively, use qmake from command line:
```bash
qmake RhythmBPM.pro -spec macx-ios-clang CONFIG+=iphoneos
make
```

## Usage

1. **Launch the app**
2. **Tap "Start"** to begin shake detection
3. **Shake your device** to the beat of a song
4. Watch the BPM value update in the center circle
5. **On Android**: Put the app in the background to see the BPM overlay
6. **Tap "Reset"** to clear the current BPM and start fresh
7. **Tap "Stop"** to stop shake detection

## Permissions

### Android
- `SYSTEM_ALERT_WINDOW`: Required for displaying the BPM overlay over other apps
- `FOREGROUND_SERVICE`: Required to keep the overlay service running
- Accelerometer access: Required for shake detection

### iOS
- Motion usage: Required for accelerometer access

## Architecture

### Core Components

- **ShakeDetector** (`shakedetector.h/cpp`): C++ class that:
  - Manages accelerometer sensor
  - Detects shake motions based on acceleration magnitude
  - Calculates BPM from shake intervals
  - Exposes properties to QML

- **OverlayManager** (`main.cpp`): Platform-specific manager that:
  - On Android: Controls the overlay service via JNI
  - On iOS: No-op implementation (overlays not supported)

- **OverlayService** (Android only, `android/src/.../OverlayService.java`):
  - Foreground service that displays BPM overlay
  - Creates a floating window over other apps
  - Updates BPM text in real-time

- **QML UI** (`main.qml`):
  - Main application interface
  - Circular BPM display with animations
  - Start/Stop/Reset controls
  - Handles app state changes for overlay management

## Configuration

### Shake Detection Parameters

You can adjust these constants in `shakedetector.h`:

- `SHAKE_THRESHOLD`: Acceleration magnitude threshold (default: 20.0 m/s²)
- `SHAKE_COOLDOWN_MS`: Minimum time between shakes (default: 200 ms)
- `MAX_SHAKE_HISTORY`: Number of shakes tracked (default: 10)
- `BPM_CALC_INTERVAL_MS`: BPM recalculation frequency (default: 500 ms)

## Known Limitations

- **iOS**: Cannot display overlays over other apps due to platform sandboxing
- **BPM Range**: Only detects BPM between 30-300
- **Shake Sensitivity**: May need adjustment for different devices
- **Background Operation**: On Android, the overlay requires "Draw over other apps" permission

## License

This project is provided as-is for educational and personal use.

## Troubleshooting

### Android overlay not showing
- Ensure "Draw over other apps" permission is granted
- Go to Settings → Apps → Rhythm BPM → Advanced → Display over other apps

### BPM not detecting
- Try shaking harder
- Adjust `SHAKE_THRESHOLD` in `shakedetector.h`
- Make sure the app has permission to access motion sensors

### Build errors
- Ensure Qt version is 5.15 or later
- Verify Qt Sensors module is installed
- For Android: Check Android SDK is properly configured
- For iOS: Ensure Xcode is installed with iOS SDK
