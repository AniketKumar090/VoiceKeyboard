import SwiftUI

@main
struct VoiceKeyboardApp: App {
    @State private var shouldOpenVoiceRecorder = false
    @State private var isAppActive = false
    @State private var comingFromKeyboard = false
    
    var body: some Scene {
        WindowGroup {
            Group {
                if shouldOpenVoiceRecorder || comingFromKeyboard {
                    // Direct to voice recorder when opened via URL scheme
                    KeyboardTriggeredVoiceRecorderView(
                        isPresented: Binding(
                            get: { shouldOpenVoiceRecorder || comingFromKeyboard },
                            set: { newValue in
                                shouldOpenVoiceRecorder = newValue
                                comingFromKeyboard = newValue
                            }
                        )
                    )
                } else {
                    // Normal app home screen
                    ContentView()
                }
            }
            .onOpenURL { url in
                handleURL(url)
            }
            .onAppear {
                isAppActive = true
                print("App appeared - shouldOpenVoiceRecorder: \(shouldOpenVoiceRecorder)")
            }
            .onDisappear {
                isAppActive = false
                print("App disappeared")
            }
        }
    }
    
    private func handleURL(_ url: URL) {
        print("Received URL: \(url)")
        print("URL scheme: \(url.scheme ?? "nil")")
        print("URL host: \(url.host ?? "nil")")
        print("URL path: \(url.path)")
        
        // Handle different URL patterns
        if url.scheme == "voicekeyboard" {
            switch url.host {
            case "record":
                print("Opening voice recorder from keyboard URL")
                comingFromKeyboard = true
                shouldOpenVoiceRecorder = true
            case "open":
                print("Opening app from keyboard URL")
                comingFromKeyboard = true
                shouldOpenVoiceRecorder = true
            default:
                print("Unknown URL host: \(url.host ?? "nil")")
                // Still try to open voice recorder as fallback
                comingFromKeyboard = true
                shouldOpenVoiceRecorder = true
            }
        }
    }
}

// Specialized view for when opened from keyboard
struct KeyboardTriggeredVoiceRecorderView: View {
    @Binding var isPresented: Bool
    @StateObject private var speechRecognizer = SpeechRecognizer()
    @StateObject private var sharedDataManager = SharedDataManager()
    @State private var isListening = false
    @State private var recognizedText = ""
    @State private var statusMessage = "Ready to record for keyboard"
    @State private var showSendButton = false
    @State private var autoStarted = false
    
