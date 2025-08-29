// MARK: - AudioRecorder.swift (Extension) - IMPROVED FOR KEYBOARD EXTENSIONS
import AVFoundation
import Foundation

class AudioRecorder: NSObject, ObservableObject {
    private var audioRecorder: AVAudioRecorder?
    private var audioSession = AVAudioSession.sharedInstance()
    private var recordingTimer: Timer?
    private var recordingStartTime: Date?
    private var currentRecordingURL: URL?
    
    @Published var hasPermission = false
    @Published var recordingDuration: TimeInterval = 0
    
    private let minimumRecordingDuration: TimeInterval = 0.5
    
    override init() {
        super.init()
        checkAndRequestPermission()
    }
    
    private func checkAndRequestPermission() {
        switch AVAudioSession.sharedInstance().recordPermission {
        case .granted:
            print("Microphone permission already granted")
            hasPermission = true
            setupAudioSession()
        case .denied:
            print("Microphone permission denied")
            hasPermission = false
        case .undetermined:
            print("Requesting microphone permission...")
            requestPermission()
        @unknown default:
            print("Unknown microphone permission state")
            hasPermission = false
        }
    }
    
    private func requestPermission() {
        AVAudioSession.sharedInstance().requestRecordPermission { [weak self] granted in
            DispatchQueue.main.async {
                print("Permission granted: \(granted)")
                self?.hasPermission = granted
                if granted {
                    self?.setupAudioSession()
                }
            }
        }
    }
    
    private func setupAudioSession() {
        do {
            // Special configuration for keyboard extensions
            try audioSession.setCategory(
                .playAndRecord,
                mode: .default,
                options: [
                    .allowBluetooth,
                    .allowBluetoothA2DP,
                    .allowAirPlay,
                    .defaultToSpeaker,
                    .mixWithOthers,
                    .duckOthers
                ]
            )
            print("✓ Audio session configured for keyboard extension")
        } catch {
            print("✗ Failed to setup audio session: \(error)")
            print("Error details: \(error.localizedDescription)")
        }
    }
    
    func startRecording() {
        print("=== AudioRecorder.startRecording() called ===")
        
        guard hasPermission else {
            print("✗ No microphone permission")
            return
        }
        
        // Stop any existing recording first
        if audioRecorder?.isRecording == true {
            print("Stopping existing recording...")
            _ = stopRecording()
        }
        
        // Activate audio session
        do {
            print("Activating audio session...")
            try audioSession.setActive(true, options: [])
            print("✓ Audio session activated")
        } catch {
            print("✗ Failed to activate audio session: \(error)")
            print("Error code: \((error as NSError).code)")
            print("Error domain: \((error as NSError).domain)")
            return
        }
        
        // Create recording file
        let tempDir = FileManager.default.temporaryDirectory
        let timestamp = Date().timeIntervalSince1970
        let filename = "voice_recording_\(Int(timestamp)).wav"
        currentRecordingURL = tempDir.appendingPathComponent(filename)
        
        guard let audioURL = currentRecordingURL else {
            print("✗ Failed to create recording URL")
            return
        }
        
        print("Recording to: \(audioURL.path)")
        
        // Configure recording settings optimized for speech
        let settings: [String: Any] = [
            AVFormatIDKey: Int(kAudioFormatLinearPCM),
            AVSampleRateKey: 16000.0,           // Optimal for speech recognition
            AVNumberOfChannelsKey: 1,            // Mono
            AVLinearPCMBitDepthKey: 16,         // 16-bit
            AVLinearPCMIsFloatKey: false,       // Integer samples
            AVLinearPCMIsBigEndianKey: false,   // Little endian
            AVEncoderAudioQualityKey: AVAudioQuality.medium.rawValue
        ]
        
        do {
            // Create and configure recorder
            audioRecorder = try AVAudioRecorder(url: audioURL, settings: settings)
            audioRecorder?.delegate = self
            audioRecorder?.isMeteringEnabled = true
            
            // Prepare for recording
            guard audioRecorder?.prepareToRecord() == true else {
                print("✗ Failed to prepare audio recorder")
                deactivateAudioSession()
                return
            }
            
            // Start recording
            guard audioRecorder?.record() == true else {
                print("✗ Failed to start recording")
                deactivateAudioSession()
                return
            }
            
            print("✓ Recording started successfully")
            recordingStartTime = Date()
            startRecordingTimer()
            
        } catch {
            print("✗ Failed to create audio recorder: \(error)")
            print("Error details: \(error.localizedDescription)")
            deactivateAudioSession()
        }
    }
    
