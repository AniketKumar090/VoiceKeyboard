import SwiftUI
import Speech
import AVFoundation

struct ContentView: View {
    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                Text("Voice Keyboard")
                    .font(.largeTitle)
                    .fontWeight(.bold)
                
                Text("Voice-to-Text Keyboard Extension")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                
                NavigationLink(destination: MainAppVoiceRecorderView()) {
                    HStack {
                        Image(systemName: "mic.fill")
                            .font(.title2)
                        Text("Open Voice Recorder")
                            .font(.headline)
                    }
                    .padding()
                    .frame(maxWidth: .infinity)
                    .background(Color.blue)
                    .foregroundColor(.white)
                    .cornerRadius(12)
                }
                
                NavigationLink(destination: DebugView()) {
                    HStack {
                        Image(systemName: "info.circle.fill")
                            .font(.title2)
                        Text("Debug Information")
                            .font(.headline)
                    }
                    .padding()
                    .frame(maxWidth: .infinity)
                    .background(Color.orange)
                    .foregroundColor(.white)
                    .cornerRadius(12)
                }
                
                Spacer()
                
                VStack(spacing: 8) {
                    Text("Instructions:")
                        .font(.headline)
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text("1. Tap 'Open Voice Recorder' to start recording")
                        Text("2. Speak your text clearly")
                        Text("3. Tap 'Send to Keyboard' to transfer text")
                        Text("4. Switch to any app and use the Voice Keyboard")
                    }
                    .font(.caption)
                    .foregroundColor(.secondary)
                }
                .padding()
                .background(Color(.systemGray6))
                .cornerRadius(12)
            }
            .padding()
        }
    }
}

struct DebugView: View {
    @StateObject private var speechRecognizer = SpeechRecognizer()
    @StateObject private var sharedDataManager = SharedDataManager()
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Debug Information")
                    .font(.title)
                    .fontWeight(.bold)
                
                Group {
                    DebugSection(title: "Permissions") {
                        VStack(alignment: .leading, spacing: 8) {
                            DebugRow(title: "Microphone", value: "\(AVAudioApplication.shared.recordPermission.rawValue)")
                            DebugRow(title: "Speech Recognition", value: "\(SFSpeechRecognizer.authorizationStatus().rawValue)")
                            DebugRow(title: "Has Permission", value: "\(speechRecognizer.hasPermission)")
                        }
                    }
                    
                    DebugSection(title: "App Group") {
                        VStack(alignment: .leading, spacing: 8) {
                            DebugRow(title: "App Group ID", value: "group.com.Aniket.kumar.VoiceKeyboard")
                            DebugRow(title: "Shared Defaults", value: sharedDataManager.errorMessage ?? "Working")
                            DebugRow(title: "Latest Transcription", value: sharedDataManager.latestTranscription.isEmpty ? "None" : sharedDataManager.latestTranscription)
                        }
                    }
                    
                    DebugSection(title: "Speech Recognizer") {
                        VStack(alignment: .leading, spacing: 8) {
                            DebugRow(title: "Is Processing", value: "\(speechRecognizer.isProcessing)")
                            DebugRow(title: "Error Message", value: speechRecognizer.errorMessage ?? "None")
                            DebugRow(title: "Recognized Text", value: speechRecognizer.recognizedText.isEmpty ? "None" : speechRecognizer.recognizedText)
                        }
                    }
                }
                
                Button("Refresh") {
                    speechRecognizer.requestPermission()
                }
                .buttonStyle(.borderedProminent)
                .frame(maxWidth: .infinity)
            }
            .padding()
        }
    }
}

struct DebugSection<Content: View>: View {
    let title: String
    let content: Content
    
    init(title: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.headline)
                .foregroundColor(.primary)
            
            content
                .padding()
                .background(Color(.systemGray6))
                .cornerRadius(8)
        }
    }
}

struct DebugRow: View {
    let title: String
    let value: String
    
    var body: some View {
        HStack {
            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
            Spacer()
            Text(value)
                .font(.caption)
                .fontWeight(.medium)
        }
    }
}

#Preview {
    ContentView()
}
