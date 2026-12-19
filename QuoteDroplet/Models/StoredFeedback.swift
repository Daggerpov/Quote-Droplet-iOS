//
//  StoredFeedback.swift
//  Quote Droplet
//
//  Created by Daniel Agapov on 2026-12-19.
//

import Foundation

/// What POST /feedback returns; `token` is the only handle the app gets on its own submission.
struct FeedbackSubmitResponse: Decodable {
    let success: Bool?
    let id: Int?
    let token: String?
}

/// One entry of POST /feedback/mine (the backend sends snake_case keys; the API decoder converts them).
struct RemoteFeedbackItem: Decodable, Equatable {
    let id: Int
    let type: String?
    let content: String?
    let status: String
    let resolutionNote: String?
    let createdAt: String?
    let resolvedAt: String?
}

/// A feedback submission this device sent, kept locally together with the last status the server reported.
struct StoredFeedback: Codable, Identifiable, Equatable {
    var token: String
    /// The backend's id for the submission; /feedback/mine answers by id, not by token.
    var serverId: Int?
    var type: String
    var text: String
    var createdAt: Date
    /// "open" or "resolved", as last reported by the server (a new submission starts as "open").
    var status: String = "open"
    var resolutionNote: String?
    var resolvedAt: Date?

    var id: String { token }
    var isResolved: Bool { status == "resolved" }

    /// Server notes are already sanitized; this keeps links out even if one slips through.
    static func sanitizedNote(_ note: String?) -> String? {
        guard var text = note else { return nil }
        text = text.replacingOccurrences(of: "\\s*\\(https?://[^)]*\\)", with: "", options: .regularExpression)
        text = text.replacingOccurrences(of: "https?://\\S+", with: "", options: .regularExpression)
        text = text.replacingOccurrences(of: "\\(\\s*\\)", with: "", options: .regularExpression)
        text = text.split(whereSeparator: { $0.isWhitespace }).joined(separator: " ")
        while let last = text.last, " :;,-–—(".contains(last) {
            text.removeLast()
        }
        return text.isEmpty ? nil : text
    }
}
