//
//  FeedbackHistory_Tests.swift
//  Quote DropletTests
//
//  Created by Daniel Agapov on 2026-12-19.
//

import Testing
@testable import Quote_Droplet
import Foundation

@Suite("Feedback History Tests", .serialized) final class FeedbackHistory_Tests {

    private func makeStore() -> FeedbackStore {
        let suite = "feedback-history-tests-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defaults.removePersistentDomain(forName: suite)
        return FeedbackStore(defaults: defaults)
    }

    private func remote(_ id: Int, status: String, note: String? = nil) -> RemoteFeedbackItem {
        RemoteFeedbackItem(id: id, type: "bug", content: "x", status: status, resolutionNote: note,
                           createdAt: "2026-12-01T10:00:00Z", resolvedAt: status == "resolved" ? "2026-12-03T09:30:00Z" : nil)
    }

    @Test func submit_storesTokenWithTypeTextAndDate() {
        let store = makeStore()
        let api = MockAPIService()
        api.setSendFeedbackResponse(success: true, error: nil, token: "0123456789abcdef0123456789abcdef", id: 12)
        let sut = FeedbackViewModel(apiService: api, store: store)
        sut.feedbackText = "  The widget is blank  "
        sut.feedbackType = "Bug Report"

        sut.submitFeedback()

        let saved = store.all()
        #expect(saved.count == 1)
        #expect(saved.first?.token == "0123456789abcdef0123456789abcdef")
        #expect(saved.first?.serverId == 12)
        #expect(saved.first?.type == "Bug Report")
        #expect(saved.first?.text == "The widget is blank")
        #expect(saved.first?.status == "open")
        #expect(sut.lastSubmissionSucceeded)
    }

    @Test func submit_failureStoresNothing() {
        let store = makeStore()
        let api = MockAPIService()
        api.setSendFeedbackResponse(success: false, error: NSError(domain: "t", code: 1))
        let sut = FeedbackViewModel(apiService: api, store: store)
        sut.feedbackText = "Hello"

        sut.submitFeedback()

        #expect(store.all().isEmpty)
        #expect(!sut.lastSubmissionSucceeded)
    }

    @Test func submit_withoutTokenStoresNothing() {
        let store = makeStore()
        let api = MockAPIService()
        api.setSendFeedbackResponse(success: true, error: nil, token: nil, id: nil)
        let sut = FeedbackViewModel(apiService: api, store: store)
        sut.feedbackText = "Hello"

        sut.submitFeedback()

        #expect(store.all().isEmpty)
        #expect(sut.lastSubmissionSucceeded)
    }

    @Test func store_isNewestFirstAndIgnoresDuplicateTokens() {
        let store = makeStore()
        store.add(token: "a", serverId: 1, type: "General", text: "old", date: Date(timeIntervalSince1970: 100))
        store.add(token: "b", serverId: 2, type: "General", text: "new", date: Date(timeIntervalSince1970: 200))
        store.add(token: "a", serverId: 1, type: "General", text: "dup", date: Date(timeIntervalSince1970: 300))

        #expect(store.all().map(\.token) == ["b", "a"])
    }

    @Test func merge_flagsOnlyNewlyResolvedItems() {
        let open = StoredFeedback(token: "a", serverId: 1, type: "Bug Report", text: "one", createdAt: Date())
        var done = StoredFeedback(token: "b", serverId: 2, type: "General", text: "two", createdAt: Date())
        done.status = "resolved"
        let unknown = StoredFeedback(token: "c", serverId: 3, type: "General", text: "three", createdAt: Date())

        let result = FeedbackHistoryService.merge(
            stored: [open, done, unknown],
            remote: [remote(1, status: "resolved", note: "Fixed (https://github.com/x/y/pull/1)"), remote(2, status: "resolved")]
        )

        #expect(result.newlyResolved.map(\.token) == ["a"])
        #expect(result.items[0].status == "resolved")
        #expect(result.items[0].resolutionNote == "Fixed")
        #expect(result.items[0].resolvedAt != nil)
        #expect(result.items[2] == unknown)
    }

