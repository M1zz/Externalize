import SwiftUI
import UIKit
import UserNotifications
import LeeoKit

struct ContentView: View {
    @Environment(MemoModel.self) private var model
    @Environment(AppRouter.self) private var router
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.foldLayout) private var fold

    @AppStorage(OnboardingKey.completed) private var hasCompletedOnboarding = false
    @State private var isShowingOnboarding = !UserDefaults.standard.bool(forKey: OnboardingKey.completed)
    @State private var isReviewing = false
    @State private var isShowingSettings = false
    @State private var isLookingBack = false
    @State private var deciding: Memo?
    @State private var scheduling: Memo?
    /// iPhone Duo unfolded: the memo whose endings stand on the other side of the fold.
    @State private var focusedID: Memo.ID?
    @State private var draft = ""
    @State private var captureCount = 0
    @State private var resolveCount = 0
    @FocusState private var isCaptureFocused: Bool

    var body: some View {
        // Folded (or any ordinary iPhone) this is the list alone, as before.
        // Unfolded on iPhone Duo: the list and the capture line stay on the choose side,
        // the picked memo's endings stand on the result side (foldResultPane).
        FoldSplitView {
            NavigationStack {
                Group {
                    if model.open.isEmpty && model.scheduled.isEmpty {
                        clearState
                    } else {
                        memoList
                    }
                }
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItemGroup(placement: .topBarTrailing) {
                        Button {
                            isLookingBack = true
                        } label: {
                            Image(systemName: "chart.bar")
                        }
                        .accessibilityLabel("Looking back")

                        Button {
                            isShowingOnboarding = true
                        } label: {
                            Image(systemName: "questionmark.circle")
                        }
                        .accessibilityLabel("How it works")

                        Button {
                            isShowingSettings = true
                        } label: {
                            Image(systemName: "gearshape")
                        }
                        .accessibilityLabel("Settings")
                    }
                }
                .safeAreaInset(edge: .bottom) { captureBar }
                .sheet(item: $deciding) { memo in
                    DecisionSheet(memo: memo) { decision in
                        deciding = nil
                        apply(decision, to: memo)
                    }
                }
                .sheet(item: $scheduling) { memo in
                    SchedulePicker { date in
                        scheduling = nil
                        model.schedule(memo, at: date)
                    }
                }
                .sheet(isPresented: $isLookingBack) {
                    InsightsView { memo in deciding = memo }
                        .environment(model)
                }
                .sheet(isPresented: $isShowingSettings) {
                    SettingsView()
                        .environment(model)
                }
                .fullScreenCover(isPresented: $isReviewing) {
                    ReviewView()
                        .environment(model)
                        .foldConfined()
                }
                .fullScreenCover(isPresented: $isShowingOnboarding) {
                    OnboardingView {
                        hasCompletedOnboarding = true
                        isShowingOnboarding = false
                    }
                    .foldConfined()
                }
            }
        } result: {
            foldResultPane
        }
        .sensoryFeedback(.impact(weight: .light), trigger: captureCount)
        .sensoryFeedback(.success, trigger: resolveCount)
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                model.refresh()
                model.resyncReminders()
                UNUserNotificationCenter.current().setBadgeCount(model.open.count)
                routeIfNeeded()
            }
            // Siri · Spotlight 가 적어 둔 생각을 찾게 다시 색인한다.
            if phase == .active || phase == .background { Task { await MemoEntity.reindex() } }
        }
        .onChange(of: router.pending) { _, _ in routeIfNeeded() }
        .onChange(of: model.open.count) { _, count in
            UNUserNotificationCenter.current().setBadgeCount(count)
        }
        .onReceive(NotificationCenter.default.publisher(for: .memosDidChangeExternally)) { _ in
            model.refresh()
        }
        #if DEBUG
        .task { await startScreenshotScene() }
        #endif
        .task {
            // Scheduled memos come back into the open list when their time arrives.
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(30))
                model.refresh()
            }
        }
    }

    // MARK: - Sections

    private var clearState: some View {
        ContentUnavailableView {
            Label("Your head is clear", systemImage: "brain.head.profile")
        } description: {
            if model.resolvedToday > 0 {
                Text("You settled \(model.resolvedToday) things today.")
            } else {
                Text("When something pops into your head, write it below and let it go.\nTonight you'll decide what to do with it.")
            }
        }
    }

    private var memoList: some View {
        List {
            if !model.open.isEmpty {
                Section {
                    Button {
                        isReviewing = true
                    } label: {
                        Label("Settle them now (\(model.open.count))", systemImage: "checklist")
                            .font(.headline)
                            .leeoRolling(model.open.count)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 6)
                    }
                    .buttonStyle(.borderedProminent)
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
                }

                Section {
                    ForEach(model.open) { memo in
                        row(for: memo)
                    }
                } header: {
                    Text("On your mind")
                } footer: {
                    Text("Each one needs an ending: do it, schedule it, or drop it.")
                }
            }

            if !model.scheduled.isEmpty {
                Section("Scheduled") {
                    ForEach(model.scheduled) { memo in
                        row(for: memo)
                    }
                }
            }

            if model.open.count + model.scheduled.count <= 2 {
                Section {
                    WidgetTip()
                }
            }
        }
        .listStyle(.insetGrouped)
        .animation(.default, value: model.open)
        .animation(.default, value: model.scheduled)
        .scrollDismissesKeyboard(.interactively)
        // 물러나기: 하나를 끝내거나 내려놓으면 남은 목록 전체를 한 번 보여 주며 맺는다
        .leeoPullOut(trigger: resolveCount)
    }

    private func row(for memo: Memo) -> some View {
        Button {
            // Unfolded, the endings already stand beside the list: tapping picks.
            if fold.isUnfolded {
                focusedID = memo.id
            } else {
                deciding = memo
            }
        } label: {
            MemoRow(memo: memo)
        }
        .tint(.primary)
        .listRowBackground(isFocused(memo) ? Color.accentColor.opacity(0.15) : nil)
        .accessibilityAddTraits(isFocused(memo) ? .isSelected : [])
        .swipeActions(edge: .leading, allowsFullSwipe: true) {
            Button {
                apply(.done, to: memo)
            } label: {
                Label("Done", systemImage: "checkmark")
            }
            .tint(.green)
        }
        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
            Button(role: .destructive) {
                apply(.drop, to: memo)
            } label: {
                Label("Drop it", systemImage: "trash")
            }
            Button {
                scheduling = memo
            } label: {
                Label("Schedule", systemImage: "calendar")
            }
            .tint(.blue)
        }
    }

    private var captureBar: some View {
        HStack(spacing: 10) {
            // 자리 글(placeholder)은 큰 글자에서 한 줄로 말줄임된다 — 비어 있을 때 같은 글을 밑에 깔아
            // 줄을 넘기게 하고, 입력 칸은 그 위에 겹친다. 칸 높이는 둘 중 큰 쪽을 따른다.
            ZStack(alignment: .topLeading) {
                if draft.isEmpty {
                    Text("What's on your mind?")
                        .foregroundStyle(.tertiary)
                        .accessibilityHidden(true)
                }
                TextField(text: $draft, prompt: Text(verbatim: ""), axis: .vertical) {
                    Text("What's on your mind?")
                }
                .lineLimit(1...4)
                .focused($isCaptureFocused)
                .submitLabel(.done)
                .onSubmit(capture)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .contentShape(Rectangle())
            .onTapGesture { isCaptureFocused = true }  // 입력 칸보다 긴 자리 글 아랫줄을 눌러도 쓰기 시작
            .background(Color(uiColor: .secondarySystemBackground), in: RoundedRectangle(cornerRadius: 20))

            Button(action: capture) {
                Image(systemName: "arrow.up.circle.fill")
                    .font(.largeTitle)
            }
            .disabled(draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            .accessibilityLabel("Write it down")
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background(.bar)
    }

    // MARK: - iPhone Duo result side

    /// The picked memo, or the first one still waiting when nothing (or a settled one) is picked.
    private var focusedMemo: Memo? {
        let all = model.open + model.scheduled
        return all.first { $0.id == focusedID } ?? all.first
    }

    private func isFocused(_ memo: Memo) -> Bool {
        fold.isUnfolded && memo.id == focusedMemo?.id
    }

    /// The same endings the decision sheet offers, standing beside the list.
    /// With nothing left it shows the Lock Screen tip, so the side is never empty.
    private var foldResultPane: some View {
        Group {
            if let memo = focusedMemo {
                ScrollView {
                    MemoDecisionCard(
                        memo: memo,
                        onDone: { apply(.done, to: memo) },
                        onSchedule: { scheduling = memo },
                        onDrop: { apply(.drop, to: memo) }
                    )
                    .padding(.vertical, 28)
                    .frame(maxWidth: 520)
                    .frame(maxWidth: .infinity)
                }
                .scrollBounceBehavior(.basedOnSize)
            } else {
                // The list side already says the head is clear; this side points to the next capture.
                WidgetTip()
                    .padding(20)
                    .background(Color(uiColor: .secondarySystemGroupedBackground),
                                in: RoundedRectangle(cornerRadius: 16))
                    .frame(maxWidth: 460)
                    .padding(24)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(uiColor: .systemGroupedBackground))
        .animation(.default, value: focusedMemo?.id)
    }

    // MARK: - Actions

    private func capture() {
        let text = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        model.capture(text)
        RememberIntent.donate(text)
        draft = ""
        captureCount += 1
        isCaptureFocused = true
        NotificationPermission.requestIfNeeded()
    }

    private func apply(_ decision: Decision, to memo: Memo) {
        switch decision {
        case .done:
            model.complete(memo)
            resolveCount += 1
        case .drop:
            model.drop(memo)
            resolveCount += 1
        case .schedule(let date):
            model.schedule(memo, at: date)
        }
    }

    private func routeIfNeeded() {
        guard scenePhase == .active, let destination = router.pending else { return }
        router.pending = nil
        isShowingOnboarding = false
        switch destination {
        case .capture:
            isReviewing = false
            isCaptureFocused = true
        case .review:
            isReviewing = !model.open.isEmpty
        case .memo(let id):
            isReviewing = false
            deciding = (model.open + model.scheduled).first { $0.id == id }
        }
    }
}

#if DEBUG
/// 스토어 스크린샷 전용 — Release 빌드에는 들어가지 않는다.
/// `-shotScene typing|review|schedule|donow|clear` 로 그 화면에서 시작한다.
/// `-shotDraft "…"` 는 입력 줄에 미리 넣을 글, `-shotSettled N` 은 이미 끝낸 개수.
enum ScreenshotScene {
    static var scene: String? { UserDefaults.standard.string(forKey: "shotScene") }
    static var draft: String { UserDefaults.standard.string(forKey: "shotDraft") ?? "" }
    static var settled: Int { UserDefaults.standard.integer(forKey: "shotSettled") }
}

extension ContentView {
    @MainActor
    fileprivate func startScreenshotScene() async {
        guard let scene = ScreenshotScene.scene else { return }
        try? await Task.sleep(for: .milliseconds(600))
        switch scene {
        case "typing":
            draft = ScreenshotScene.draft
            isCaptureFocused = true
        case "schedule":
            scheduling = model.open.first
        case "review", "donow", "clear":
            isReviewing = true
        default:
            break
        }
    }
}
#endif

private enum OnboardingKey {
    static let completed = "onboarding.completed"
}

enum Decision: Equatable {
    case done
    case drop
    case schedule(Date)
}

enum NotificationPermission {
    /// Asked right after the first capture — the moment the evening reminder starts to matter.
    static func requestIfNeeded() {
        Task {
            let center = UNUserNotificationCenter.current()
            guard await center.notificationSettings().authorizationStatus == .notDetermined else { return }
            _ = try? await center.requestAuthorization(options: [.alert, .sound, .badge])
            ReminderScheduler.sync(MemoRepository.shared.load())
        }
    }
}

// MARK: - Row

struct MemoRow: View {
    let memo: Memo

    var body: some View {
        TimelineView(.periodic(from: .now, by: 60)) { context in
            VStack(alignment: .leading, spacing: 4) {
                Text(memo.text)
                    .font(.body)
                    .multilineTextAlignment(.leading)
                MemoMeta(memo: memo, now: context.date)
            }
            .padding(.vertical, 2)
        }
        .accessibilityElement(children: .combine)
        .accessibilityHint("Double-tap to decide what to do with it")
    }
}

/// "3 hours ago", "Tomorrow 9:00 AM", "Waiting over a day".
struct MemoMeta: View {
    let memo: Memo
    let now: Date
    @Environment(\.dynamicTypeSize) private var typeSize

    /// 한 줄에 늘어놓는다. 아주 큰 글자에서는 한 줄에 안 들어가 조각마다 줄을 바꾼다 — 잘리지 않게.
    private var layout: AnyLayout {
        typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 2))
            : AnyLayout(HStackLayout(spacing: 4))
    }

    var body: some View {
        layout {
            if let remindAt = memo.remindAt, remindAt > now {
                HStack(spacing: 4) { Image(systemName: "bell"); Text(remindAt, format: .relative(presentation: .named)) }
                Text(remindAt, style: .time)
            } else if memo.isStale(at: now) {
                HStack(spacing: 4) { Image(systemName: "exclamationmark.circle"); Text("Waiting over a day") }
            } else {
                HStack(spacing: 4) { Image(systemName: "clock"); Text(memo.waitingSince, format: .relative(presentation: .named)) }
            }
            if memo.postponeCount >= 2 {
                Text("· Put off \(memo.postponeCount) times")
            }
        }
        .font(.caption)
        .foregroundStyle(memo.isStale(at: now) || memo.postponeCount >= 3 ? Color.orange : Color.secondary)
    }
}

// MARK: - Decision

/// Tap a memo anywhere → the same three endings.
struct DecisionSheet: View {
    let memo: Memo
    let onDecide: (Decision) -> Void

    @State private var isPickingTime = false

    var body: some View {
        VStack(spacing: 0) {
            MemoDecisionCard(
                memo: memo,
                onDone: { onDecide(.done) },
                onSchedule: { isPickingTime = true },
                onDrop: { onDecide(.drop) }
            )
            .padding(.top, 28)

            Spacer(minLength: 0)
        }
        .presentationDetents([.medium])
        .presentationDragIndicator(.visible)
        .sheet(isPresented: $isPickingTime) {
            SchedulePicker { date in
                isPickingTime = false
                onDecide(.schedule(date))
            }
        }
    }
}

/// The memo and its three endings. The decision sheet and, on an unfolded iPhone Duo,
/// the side beside the list both show this.
struct MemoDecisionCard: View {
    let memo: Memo
    let onDone: () -> Void
    let onSchedule: () -> Void
    let onDrop: () -> Void

    var body: some View {
        VStack(spacing: 20) {
            VStack(spacing: 6) {
                Text(memo.text)
                    .font(.title2.bold())
                    .multilineTextAlignment(.center)
                MemoMeta(memo: memo, now: .now)
            }
            .padding(.horizontal)

            DecisionButtons(onDone: onDone, onSchedule: onSchedule, onDrop: onDrop)
                .padding(.horizontal)
        }
    }
}

struct DecisionButtons: View {
    var doneTitle: LocalizedStringKey = "Done — it's handled"
    let onDone: () -> Void
    let onSchedule: () -> Void
    let onDrop: () -> Void

    var body: some View {
        VStack(spacing: 10) {
            Button(action: onDone) {
                Label(doneTitle, systemImage: "checkmark.circle.fill")
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
            }
            .buttonStyle(.borderedProminent)
            .tint(.green)

            Button(action: onSchedule) {
                Label("Pick a time", systemImage: "calendar.badge.clock")
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
            }
            .buttonStyle(.bordered)
            .tint(.blue)

            Button(role: .destructive, action: onDrop) {
                Label("Drop it — doesn't need doing", systemImage: "trash")
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
            }
            .buttonStyle(.bordered)
        }
        .font(.headline)
    }
}

// MARK: - Schedule

struct SchedulePicker: View {
    let onPick: (Date) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var custom = Date.now.addingTimeInterval(3_600)

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(ScheduleOption.allCases) { option in
                        if let date = option.date() {
                            Button {
                                onPick(date)
                            } label: {
                                HStack {
                                    Label(option.title, systemImage: option.symbol)
                                    Spacer()
                                    Text(date, format: .dateTime.weekday(.abbreviated).hour().minute())
                                        .foregroundStyle(.secondary)
                                }
                            }
                            .tint(.primary)
                        }
                    }
                }

                Section("Other time") {
                    DatePicker("Remind me", selection: $custom, in: Date.now..., displayedComponents: [.date, .hourAndMinute])
                    Button("Remind me then") { onPick(custom) }
                }
            }
            .navigationTitle("When will you do it?")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button { dismiss() } label: { Label("Cancel", systemImage: "xmark") }
                }
            }
        }
        .presentationDetents(Self.detents)
    }

    private static var detents: Set<PresentationDetent> {
        #if DEBUG
        if ScreenshotScene.scene == "schedule" { return [.large] }
        #endif
        return [.medium, .large]
    }
}

// MARK: - Widget tip

struct WidgetTip: View {
    var body: some View {
        Label {
            VStack(alignment: .leading, spacing: 2) {
                Text("Write it down from your Lock Screen")
                    .font(.subheadline.weight(.semibold))
                Text("Long-press the Lock Screen → Customize → Lock Screen → add the Externalize widget. One tap opens a blank line.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        } icon: {
            Image(systemName: "lock.iphone")
                .foregroundStyle(.tint)
        }
    }
}

#Preview {
    ContentView()
        .environment(MemoModel())
        .environment(AppRouter.shared)
}
