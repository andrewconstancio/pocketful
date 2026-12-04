import AVFoundation
import Speech

enum TranscriptionError: Error {
    /// On-device speech-to-text isn't supported on this device or in the user's language.
    case unavailable

    /// The recording had no words the transcriber could pick out.
    case emptyTranscript
}

protocol TranscriptionServicing {
    func transcribe(fileURL: URL) async throws -> String
}

/// Turns a voice recording into text with Apple's on-device speech model, so the audio never leaves the phone to be transcribed.
final class TranscriptionService: TranscriptionServicing {

    func transcribe(fileURL: URL) async throws -> String {
        guard SpeechTranscriber.isAvailable,
              let locale = await SpeechTranscriber.supportedLocale(equivalentTo: .current) else {
            throw TranscriptionError.unavailable
        }
        let transcriber = SpeechTranscriber(locale: locale, preset: .transcription)

        // The speech model for a language is downloaded by the system the first time it's needed.
        if let installRequest = try await AssetInventory.assetInstallationRequest(supporting: [transcriber]) {
            try await installRequest.downloadAndInstall()
        }

        // Starts collecting results before the analyzer starts, so no words are missed.
        async let transcript = transcriber.results.reduce(into: "") { text, result in
            text += String(result.text.characters)
        }
        let audioFile = try AVAudioFile(forReading: fileURL)
        let analyzer = try await SpeechAnalyzer(inputAudioFile: audioFile, modules: [transcriber], finishAfterFile: true)

        let text = try await transcript.trimmingCharacters(in: .whitespacesAndNewlines)
        // Keeps the analyzer alive until every result is in.
        withExtendedLifetime(analyzer) {}
        guard !text.isEmpty else { throw TranscriptionError.emptyTranscript }
        return text
    }
}

#if DEBUG
final class PreviewTranscriptionService: TranscriptionServicing {
    func transcribe(fileURL: URL) async throws -> String {
        throw TranscriptionError.unavailable
    }
}
#endif
