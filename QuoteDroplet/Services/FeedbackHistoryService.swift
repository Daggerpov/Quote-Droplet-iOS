//
//  FeedbackHistoryService.swift
//  Quote Droplet
//
//  Created by Daniel Agapov on 2026-12-19.
//

import Foundation
import UserNotifications

/// Keeps the locally stored feedback in step with the backend (POST /feedback/mine) and posts a local notification
/// when a submission turns resolved. Quote Droplet has no accounts and no push, so this runs when the app opens or
/// comes to the foreground (the app has no background refresh).
final class FeedbackHistoryService {
    static let shared = FeedbackHistoryService()

    static let notificationType = "feedback_resolved"

    private let store: FeedbackStore
    private let apiService: IAPIService
    private var isRefreshing = false

    init(store: FeedbackStore = .shared, apiService: IAPIService = APIService()) {
        self.store = store
        self.apiService = apiService
    }

    /// Merges the server's view into the stored list (matching by server id). Returns the new list and the items
    /// that just became resolved: stored status was not "resolved" and the server says it is. Stored items the
    /// server didn't return are kept as they are.
    static func merge(stored: [StoredFeedback], remote: [RemoteFeedbackItem]) -> (items: [StoredFeedback], newlyResolved: [StoredFeedback]) {
        let remoteByID = Dictionary(remote.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        var newlyResolved: [StoredFeedback] = []
        let items = stored.map { item -> StoredFeedback in
            guard let id = item.serverId, let server = remoteByID[id] else { return item }
            var updated = item
            updated.status = server.status == "resolved" ? "resolved" : "open"
            updated.resolutionNote = updated.isResolved ? StoredFeedback.sanitizedNote(server.resolutionNote) : nil
            updated.resolvedAt = updated.isResolved ? APIDateParser.date(from: server.resolvedAt) : nil
            if updated.isResolved && !item.isResolved {
                newlyResolved.append(updated)
            }
            return updated
        }
        return (items, newlyResolved)
    }

    /// Notification wording for the items that just turned resolved. Items whose note starts with "test entry"
    /// never notify. Returns nil when nothing is left to announce.
    static func notificationContent(for resolved: [StoredFeedback]) -> (title: String, body: String, feedbackID: String)? {
        let visible = resolved.filter { !($0.resolutionNote ?? "").lowercased().hasPrefix("test entry") }
        guard let newest = visible.max(by: { ($0.resolvedAt ?? $0.createdAt) < ($1.resolvedAt ?? $1.createdAt) }) else { return nil }
        if visible.count > 1 {
            return ("\(visible.count) of your feedback reports were resolved", "Tap to see what changed.", newest.serverId.map(String.init) ?? newest.token)
        }
        var body = "Tap to see what changed."
        if let note = newest.resolutionNote, !note.isEmpty {
            body = note.count > 120 ? String(note.prefix(120)).trimmingCharacters(in: .whitespaces) + "…" : note
        }
        return ("Your feedback was resolved", body, newest.serverId.map(String.init) ?? newest.token)
    }

    /// Asks the backend for the status of every stored submission and saves the result. With `notify`, posts a
    /// local notification for the submissions that turned resolved since the last check (pass false from the
    /// "Your feedback" screen itself, where the person is already looking at the change). `completion` runs on the
    /// main thread with whether the server was reached.
    func refresh(notify: Bool, completion: ((Bool) -> Void)? = nil) {
        let tokens = Array(store.all().map(\.token).prefix(50))
        guard !tokens.isEmpty else {
            DispatchQueue.main.async { completion?(true) }
            return
        }
        apiService.getMyFeedback(tokens: tokens) { [weak self] items, error in
            DispatchQueue.main.async {
                guard let self = self else { return }
                guard let items = items, error == nil else {
                    completion?(false)
                    return
                }
                // Re-read the store: a submission may have been added while the request was in flight
                let result = Self.merge(stored: self.store.all(), remote: items)
                self.store.save(result.items)
                if notify {
                    self.postResolvedNotification(for: result.newlyResolved)
                }
                completion?(true)
            }
        }
    }

    /// Posts immediately (no trigger), so it never sits among the pending quote notifications that
    /// NotificationSchedulerService clears and reschedules.
    private func postResolvedNotification(for resolved: [StoredFeedback]) {
        guard let content = Self.notificationContent(for: resolved) else { return }
        let notification = UNMutableNotificationContent()
        notification.title = content.title
        notification.body = content.body
        notification.sound = .default
        notification.userInfo = ["type": Self.notificationType, "feedbackId": content.feedbackID]
        let request = UNNotificationRequest(identifier: "feedback-resolved-\(UUID().uuidString)", content: notification, trigger: nil)
        UNUserNotificationCenter.current().add(request) { error in
            if let error = error {
                print("Error posting feedback notification: \(error.localizedDescription)")
            }
        }
    }
}
