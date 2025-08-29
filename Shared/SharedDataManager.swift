import Foundation

class SharedDataManager: ObservableObject {
    @Published var latestTranscription = ""
    @Published var errorMessage: String?
    
    private let appGroupIdentifier = "group.com.Aniket.kumar.VoiceKeyboard"
    private let transcriptionKey = "latest_transcription"
    private let timestampKey = "transcription_timestamp"
    
    private var timer: Timer?
    private var lastProcessedTimestamp: Date?
    private var sharedDefaults: UserDefaults?
    private var isMonitoring = false
    
    init() {
        setupSharedDefaults()
    }
    
    private func setupSharedDefaults() {
        print("Setting up shared defaults with app group: \(appGroupIdentifier)")
        sharedDefaults = UserDefaults(suiteName: appGroupIdentifier)
        
        if let sharedDefaults = sharedDefaults {
            print("Successfully created shared defaults")
            
            // Test app group access
            sharedDefaults.set("test_value", forKey: "test_key")
            if let testValue = sharedDefaults.string(forKey: "test_key") {
                print("App group test successful: wrote 'test_value', read '\(testValue)'")
            } else {
                print("App group test failed: could not read test value")
                errorMessage = "App group access failed"
            }
        } else {
            print("Failed to create shared defaults")
            errorMessage = "Failed to access app group preferences"
        }
    }
    
    func startMonitoring() {
        guard !isMonitoring else {
            print("Already monitoring, skipping")
            return
        }
        
        guard sharedDefaults != nil else {
            errorMessage = "Cannot start monitoring: app group not accessible"
            print("Cannot start monitoring: sharedDefaults is nil")
            return
        }
        
        print("Starting transcription monitoring")
        isMonitoring = true
        
        // Use a longer interval to reduce rate limiting
        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            self?.checkForNewTranscription()
        }
    }
    
    func stopMonitoring() {
        print("Stopping transcription monitoring")
        timer?.invalidate()
        timer = nil
        isMonitoring = false
    }
    
    private func checkForNewTranscription() {
        guard let sharedDefaults = sharedDefaults else { return }
        
        // Check for new transcription
        if let transcription = sharedDefaults.string(forKey: transcriptionKey),
           let timestampString = sharedDefaults.string(forKey: timestampKey),
           let timestamp = ISO8601DateFormatter().date(from: timestampString) {
            
            // Only process if this is a new transcription
            if lastProcessedTimestamp == nil || timestamp > lastProcessedTimestamp! {
                print("New transcription received: \(transcription)")
                DispatchQueue.main.async {
                    self.latestTranscription = transcription
                    self.lastProcessedTimestamp = timestamp
                }
            }
        }
    }
    
    func saveTranscription(_ transcription: String) {
        guard let sharedDefaults = sharedDefaults else {
            print("Cannot save transcription: sharedDefaults is nil")
            return
        }
        
        let timestamp = ISO8601DateFormatter().string(from: Date())
        sharedDefaults.set(transcription, forKey: transcriptionKey)
        sharedDefaults.set(timestamp, forKey: timestampKey)
        sharedDefaults.synchronize()
        
        print("Saved transcription: \(transcription)")
    }
    
    func clearTranscription() {
        guard let sharedDefaults = sharedDefaults else { return }
        
        sharedDefaults.removeObject(forKey: transcriptionKey)
        sharedDefaults.removeObject(forKey: timestampKey)
        sharedDefaults.synchronize()
        
        DispatchQueue.main.async {
            self.latestTranscription = ""
        }
        
        print("Cleared transcription")
    }
    
    deinit {
        stopMonitoring()
    }
}