    var body: some View {
        NavigationView {
            VStack(spacing: 24) {
                // Header
                VStack(spacing: 8) {
                    HStack {
                        Image(systemName: "keyboard")
                            .font(.title2)
                            .foregroundColor(.blue)
                        
                        Text("Voice Keyboard Recorder")
                            .font(.title2)
                            .fontWeight(.bold)
                    }
                    
                    Text(statusMessage)
                        .font(.subheadline)
                        .foregroundColor(statusColor)
                        .multilineTextAlignment(.center)
                }
                
                // Recognized text display
                if !recognizedText.isEmpty {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                Text("Transcribed Text:")
                                    .font(.headline)
                                    .foregroundColor(.primary)
                                Spacer()
                                
                                if !isListening {
                                    Button("Clear") {
                                        recognizedText = ""
                                        showSendButton = false
                                    }
                                    .font(.caption)
                                    .foregroundColor(.red)
                                }
                            }
                            
                            Text(recognizedText)
                                .padding()
                                .background(Color(.systemGray6))
                                .cornerRadius(12)
                                .font(.body)
                        }
                    }
                    .frame(maxHeight: 200)
                } else {
                    // Placeholder when no text
                    VStack(spacing: 16) {
                        Image(systemName: "waveform")
                            .font(.system(size: 50))
                            .foregroundColor(.gray.opacity(0.5))
                        
                        Text("Your voice will be transcribed here")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    .frame(maxHeight: 200)
                }
                
                Spacer()
                
                // Recording controls
                VStack(spacing: 20) {
                    // Main record button
                    Button(action: {
                        if isListening {
                            stopRecording()
                        } else {
                            startRecording()
                        }
                    }) {
                        ZStack {
                            Circle()
                                .fill(isListening ? .red : .blue)
                                .frame(width: 100, height: 100)
                                .shadow(radius: 6)
                                .scaleEffect(isListening ? 1.1 : 1.0)
                            
                            VStack(spacing: 4) {
                                Image(systemName: isListening ? "stop.fill" : "mic.fill")
                                    .font(.system(size: 32, weight: .medium))
                                    .foregroundColor(.white)
                                
                                Text(isListening ? "STOP" : "START")
                                    .font(.caption2)
                                    .fontWeight(.bold)
                                    .foregroundColor(.white)
                            }
                        }
                    }
                    .disabled(!speechRecognizer.hasPermission)
                    .animation(.easeInOut(duration: 0.2), value: isListening)
                    
                    // Send to keyboard button
                    if showSendButton && !recognizedText.isEmpty {
                        Button(action: {
                            sendToKeyboard()
                        }) {
                            HStack(spacing: 12) {
                                Image(systemName: "keyboard.badge.ellipsis")
                                    .font(.title2)
                                
                                Text("Send to Keyboard")
                                    .font(.headline)
                                    .fontWeight(.semibold)
                            }
                            .foregroundColor(.white)
                            .padding(.horizontal, 24)
                            .padding(.vertical, 16)
                            .background(
                                RoundedRectangle(cornerRadius: 12)
                                    .fill(Color.green)
                                    .shadow(radius: 4)
                            )
                        }
                        .transition(.scale.combined(with: .opacity))
                    }
                }
                
                Spacer()
                
                // Bottom controls
                HStack(spacing: 20) {
                    Button("Cancel") {
                        isPresented = false
                    }
                    .foregroundColor(.secondary)
                    
                    Spacer()
                    
                    if !speechRecognizer.hasPermission {
                        Button("Grant Permissions") {
                            speechRecognizer.requestPermission()
                        }
                        .buttonStyle(.borderedProminent)
                    }
                }
            }
            .padding()
            .animation(.easeInOut, value: showSendButton)
            .onAppear {
                setupForKeyboardRecording()
            }
            .onReceive(speechRecognizer.$recognizedText) { text in
                recognizedText = text
                if !text.isEmpty && !isListening {
                    showSendButton = true
                }
            }
            .onReceive(speechRecognizer.$hasPermission) { hasPermission in
                if hasPermission && !autoStarted {
                    // Auto-start recording when permissions are granted and coming from keyboard
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                        if !self.autoStarted {
                            self.startRecording()
                            self.autoStarted = true
                        }
                    }
                }
            }
        }
    }
    
    private var statusColor: Color {
        if !speechRecognizer.hasPermission {
            return .red
        } else if isListening {
            return .blue
        } else if !recognizedText.isEmpty {
            return .green
        } else {
            return .secondary
        }
    }
    
    private func setupForKeyboardRecording() {
        print("Setting up for keyboard recording")
        statusMessage = "Tap the microphone to start recording"
        
        // Start monitoring shared data
        sharedDataManager.startMonitoring()
        
        // Check permissions and auto-start if available
        if speechRecognizer.hasPermission && !autoStarted {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                if !self.autoStarted && !self.isListening {
                    self.startRecording()
                    self.autoStarted = true
                }
            }
        } else if !speechRecognizer.hasPermission {
            statusMessage = "Microphone permission required"
            speechRecognizer.requestPermission()
        }
    }
    
    private func startRecording() {
        guard speechRecognizer.hasPermission else {
            statusMessage = "Microphone permission required"
            return
        }
        
        isListening = true
        statusMessage = "Listening... Speak now"
        recognizedText = ""
        showSendButton = false
        speechRecognizer.startListening()
        
        // Haptic feedback
        let impactFeedback = UIImpactFeedbackGenerator(style: .medium)
        impactFeedback.impactOccurred()
    }
    
    private func stopRecording() {
        isListening = false
        statusMessage = "Processing..."
        speechRecognizer.stopListening()
        
        // Haptic feedback
        let impactFeedback = UIImpactFeedbackGenerator(style: .light)
        impactFeedback.impactOccurred()
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            if !self.recognizedText.isEmpty {
                self.statusMessage = "Tap 'Send to Keyboard' to transfer text"
                self.showSendButton = true
            } else {
                self.statusMessage = "No speech detected. Try again."
            }
        }
    }
    
    private func sendToKeyboard() {
        guard !recognizedText.isEmpty else { return }
        
        // Save transcription to shared data
        sharedDataManager.saveTranscription(recognizedText)
        statusMessage = "✓ Sent to keyboard! You can return to your app now."
        
        // Success haptic feedback
        let successFeedback = UINotificationFeedbackGenerator()
        successFeedback.notificationOccurred(.success)
        
        // Auto-close after a short delay
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
            self.isPresented = false
        }
    }
}