    func stopRecording() -> (url: URL?, duration: TimeInterval) {
        print("=== AudioRecorder.stopRecording() called ===")
        
        // Stop timer
        recordingTimer?.invalidate()
        recordingTimer = nil
        
        let duration = recordingDuration
        recordingDuration = 0
        
        guard let recorder = audioRecorder, recorder.isRecording else {
            print("No active recording to stop")
            deactivateAudioSession()
            return (nil, 0)
        }
        
        let audioURL = currentRecordingURL
        recorder.stop()
        audioRecorder = nil
        currentRecordingURL = nil
        
        print("Recording stopped - Duration: \(String(format: "%.2f", duration))s")
        
        // Deactivate audio session
        deactivateAudioSession()
        
        // Validate recording
        guard let url = audioURL else {
            print("✗ No recording URL")
            return (nil, duration)
        }
        
        if duration < minimumRecordingDuration {
            print("✗ Recording too short: \(duration)s (minimum: \(minimumRecordingDuration)s)")
            cleanupFile(at: url)
            return (nil, duration)
        }
        
        // Validate file
        guard FileManager.default.fileExists(atPath: url.path) else {
            print("✗ Recording file does not exist")
            return (nil, duration)
        }
        
        do {
            let attributes = try FileManager.default.attributesOfItem(atPath: url.path)
            let fileSize = attributes[.size] as? Int64 ?? 0
            print("✓ Recording file validated - Size: \(fileSize) bytes")
            
            if fileSize < 1000 {
                print("✗ Recording file too small: \(fileSize) bytes")
                cleanupFile(at: url)
                return (nil, duration)
            }
            
            return (url, duration)
            
        } catch {
            print("✗ Failed to validate recording file: \(error)")
            cleanupFile(at: url)
            return (nil, duration)
        }
    }
    
    private func deactivateAudioSession() {
        do {
            try audioSession.setActive(false, options: [.notifyOthersOnDeactivation])
            print("✓ Audio session deactivated")
        } catch {
            print("✗ Failed to deactivate audio session: \(error)")
        }
    }
    
    private func startRecordingTimer() {
        recordingDuration = 0
        recordingTimer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            guard let self = self, let startTime = self.recordingStartTime else { return }
            
            self.recordingDuration = Date().timeIntervalSince(startTime)
            
            // Auto-stop after maximum duration
            if self.recordingDuration >= Constants.maxRecordingDuration {
                print("Maximum recording duration reached, auto-stopping")
                DispatchQueue.main.async {
                    _ = self.stopRecording()
                }
            }
        }
    }
    
    private func cleanupFile(at url: URL) {
        do {
            try FileManager.default.removeItem(at: url)
            print("✓ Cleaned up recording file")
        } catch {
            print("✗ Failed to cleanup recording file: \(error)")
        }
    }
    
    func getCurrentRecordingLevel() -> Float {
        guard let recorder = audioRecorder, recorder.isRecording else { return -80 }
        
        recorder.updateMeters()
        let level = recorder.averagePower(forChannel: 0)
        return level
    }
    
    var isRecording: Bool {
        return audioRecorder?.isRecording ?? false
    }
    
    // Force permission re-check (useful when returning from Settings)
    func recheckPermission() {
        checkAndRequestPermission()
    }
}

extension AudioRecorder: AVAudioRecorderDelegate {
    func audioRecorderDidFinishRecording(_ recorder: AVAudioRecorder, successfully flag: Bool) {
        print("Recording finished - Success: \(flag)")
        if !flag {
            print("Recording failed with delegate callback")
            if let url = currentRecordingURL {
                cleanupFile(at: url)
            }
        }
    }
    
    func audioRecorderEncodeErrorDidOccur(_ recorder: AVAudioRecorder, error: Error?) {
        print("Audio recorder encode error: \(error?.localizedDescription ?? "Unknown error")")
        if let error = error {
            print("Error domain: \((error as NSError).domain)")
            print("Error code: \((error as NSError).code)")
        }
    }
    
    func audioRecorderBeginInterruption(_ recorder: AVAudioRecorder) {
        print("Recording interrupted - stopping")
        DispatchQueue.main.async {
            _ = self.stopRecording()
        }
    }
}
