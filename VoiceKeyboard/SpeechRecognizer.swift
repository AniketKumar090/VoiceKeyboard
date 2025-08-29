import SwiftUI
import Foundation
import Speech
import AVFoundation

class SpeechRecognizer: ObservableObject {
    @Published var recognizedText = ""
    @Published var isProcessing = false
    @Published var hasPermission = false
    @Published var errorMessage: String?
    
    private var speechRecognizer: SFSpeechRecognizer?
    private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTask: SFSpeechRecognitionTask?
    private var audioEngine = AVAudioEngine()
    private var isAudioSessionConfigured = false
    
    init() {
        speechRecognizer = SFSpeechRecognizer(locale: Locale(identifier: "en-US"))
        checkPermissions()
    }
    
    func requestPermission() {
        // Request microphone permission first using new iOS 17+ API
        if #available(iOS 17.0, *) {
            AVAudioApplication.requestRecordPermission { [weak self] granted in
                DispatchQueue.main.async {
                    if granted {
                        // Then request speech recognition permission
                        SFSpeechRecognizer.requestAuthorization { authStatus in
                            DispatchQueue.main.async {
                                self?.hasPermission = authStatus == .authorized
                                if authStatus != .authorized {
                                    self?.errorMessage = "Speech recognition permission denied"
                                }
                            }
                        }
                    } else {
                        self?.errorMessage = "Microphone permission denied"
                    }
                }
            }
        } else {
            // Fallback for older iOS versions
            AVAudioSession.sharedInstance().requestRecordPermission { [weak self] granted in
                DispatchQueue.main.async {
                    if granted {
                        // Then request speech recognition permission
                        SFSpeechRecognizer.requestAuthorization { authStatus in
                            DispatchQueue.main.async {
                                self?.hasPermission = authStatus == .authorized
                                if authStatus != .authorized {
                                    self?.errorMessage = "Speech recognition permission denied"
                                }
                            }
                        }
                    } else {
                        self?.errorMessage = "Microphone permission denied"
                    }
                }
            }
        }
    }
    
    private func checkPermissions() {
        let speechAuthStatus = SFSpeechRecognizer.authorizationStatus()
        
        if #available(iOS 17.0, *) {
            let audioAuthStatus = AVAudioApplication.shared.recordPermission
            hasPermission = audioAuthStatus == .granted && speechAuthStatus == .authorized
        } else {
            // Fallback for older iOS versions
            let audioAuthStatus = AVAudioSession.sharedInstance().recordPermission
            hasPermission = audioAuthStatus == .granted && speechAuthStatus == .authorized
        }
    }
    
    private func configureAudioSession() throws {
        let audioSession = AVAudioSession.sharedInstance()
        
        // Deactivate first to avoid conflicts
        try audioSession.setActive(false, options: .notifyOthersOnDeactivation)
        
        // Configure for recording
        try audioSession.setCategory(.record, mode: .measurement, options: .duckOthers)
        try audioSession.setActive(true, options: .notifyOthersOnDeactivation)
        
        isAudioSessionConfigured = true
    }
    
    func startListening() {
        guard hasPermission else { 
            errorMessage = "Microphone or speech recognition permission required"
            return 
        }
        
        // Reset error state
        errorMessage = nil
        
        // Cancel any existing task
        stopListening()
        
        do {
            try configureAudioSession()
        } catch {
            errorMessage = "Failed to configure audio session: \(error.localizedDescription)"
            return
        }
        
        // Create recognition request
        recognitionRequest = SFSpeechAudioBufferRecognitionRequest()
        guard let recognitionRequest = recognitionRequest else { 
            errorMessage = "Failed to create recognition request"
            return 
        }
        
        recognitionRequest.shouldReportPartialResults = true
        
        // Create recognition task
        recognitionTask = speechRecognizer?.recognitionTask(with: recognitionRequest) { [weak self] result, error in
            DispatchQueue.main.async {
                if let result = result {
                    self?.recognizedText = result.bestTranscription.formattedString
                }
                
                if let error = error {
                    // Don't show error if it's just the task being cancelled
                    let nsError = error as NSError
                    if nsError.domain != "kAFAssistantErrorDomain" || nsError.code != 216 {
                        self?.errorMessage = "Recognition error: \(error.localizedDescription)"
                    }
                    self?.stopListening()
                }
            }
        }
        
        // Setup audio input
        let inputNode = audioEngine.inputNode
        let recordingFormat = inputNode.outputFormat(forBus: 0)
        
        inputNode.installTap(onBus: 0, bufferSize: 1024, format: recordingFormat) { buffer, _ in
            self.recognitionRequest?.append(buffer)
        }
        
        // Start audio engine
        audioEngine.prepare()
        do {
            try audioEngine.start()
            isProcessing = true
        } catch {
            errorMessage = "Audio engine failed to start: \(error.localizedDescription)"
            stopListening()
        }
    }
    
    func stopListening() {
        // Stop audio engine first
        if audioEngine.isRunning {
            audioEngine.stop()
            audioEngine.inputNode.removeTap(onBus: 0)
        }
        
        // End recognition request
        recognitionRequest?.endAudio()
        recognitionRequest = nil
        
        // Cancel recognition task
        recognitionTask?.cancel()
        recognitionTask = nil
        
        isProcessing = false
        
        // Deactivate audio session
        if isAudioSessionConfigured {
            do {
                try AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
                isAudioSessionConfigured = false
            } catch {
                print("Failed to deactivate audio session: \(error)")
            }
        }
    }
    
    deinit {
        stopListening()
    }
}
