# Voice Keyboard

A voice-to-text keyboard extension for iOS that allows you to dictate text using speech recognition.

## Features

- Voice recording with real-time speech recognition
- Custom keyboard extension for easy text input
- Shared data between main app and keyboard extension
- Error handling and debugging tools

## Setup Instructions

### 1. Install the App
1. Build and install the app on your iOS device
2. Go to Settings → General → Keyboard → Keyboards
3. Tap "Add New Keyboard" and select "Voice Keyboard"
4. Enable "Allow Full Access" for the keyboard extension

### 2. Grant Permissions
1. Open the Voice Keyboard app
2. Tap "Open Voice Recorder" 
3. Grant microphone and speech recognition permissions when prompted

### 3. Use the Keyboard
1. Open any app with a text field
2. Switch to the Voice Keyboard
3. Tap the voice button to open the recorder
4. Speak your text and tap "Send to Keyboard"
5. The text will appear in your current text field

## Troubleshooting

### Common Issues

#### "Failed to open voice recorder"
- **Cause**: XPC communication issues or permission problems
- **Solution**: 
  - Check that microphone and speech recognition permissions are granted
  - Restart the app and try again
  - Use the Debug Information screen to check permission status

#### "CFPrefsPlistSource error"
- **Cause**: App group configuration issues
- **Solution**:
  - Ensure both main app and extension have the same app group identifier
  - Check that app group entitlements are properly configured
  - Verify the app group exists in your Apple Developer account

#### "XPC handshake timeout"
- **Cause**: Communication issues between main app and extension
- **Solution**:
  - Force quit both the main app and any apps using the keyboard
  - Restart your device
  - Reinstall the app

### Debug Information

The app includes a debug screen that shows:
- Current permission status
- App group access status
- Speech recognizer state
- Error messages

To access debug information:
1. Open the Voice Keyboard app
2. Tap "Debug Information"
3. Check the status of all components

### Permission Status Codes

**Microphone Permission:**
- 0: Not determined
- 1: Denied
- 2: Granted

**Speech Recognition Permission:**
- 0: Not determined
- 1: Denied
- 2: Restricted
- 3: Authorized

## Technical Details

### App Group
- Identifier: `group.com.Aniket.kumar.VoiceKeyboard`
- Used for sharing data between main app and keyboard extension
- Stores transcription data and timestamps

### URL Scheme
- Scheme: `voicekeyboard://`
- Used to open the main app from the keyboard extension

### Dependencies
- Speech framework for speech recognition
- AVFoundation for audio recording
- SwiftUI for user interface

## Development

### Project Structure
```
VoiceKeyboard/
├── Shared/                    # Shared code between app and extension
│   ├── Constants.swift
│   └── SharedDataManager.swift
├── VoiceKeyboard/            # Main app
│   ├── ContentView.swift
│   ├── MainAppVoiceRecorder.swift
│   ├── SpeechRecognizer.swift
│   └── VoiceKeyboardApp.swift
└── VoiceKeyboardExtension/   # Keyboard extension
    ├── KeyboardViewController.swift
    ├── VoiceKeyboardView.swift
    └── AudioRecorder.swift
```

### Key Components

1. **SpeechRecognizer**: Handles speech recognition and audio recording
2. **SharedDataManager**: Manages data sharing between app and extension
3. **VoiceKeyboardView**: Keyboard extension UI
4. **MainAppVoiceRecorderView**: Main app recording interface

## Support

If you continue to experience issues:
1. Check the debug information screen
2. Verify all permissions are granted
3. Ensure the keyboard extension is properly enabled
4. Try reinstalling the app