    @Test func merge_stillOpenItemsDoNotNotifyAndReopenedItemsClearNote() {
        var resolved = StoredFeedback(token: "a", serverId: 1, type: "General", text: "one", createdAt: Date())
        resolved.status = "resolved"
        resolved.resolutionNote = "Done"

        let result = FeedbackHistoryService.merge(stored: [resolved], remote: [remote(1, status: "open", note: "stale")])

        #expect(result.newlyResolved.isEmpty)
        #expect(result.items[0].status == "open")
        #expect(result.items[0].resolutionNote == nil)
    }

    @Test func notificationContent_singleItemUsesTruncatedNote() {
        var item = StoredFeedback(token: "a", serverId: 7, type: "General", text: "one", createdAt: Date())
        item.status = "resolved"
        item.resolutionNote = String(repeating: "word ", count: 40).trimmingCharacters(in: .whitespaces)

        let content = FeedbackHistoryService.notificationContent(for: [item])

        #expect(content?.title == "Your feedback was resolved")
        #expect((content?.body.count ?? 0) <= 121)
        #expect(content?.body.hasSuffix("…") == true)
        #expect(content?.feedbackID == "7")

        item.resolutionNote = nil
        #expect(FeedbackHistoryService.notificationContent(for: [item])?.body == "Tap to see what changed.")
    }

    @Test func notificationContent_severalItemsAreSummarized() {
        var a = StoredFeedback(token: "a", serverId: 1, type: "General", text: "one", createdAt: Date())
        var b = StoredFeedback(token: "b", serverId: 2, type: "General", text: "two", createdAt: Date())
        a.status = "resolved"; b.status = "resolved"

        let content = FeedbackHistoryService.notificationContent(for: [a, b])

        #expect(content?.title == "2 of your feedback reports were resolved")
        #expect(content?.body == "Tap to see what changed.")
    }

    @Test func notificationContent_skipsTestEntriesAndEmptyLists() {
        var test = StoredFeedback(token: "a", serverId: 1, type: "General", text: "one", createdAt: Date())
        test.status = "resolved"
        test.resolutionNote = "Test entry, ignore"

        #expect(FeedbackHistoryService.notificationContent(for: [test]) == nil)
        #expect(FeedbackHistoryService.notificationContent(for: []) == nil)
    }

    @Test func responses_decodeTheBackendJSON() throws {
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase

        let submit = try decoder.decode(FeedbackSubmitResponse.self, from: Data(#"{"success":true,"id":12,"token":"0123456789abcdef0123456789abcdef"}"#.utf8))
        #expect(submit.id == 12)
        #expect(submit.token == "0123456789abcdef0123456789abcdef")

        let json = #"[{"id":5,"type":"bug","content":"Widget broken","status":"resolved","resolution_note":"Fixed the widget","created_at":"2026-12-01T10:00:00Z","resolved_at":"2026-12-03T09:30:00Z"},{"id":4,"type":"feature","content":"Dark mode","status":"open","resolution_note":null,"created_at":"2026-12-01T10:00:00Z","resolved_at":null}]"#
        let items = try decoder.decode([RemoteFeedbackItem].self, from: Data(json.utf8))
        #expect(items.count == 2)
        #expect(items[0].resolutionNote == "Fixed the widget")
        #expect(APIDateParser.date(from: items[0].resolvedAt) != nil)
        #expect(items[1].resolutionNote == nil)
        #expect(items[1].resolvedAt == nil)
    }

    @Test func sanitizedNote_removesLinksAndDanglingPunctuation() {
        #expect(StoredFeedback.sanitizedNote("Fixed in v6.5 (https://github.com/a/b/pull/1)") == "Fixed in v6.5")
        #expect(StoredFeedback.sanitizedNote("Fixed: https://github.com/a/b/pull/1") == "Fixed")
        #expect(StoredFeedback.sanitizedNote("(https://github.com/a/b/pull/1)") == nil)
        #expect(StoredFeedback.sanitizedNote("Added dark mode.\n\n Thanks!") == "Added dark mode. Thanks!")
        #expect(StoredFeedback.sanitizedNote(nil) == nil)
    }
}
