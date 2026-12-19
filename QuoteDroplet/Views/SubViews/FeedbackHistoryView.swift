//
//  FeedbackHistoryView.swift
//  Quote Droplet
//
//  Created by Daniel Agapov on 2026-12-19.
//

import SwiftUI

/// "Your feedback": what this device has sent, with each submission's status ("Received" or "Resolved") and the
/// resolution note. Shows the saved copy right away (so it works offline) and refreshes from the backend.
@available(iOS 16.0, *)
struct FeedbackHistoryView: View {
    @EnvironmentObject var sharedVars: SharedVarsBetweenTabs
    @State private var items: [StoredFeedback] = FeedbackStore.shared.all()
    @State private var refreshFailed = false

    private var palette: AppPalette { sharedVars.palette }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text("Feedback you've sent from this device, and what came of it. I'll also notify you when one is resolved.")
                    .font(.subheadline)
                    .foregroundColor(palette.secondaryText)
                    .padding(.horizontal, 4)
                if refreshFailed && !items.isEmpty {
                    Label("Couldn't refresh. Showing what was saved.", systemImage: "wifi.slash")
                        .font(.footnote)
                        .foregroundColor(palette.secondaryText)
                        .padding(.horizontal, 4)
                }
                if items.isEmpty {
                    emptyState
                } else {
                    VStack(spacing: 14) {
                        ForEach(items) { item in
                            feedbackCard(item)
                        }
                    }
                }
            }
            .padding(.horizontal, AppMetrics.screenPadding)
            .padding(.top, 8)
            .padding(.bottom, 24)
        }
        .modifier(MainScreenBackgroundStyling())
        .navigationTitle("Your Feedback")
        .navigationBarTitleDisplayMode(.large)
        .refreshable {
            await refresh()
        }
        .task {
            await refresh()
        }
        // The app-wide foreground check can update the list while this screen is open
        .onReceive(NotificationCenter.default.publisher(for: FeedbackStore.didChangeNotification)) { _ in
            items = FeedbackStore.shared.all()
        }
    }

    /// The screen shows the change itself, so no notification is posted for what this refresh finds.
    private func refresh() async {
        let reached: Bool = await withCheckedContinuation { continuation in
            FeedbackHistoryService.shared.refresh(notify: false) { continuation.resume(returning: $0) }
        }
        items = FeedbackStore.shared.all()
        refreshFailed = !reached
    }

    private var emptyState: some View {
        VStack(spacing: 10) {
            Image(systemName: "tray")
                .font(.system(size: 34, weight: .semibold))
                .foregroundColor(palette.accent)
            Text("Nothing sent yet")
                .font(AppFont.sectionTitle)
                .foregroundColor(palette.text)
            Text("Feedback you send from About > Send Feedback will show up here, along with when it's been looked at.")
                .font(.subheadline)
                .foregroundColor(palette.secondaryText)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .modifier(CardStyling(padding: 28))
    }

    private func feedbackCard(_ item: StoredFeedback) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(item.type.uppercased())
                    .font(AppFont.eyebrow)
                    .tracking(1.2)
                    .foregroundColor(palette.accent)
                Spacer()
                Text(item.createdAt.formatted(date: .abbreviated, time: .omitted))
                    .font(.caption)
                    .foregroundColor(palette.secondaryText)
            }

            Text(item.text)
                .font(.body)
                .foregroundColor(palette.text)
                .lineLimit(3)
                .multilineTextAlignment(.leading)

            statusChip(resolved: item.isResolved)

            if item.isResolved, let note = item.resolutionNote {
                VStack(alignment: .leading, spacing: 4) {
                    Text("WHAT CHANGED")
                        .font(AppFont.eyebrow)
                        .tracking(1.2)
                        .foregroundColor(palette.secondaryText)
                    Text(note)
                        .font(.subheadline)
                        .foregroundColor(palette.text)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: AppMetrics.controlRadius, style: .continuous)
                        .fill(palette.raised)
                )
            }
        }
        .modifier(CardStyling(padding: 18))
        .accessibilityElement(children: .combine)
    }

    private func statusChip(resolved: Bool) -> some View {
        HStack(spacing: 4) {
            Image(systemName: resolved ? "checkmark.circle.fill" : "tray.fill")
            Text(resolved ? "Resolved" : "Received")
        }
        .font(.caption.bold())
        .foregroundColor(resolved ? palette.onAccent : palette.accent)
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(Capsule().fill(resolved ? palette.accent : palette.accent.opacity(0.14)))
    }
}
