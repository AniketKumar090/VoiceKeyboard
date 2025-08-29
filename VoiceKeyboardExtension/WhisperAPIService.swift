import Foundation

class WhisperAPIService: ObservableObject {
    
    func transcribe(audioURL: URL?) async throws -> String {
        guard let audioURL = audioURL else {
            throw APIError.invalidURL
        }
        
        // Verify file exists and has content
        guard FileManager.default.fileExists(atPath: audioURL.path) else {
            print("Audio file doesn't exist at: \(audioURL.path)")
            throw APIError.fileNotFound
        }
        
        do {
            let fileSize = try FileManager.default.attributesOfItem(atPath: audioURL.path)[.size] as? Int ?? 0
            print("Audio file size: \(fileSize) bytes")
            if fileSize == 0 {
                throw APIError.emptyFile
            }
        } catch {
            print("Error getting file attributes: \(error)")
        }
        
        guard let url = URL(string: Constants.whisperAPIURL) else {
            throw APIError.invalidURL
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(Constants.groqAPIKey)", forHTTPHeaderField: "Authorization")
        request.timeoutInterval = 30.0 // Set timeout
        
        // Create multipart form data
        let boundary = UUID().uuidString
        request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")
        
        let httpBody = try createMultipartBody(boundary: boundary, audioURL: audioURL)
        request.httpBody = httpBody
        
        print("Sending request to Groq API...")
        print("Request headers: \(request.allHTTPHeaderFields ?? [:])")
        print("Body size: \(httpBody.count) bytes")
        
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            
            if let httpResponse = response as? HTTPURLResponse {
                print("HTTP Status Code: \(httpResponse.statusCode)")
                print("Response headers: \(httpResponse.allHeaderFields)")
                
                if httpResponse.statusCode != 200 {
                    if let errorString = String(data: data, encoding: .utf8) {
                        print("Server error response: \(errorString)")
                    }
                    throw APIError.serverError(httpResponse.statusCode)
                }
            }
            
            do {
                let transcriptionResponse = try JSONDecoder().decode(TranscriptionResponse.self, from: data)
                print("Transcription successful: \(transcriptionResponse.text)")
                
                // Clean up the temporary file
                try? FileManager.default.removeItem(at: audioURL)
                
                return transcriptionResponse.text.trimmingCharacters(in: .whitespacesAndNewlines)
                
            } catch let decodingError {
                print("Decoding error: \(decodingError)")
                if let responseString = String(data: data, encoding: .utf8) {
                    print("Raw response: \(responseString)")
                }
                throw APIError.decodingError
            }
            
        } catch {
            print("Network error: \(error)")
            throw APIError.networkError
        }
    }
    
    private func createMultipartBody(boundary: String, audioURL: URL) throws -> Data {
        var body = Data()
        
        // Add audio file
        let audioData = try Data(contentsOf: audioURL)
        print("Audio data size: \(audioData.count) bytes")
        
        body.append("--\(boundary)\r\n".data(using: .utf8)!)
        body.append("Content-Disposition: form-data; name=\"file\"; filename=\"audio.wav\"\r\n".data(using: .utf8)!)
        body.append("Content-Type: audio/wav\r\n\r\n".data(using: .utf8)!)
        body.append(audioData)
        body.append("\r\n".data(using: .utf8)!)
        
        // Add model parameter
        body.append("--\(boundary)\r\n".data(using: .utf8)!)
        body.append("Content-Disposition: form-data; name=\"model\"\r\n\r\n".data(using: .utf8)!)
        body.append("whisper-large-v3".data(using: .utf8)!)
        body.append("\r\n".data(using: .utf8)!)
        
        // Add language parameter (optional)
        body.append("--\(boundary)\r\n".data(using: .utf8)!)
        body.append("Content-Disposition: form-data; name=\"language\"\r\n\r\n".data(using: .utf8)!)
        body.append("en".data(using: .utf8)!)
        body.append("\r\n".data(using: .utf8)!)
        
        body.append("--\(boundary)--\r\n".data(using: .utf8)!)
        
        return body
    }
}

struct TranscriptionResponse: Codable {
    let text: String
}

enum APIError: Error, LocalizedError {
    case invalidURL
    case serverError(Int)
    case decodingError
    case networkError
    case fileNotFound
    case emptyFile
    
    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Invalid API URL"
        case .serverError(let code):
            return "Server error with code: \(code)"
        case .decodingError:
            return "Failed to decode response"
        case .networkError:
            return "Network request failed"
        case .fileNotFound:
            return "Audio file not found"
        case .emptyFile:
            return "Audio file is empty"
        }
    }
}
