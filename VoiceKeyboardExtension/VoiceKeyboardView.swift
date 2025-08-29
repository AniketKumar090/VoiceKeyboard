import SwiftUI
import Foundation

struct VoiceKeyboardView: View {
    let textDocumentProxy: UITextDocumentProxy
    let extensionContext: NSExtensionContext?
    @StateObject private var sharedDataManager = SharedDataManager()
    @State private var isWaitingForTranscription = false
    @State private var statusMessage = "Ready for voice input"
    @State private var showInstructions = false
    @State private var lastTranscriptionTime: Date?
    
    var body: some View {
        VStack(spacing: 12) {
            // Status bar with better feedback
            HStack {
                Circle()
                    .fill(statusColor)
                    .frame(width: 8, height: 8)
                
                Text(statusMessage)
                    .font(.caption)
                    .foregroundColor(.primary)
                    .lineLimit(2)
                
                Spacer()
                
                Button(action: {
                    showInstructions.toggle()
                }) {
                    Image(systemName: showInstructions ? "xmark.circle.fill" : "questionmark.circle")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            .padding(.horizontal)
            
            // Instructions overlay
            if showInstructions {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Voice Keyboard Instructions:")
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundColor(.primary)
                    
                    VStack(alignment: .leading, spacing: 3) {
                        instructionStep("1", "Tap the voice button below")
                        instructionStep("2", "Switch to VoiceKeyboard app")
                        instructionStep("3", "Speak your message (auto-starts)")
                        instructionStep("4", "Tap 'Send to Keyboard' in the app")
                        instructionStep("5", "Return here - text appears automatically")
                    }
                    
                    if sharedDataManager.errorMessage != nil {
                        Text("⚠️ Setup issue detected. Try restarting the app.")
                            .font(.caption2)
                            .foregroundColor(.orange)
                            .padding(.top, 4)
                    }
                }
                .font(.caption2)
                .padding(12)
                .background(Color(.systemGray6))
                .cornerRadius(8)
                .padding(.horizontal)
                .transition(.opacity.combined(with: .scale(scale: 0.95)))
            }
            
            Spacer()
            
            // Main content area
            VStack(spacing: 20) {
                if isWaitingForTranscription {
                    // Waiting state with better UX
                    VStack(spacing: 16) {
                        // Pulsing animation
                        ZStack {
                            Circle()
                                .stroke(Color.orange.opacity(0.3), lineWidth: 3)
                                .frame(width: 60, height: 60)
                            
                            Circle()
                                .fill(Color.orange)
                                .frame(width: 50, height: 50)
                                .overlay(
                                    Image(systemName: "waveform")
                                        .font(.title2)
                                        .foregroundColor(.white)
                                )
                        }
                        .scaleEffect(isWaitingForTranscription ? 1.1 : 1.0)
                        .animation(.easeInOut(duration: 1.0).repeatForever(autoreverses: true), value: isWaitingForTranscription)
                        
                        VStack(spacing: 8) {
                            Text("Waiting for voice recording...")
                                .font(.subheadline)
                                .fontWeight(.medium)
                                .foregroundColor(.orange)
                            
                            Text("Recording will start automatically in the VoiceKeyboard app")
                                .font(.caption)
                                .foregroundColor(.secondary)
                                .multilineTextAlignment(.center)
                        }
                        
                        HStack(spacing: 16) {
                            Button("Open App Again") {
                                attemptToOpenMainApp()
                            }
                            .font(.caption)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(Color.blue.opacity(0.1))
                            .foregroundColor(.blue)
                            .cornerRadius(6)
                            
                            Button("Cancel") {
                                cancelWaiting()
                            }
                            .font(.caption)
                            .foregroundColor(.red)
                        }
                    }
                } else {
                    // Voice button with better design
                    VStack(spacing: 16) {
                        Button(action: {
                            startVoiceWorkflow()
                        }) {
                            ZStack {
                                // Outer glow effect
                                Circle()
                                    .fill(Color.blue.opacity(0.2))
                                    .frame(width: 90, height: 90)
                                
                                // Main button
                                Circle()
                                    .fill(Color.blue)
                                    .frame(width: 80, height: 80)
                                    .shadow(color: .blue.opacity(0.3), radius: 8, x: 0, y: 4)
                                
                                // Icon and text
                                VStack(spacing: 3) {
                                    Image(systemName: "mic.fill")
                                        .font(.system(size: 26, weight: .medium))
                                        .foregroundColor(.white)
                                    
                                    Text("VOICE")
                                        .font(.system(size: 9, weight: .bold))
                                        .foregroundColor(.white)
                                }
                            }
                        }
                        .scaleEffect(1.0)
                        .animation(.easeInOut(duration: 0.15), value: isWaitingForTranscription)
                        
                        Text("Tap to start voice input")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
            }
            
            Spacer()
            
            // Bottom status/tips
            VStack(spacing: 4) {
                if !isWaitingForTranscription {
                    Text("Switch to VoiceKeyboard app after tapping")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                } else {
                    HStack(spacing: 4) {
                        Image(systemName: "clock")
                            .font(.caption2)
                        Text("Started \(timeAgoString()) ago")
                            .font(.caption2)
                    }
                    .foregroundColor(.secondary)
                }
            }
            .padding(.horizontal)
        }
        .padding(.vertical, 8)
        .background(Color(.systemBackground))
        .animation(.easeInOut(duration: 0.3), value: isWaitingForTranscription)
        .animation(.easeInOut(duration: 0.2), value: showInstructions)
        .onAppear {
            startMonitoringForTranscription()
        }
        .onReceive(sharedDataManager.$latestTranscription) { transcription in
            if !transcription.isEmpty && isWaitingForTranscription {
                handleTranscription(transcription)
            }
        }
    }
    
    private func instructionStep(_ number: String, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 6) {
            Text(number)
                .font(.caption2)
                .fontWeight(.bold)
                .foregroundColor(.blue)
                .frame(width: 12)
            
            Text(text)
                .font(.caption2)
                .foregroundColor(.secondary)
        }
    }
    
    private var statusColor: Color {
        if isWaitingForTranscription {
            return .orange
        } else if sharedDataManager.errorMessage != nil {
            return .red
        } else if let lastTime = lastTranscriptionTime,
                  Date().timeIntervalSince(lastTime) < 5 {
            return .green
        } else {
            return .blue
        }
    }
    
    private func timeAgoString() -> String {
        guard isWaitingForTranscription,
              let startTime = lastTranscriptionTime else { return "0s" }
        
        let elapsed = Date().timeIntervalSince(startTime)
        if elapsed < 60 {
            return "\(Int(elapsed))s"
        } else {
            return "\(Int(elapsed / 60))m"
        }
    }
    
    private func startVoiceWorkflow() {
        print("Starting voice workflow from keyboard")
        isWaitingForTranscription = true
        lastTranscriptionTime = Date()
        statusMessage = "Opening VoiceKeyboard app..."
        
        // Clear any existing transcription
        sharedDataManager.clearTranscription()
        
        // Provide haptic feedback
        let impactFeedback = UIImpactFeedbackGenerator(style: .medium)
        impactFeedback.impactOccurred()
        
        // Try to open the app
        attemptToOpenMainApp()
        
        // Auto-cancel after 90 seconds
        DispatchQueue.main.asyncAfter(deadline: .now() + 90) {
            if self.isWaitingForTranscription {
                self.cancelWaiting()
            }
        }
        
        // Update status after attempting to open
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
            if self.isWaitingForTranscription {
                self.statusMessage = "Switch to VoiceKeyboard app to record"
            }
        }
    }
    
    private func attemptToOpenMainApp() {
        guard let context = extensionContext,
              let url = URL(string: "voicekeyboard://record") else {
            print("Cannot create URL or get extension context")
            statusMessage = "Manually switch to VoiceKeyboard app"
            return
        }
        
        print("Attempting to open main app...")
        context.open(url) { success in
            DispatchQueue.main.async {
                if success {
                    print("Successfully opened main app")
                    self.statusMessage = "Recording should start automatically"
                } else {
                    print("Failed to open main app automatically")
                    self.statusMessage = "Manually switch to VoiceKeyboard app"
                }
            }
        }
    }
    
    private func cancelWaiting() {
        isWaitingForTranscription = false
        statusMessage = "Ready for voice input"
        lastTranscriptionTime = nil
        sharedDataManager.clearTranscription()
        
        let cancelFeedback = UINotificationFeedbackGenerator()
        cancelFeedback.notificationOccurred(.warning)
    }
    
    private func startMonitoringForTranscription() {
        sharedDataManager.startMonitoring()
        
        if let errorMessage = sharedDataManager.errorMessage {
            statusMessage = "Setup error - check permissions"
            print("SharedDataManager error: \(errorMessage)")
        } else {
            statusMessage = "Ready for voice input"
        }
    }
    
    private func handleTranscription(_ transcription: String) {
        let cleanText = transcription.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanText.isEmpty else { return }
        
        print("Received transcription: \(cleanText)")
        
        // Insert the text
        insertText(cleanText)
        
        // Update status with success
        statusMessage = "✓ Voice text inserted successfully"
        isWaitingForTranscription = false
        lastTranscriptionTime = Date()
        
        // Success haptic feedback
        let successFeedback = UINotificationFeedbackGenerator()
        successFeedback.notificationOccurred(.success)
        
        // Clear the transcription from shared storage
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            self.sharedDataManager.clearTranscription()
        }
        
        // Reset status after showing success
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) {
            if !self.isWaitingForTranscription {
                self.statusMessage = "Ready for voice input"
            }
        }
    }
    
    private func insertText(_ text: String) {
        textDocumentProxy.insertText(text)
        
        // Add appropriate spacing
        if !text.isEmpty && ![".", "!", "?", ",", ";", ":", ")", "]", "}", "'", "\""].contains(String(text.last!)) {
            textDocumentProxy.insertText(" ")
        }
    }
}
