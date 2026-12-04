import SwiftUI

/// The view model for the add reflection screen: saves a finished recording or typed reflection to Firebase.
@Observable
final class AddReflectionViewModel {

    /// The insight being reflected on.
    let savedInsight: SavedInsight

    /// True while the upload is in flight.
    private(set) var isSaving = false

    /// Whether the user is recording or typing their reflection.
    var mode: ReflectionMode = .voice

    /// What the user has typed so far in write mode.
    var reflectionText = ""

    /// True once there's something worth saving in write mode.
    var canSaveText: Bool {
        !reflectionText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    /// A recording whose save failed, kept so the user can try again.
    private(set) var unsavedRecording: VoiceRecording?

    /// An alert to present to the user.
    var activeAlert: AppAlert?

    /// The question shown under the title; starts as the insight's own and changes when the user asks the model for another.
    private(set) var reflectionPrompt: String

    /// True while the model is writing a new prompt.
    private(set) var isGeneratingPrompt = false

    /// True once the model has written at least one prompt on this screen.
    private(set) var hasGeneratedPrompt = false

    /// Shows the "Give me a prompt" button only when the model can run and is allowed to read this insight.
    var canGeneratePrompt: Bool {
        foundationModelService.isAvailable && (!savedInsight.isUserWritten || isPersonalizing)
    }

    /// Every prompt seen so far, so the model doesn't repeat one.
    private var shownPrompts: [String]

    /// Whether the user lets the model read what they wrote. On unless they turn it off in Profile.
    private var isPersonalizing: Bool {
        UserDefaults.standard.object(forKey: Constants.DefaultsKeys.personalizeWithReflections) as? Bool ?? true
    }

    private let authService: AuthServicing
    private let reflectionsService: ReflectionsServicing
    private let dailyThoughtService: DailyThoughtServicing
    private let foundationModelService: FoundationModelServicing
    private let toastCenter: ToastCenter

    init(
        savedInsight: SavedInsight,
        authService: AuthServicing,
        reflectionsService: ReflectionsServicing,
        dailyThoughtService: DailyThoughtServicing,
        foundationModelService: FoundationModelServicing,
        toastCenter: ToastCenter
    ) {
        self.savedInsight = savedInsight
        self.authService = authService
        self.reflectionsService = reflectionsService
        self.dailyThoughtService = dailyThoughtService
        self.foundationModelService = foundationModelService
        self.toastCenter = toastCenter
        let insightPrompt = savedInsight.insight.reflectionPrompt
        self.reflectionPrompt = insightPrompt
        self.shownPrompts = insightPrompt.isEmpty ? [] : [insightPrompt]
    }

    /// Asks the on-device model for a new question to help the user get started.
    func generateReflectionPrompt() async {
        guard !isGeneratingPrompt else { return }
        isGeneratingPrompt = true
        defer { isGeneratingPrompt = false }

        do {
            let prompt = try await foundationModelService.generateReflectionPrompt(for: savedInsight.insight, avoiding: shownPrompts)
            shownPrompts.append(prompt)
            reflectionPrompt = prompt
            hasGeneratedPrompt = true
            HapticManager.shared.triggerImpact(style: .light)
        } catch FoundationModelError.modelUnavailable {
            activeAlert = AlertContext.customError("Turn on Apple Intelligence in Settings to get a prompt.")
        } catch {
            activeAlert = AlertContext.customError("We couldn't come up with a prompt right now. Please try again.")
        }
    }

    /// Uploads the recording; returns true if it worked, so the screen knows to close.
    func saveVoiceReflection(_ recording: VoiceRecording) async -> Bool {
        guard !isSaving else { return false }
        guard let uid = authService.currentUserId else {
            unsavedRecording = recording
            activeAlert = AlertContext.unknownError
            return false
        }
        isSaving = true
        defer { isSaving = false }

        do {
            try await reflectionsService.saveVoiceReflection(recording, insightID: savedInsight.id, uid: uid)
            unsavedRecording = nil
            noteReflection(.recording(recording.fileURL), uid: uid)
            HapticManager.shared.triggerNotification(type: .success)
            showPointsEarnedToast()
            return true
        } catch {
            unsavedRecording = recording
            activeAlert = AlertContext.customError("We couldn't save your reflection. Check your connection and try again.")
            return false
        }
    }

    /// Saves the typed reflection; returns true if it worked. On failure the text stays in the box so nothing is lost.
    func saveTextReflection() async -> Bool {
        let text = reflectionText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !isSaving, !text.isEmpty else { return false }
        guard let uid = authService.currentUserId else {
            activeAlert = AlertContext.unknownError
            return false
        }
        isSaving = true
        defer { isSaving = false }

        do {
            try await reflectionsService.saveTextReflection(text, insightID: savedInsight.id, uid: uid)
            noteReflection(.text(text), uid: uid)
            HapticManager.shared.triggerNotification(type: .success)
            showPointsEarnedToast()
            return true
        } catch {
            activeAlert = AlertContext.customError("We couldn't save your reflection. Check your connection and try again.")
            return false
        }
    }

    /// Deletes a recording that was never saved, when the screen closes.
    func discardUnsavedRecording() {
        guard !isSaving, let unsavedRecording else { return }
        deleteLocalFile(of: unsavedRecording)
        self.unsavedRecording = nil
    }

    /// Runs in its own task so the screen can close while the model transcribes and summarizes. A recording's file is deleted once it's been read.
    private func noteReflection(_ input: ReflectionInput, uid: String) {
        let dailyThoughtService = dailyThoughtService
        let savedInsight = savedInsight
        Task {
            await dailyThoughtService.recordReflection(on: savedInsight, input: input, uid: uid)
            if case .recording(let fileURL) = input {
                try? FileManager.default.removeItem(at: fileURL)
            }
        }
    }

    private func showPointsEarnedToast() {
        toastCenter.show(Toast(message: "Your tree got some water!", points: ReflectionsService.waterPointsPerReflection))
    }

    private func deleteLocalFile(of recording: VoiceRecording) {
        try? FileManager.default.removeItem(at: recording.fileURL)
    }
}

/// The two ways to leave a reflection.
enum ReflectionMode: String, CaseIterable, Identifiable {
    case voice = "Voice"
    case write = "Write"

    var id: Self { self }
}
