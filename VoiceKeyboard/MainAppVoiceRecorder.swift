import SwiftUI
import Speech
import AVFoundation

struct MainAppVoiceRecorderView: View {
    @StateObject private var speechRecognizer = SpeechRecognizer()
    @StateObject private var sharedDataManager = SharedDataManager()
    @State private var isListening = false
    @State private var recognizedText = ""
    @State private var statusMessage = "Tap to start recording"
    
    var body: some View {
        VStack(spacing: 20) {
            Text("Voice Keyboard Recorder")
                .font(.title2)
                .fontWeight(.bold)
            
            // Error messages
            if let errorMessage = speechRecognizer.errorMessage {
                Text(errorMessage)
                    .font(.caption)
                    .foregroundColor(.red)
                    .padding(.horizontal)
                    .multilineTextAlignment(.center)
            } else if let errorMessage = sharedDataManager.errorMessage {
                Text(errorMessage)
                    .font(.caption)
                    .foregroundColor(.orange)
                    .padding(.horizontal)
                    .multilineTextAlignment(.center)
            } else {
                Text(statusMessage)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            // Display recognized text
            if !recognizedText.isEmpty {
                ScrollView {
                    Text(recognizedText)
                        .padding()
                        .background(Color(.systemGray6))
                        .cornerRadius(12)
                }
                .frame(maxHeight: 200)
            }
            
            // Record button
            Button(action: {
                if isListening {
                    stopRecording()
                } else {
                    startRecording()
                }
            }) {
                Circle()
                    .fill(isListening ? .red : .blue)
                    .frame(width: 80, height: 80)
                    .overlay(
                        Image(systemName: isListening ? "stop.fill" : "mic.fill")
                            .font(.system(size: 30))
                            .foregroundColor(.white)
                    )
            }
            .disabled(speechRecognizer.errorMessage != nil)
            
            if !recognizedText.isEmpty {
                Button("Send to Keyboard") {
                    sendToKeyboard()
                }
                .buttonStyle(.borderedProminent)
                .disabled(sharedDataManager.errorMessage != nil)
            }
            
            // Permission status
            if !speechRecognizer.hasPermission {
                VStack(spacing: 8) {
                    Text("Permissions Required")
                        .font(.headline)
                        .foregroundColor(.orange)
                    
                    Text("This app needs microphone and speech recognition permissions to work.")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                    
                    Button("Grant Permissions") {
                        speechRecognizer.requestPermission()
                    }
                    .buttonStyle(.bordered)
                }
                .padding()
                .background(Color(.systemGray6))
                .cornerRadius(12)
            }
            
            Spacer()
        }
        .padding()
        .onAppear {
            if speechRecognizer.hasPermission {
                sharedDataManager.startMonitoring()
            } else {
                speechRecognizer.requestPermission()
            }
        }
        .onReceive(speechRecognizer.$hasPermission) { hasPermission in
            if hasPermission {
                sharedDataManager.startMonitoring()
            }
        }
        .onReceive(speechRecognizer.$recognizedText) { text in
            recognizedText = text
        }
    }
    
    private func startRecording() {
        guard speechRecognizer.hasPermission else {
            statusMessage = "Microphone permission required"
            return
        }
        
        isListening = true
        statusMessage = "Listening..."
        recognizedText = ""
        speechRecognizer.startListening()
    }
    
    private func stopRecording() {
        isListening = false
        statusMessage = "Processing..."
        speechRecognizer.stopListening()
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            self.statusMessage = "Tap to record again"
        }
    }
    
    private func sendToKeyboard() {
        sharedDataManager.saveTranscription(recognizedText)
        statusMessage = "✓ Sent to keyboard!"
        
        // Auto-dismiss after short delay
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            // You can add logic to return to the previous app here
            self.statusMessage = "Ready to record"
            self.recognizedText = ""
        }
    }
}
