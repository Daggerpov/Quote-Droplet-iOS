//
//  FeedbackStore.swift
//  Quote Droplet
//
//  Created by Daniel Agapov on 2026-12-19.
//

import Foundation

/// The feedback this device has sent, persisted in UserDefaults. Each submission is identified by the token the
/// backend returned; the token is also what the app uses to ask for the submission's status later.
final class FeedbackStore {
    static let shared = FeedbackStore()

    private let defaults: UserDefaults
    private let key = "storedFeedbackSubmissions"

    /// Posted (on the main thread) after the stored list changes, so an open "Your feedback" screen can reload.
    static let didChangeNotification = Notification.Name("FeedbackStoreDidChange")

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    /// Newest first.
    func all() -> [StoredFeedback] {
        guard let data = defaults.data(forKey: key),
              let items = try? JSONDecoder().decode([StoredFeedback].self, from: data) else { return [] }
        return items.sorted { $0.createdAt > $1.createdAt }
    }

    func save(_ items: [StoredFeedback]) {
        if let data = try? JSONEncoder().encode(items) {
            defaults.set(data, forKey: key)
            DispatchQueue.main.async {
                NotificationCenter.default.post(name: Self.didChangeNotification, object: nil)
            }
        }
    }

    func add(token: String, serverId: Int?, type: String, text: String, date: Date = Date()) {
        var items = all()
        guard !items.contains(where: { $0.token == token }) else { return }
        items.append(StoredFeedback(token: token, serverId: serverId, type: type, text: text, createdAt: date))
        save(items)
    }
}
