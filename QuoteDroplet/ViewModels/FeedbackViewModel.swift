//
//  FeedbackViewModel.swift
//  Quote Droplet
//
//  Created by Daniel Agapov on 4/25/25.
//

import Foundation

class FeedbackViewModel: ObservableObject {
    @Published var isSubmittingFeedback: Bool = false
    @Published var feedbackType: String = "General"
    @Published var submissionMessage: String = ""
    @Published var showSubmissionReceivedAlert: Bool = false
    @Published var showSubmissionInfoAlert: Bool = false
    @Published var feedbackText: String = ""
    @Published var contactEmail: String = ""
    /// True after a successful send, so the confirmation can offer to open "Your feedback".
    @Published var lastSubmissionSucceeded: Bool = false
    
    let apiService: IAPIService
    let store: FeedbackStore
    
    init(apiService: IAPIService, store: FeedbackStore = .shared) {
        self.apiService = apiService
        self.store = store
    }
    
    func submitFeedback() -> Void {
        self.isSubmittingFeedback = true
        let submittedText = feedbackText.trimmingCharacters(in: .whitespacesAndNewlines)
        let submittedType = feedbackType
        apiService.sendFeedback(text: feedbackText, type: feedbackType, email: contactEmail) { [weak self] response, error in
            guard let self = self else { return }
            let success = error == nil
            self.lastSubmissionSucceeded = success
            if success {
                // Keep the token so the submission's status can be looked up later
                if let token = response?.token, !token.isEmpty {
                    self.store.add(token: token, serverId: response?.id, type: submittedType, text: submittedText)
                }
                self.submissionMessage = "Thanks for your feedback! I appreciate you taking the time to help improve Quote Droplet."
                self.feedbackText = ""
                self.contactEmail = ""
                self.feedbackType = "General"
            } else if let error = error {
                self.submissionMessage = error.localizedDescription
            } else {
                self.submissionMessage = "An unknown error occurred."
            }
            self.isSubmittingFeedback = false
            self.showSubmissionReceivedAlert = true
        }
    }
} 
