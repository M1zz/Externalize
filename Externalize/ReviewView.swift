import LeeoKit
import SwiftUI

/// The evening ritual: one memo at a time, each gets an ending.
struct ReviewView: View {
    @Environment(MemoModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var total = 0
    @State private var settledCount = 0
    @State private var doingSince: Date?
    @State private var isPickingTime = false
    @State private var feedback = 0

    private var current: Memo? { model.open.first }

    var body: some View {
        VStack(spacing: 0) {
            header

            if let memo = current {
                card(for: memo)
                    .id(memo.id)
                    // 동작 줄이기면 옆으로 밀지 않고 겹쳐 바뀐다
                    .transition(reduceMotion ? .opacity
                                : .asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity),
                                              removal: .move(edge: .leading).combined(with: .opacity)))
            } else {
                finished
            }
        }
        .animation(.snappy, value: current?.id)
        // 조명 변화: 하나씩 다 정리하고 나면 화면에 따뜻한 빛이 든다
        .leeoWarmth(current == nil && settledCount > 0)
        .sensoryFeedback(.success, trigger: feedback)
        .onAppear {
            total = model.open.count
            #if DEBUG
            startScreenshotScene()
            #endif
        }
        .sheet(isPresented: $isPickingTime) {
            SchedulePicker { date in
                isPickingTime = false
                if let memo = current {
                    settle { model.schedule(memo, at: date) }
                }
            }
        }
    }

    private var header: some View {
        HStack {
            if current != nil, total > 0 {
                Text("\(min(settledCount + 1, total)) of \(total)")
                    .font(.subheadline.monospacedDigit().weight(.semibold))
                    .leeoRolling(settledCount)
                    .foregroundStyle(.secondary)
                ProgressView(value: Double(settledCount), total: Double(max(total, 1)))
                    .frame(maxWidth: 120)
                    .accessibilityHidden(true)   // "2 of 5" 가 같은 말을 한다
            }
            Spacer()
            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .font(.title2)
                    .symbolRenderingMode(.hierarchical)
                    .foregroundStyle(.secondary)
            }
            .accessibilityLabel("Close")
        }
        .padding(.horizontal, 20)
        .padding(.top, 12)
    }

    /// 글자를 아주 키우면 한 화면에 안 들어간다 — 그때만 스크롤로
    private func card(for memo: Memo) -> some View {
        ViewThatFits(in: .vertical) {
            cardContent(for: memo)
            ScrollView { cardContent(for: memo) }
        }
    }

    private func cardContent(for memo: Memo) -> some View {
        VStack(spacing: 24) {
            Spacer(minLength: 0)

            VStack(spacing: 10) {
                Text(memo.text)
                    .font(.system(.largeTitle, design: .rounded).weight(.bold))
                    .multilineTextAlignment(.center)
                    .minimumScaleFactor(0.5)
                MemoMeta(memo: memo, now: .now)
            }
            .padding(.horizontal, 24)

            Spacer(minLength: 0)

            if let doingSince {
                doing(memo, since: doingSince)
            } else {
                choices(for: memo)
            }
        }
        .padding(.bottom, 24)
    }

    private func choices(for memo: Memo) -> some View {
        VStack(spacing: 10) {
            Button {
                withAnimation { doingSince = .now }
            } label: {
                VStack(spacing: 2) {
                    Label("Do it now", systemImage: "bolt.fill")
                    Text("If it takes two minutes, just do it")
                        .font(.caption)
                        .opacity(0.85)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
            }
            .buttonStyle(.borderedProminent)
            .tint(.green)

            Button {
                isPickingTime = true
            } label: {
                Label("Pick a time", systemImage: "calendar.badge.clock")
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
            }
            .buttonStyle(.bordered)
            .tint(.blue)

            Button(role: .destructive) {
                settle { model.drop(memo) }
            } label: {
                Label("Drop it — doesn't need doing", systemImage: "trash")
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
            }
            .buttonStyle(.bordered)
        }
        .font(.headline)
        .padding(.horizontal, 24)
    }

    /// "Do it now" — go do it, then come back and tick it off.
    private func doing(_ memo: Memo, since start: Date) -> some View {
        VStack(spacing: 14) {
            Text(timerInterval: start...start.addingTimeInterval(120), countsDown: true)
                .font(.system(.largeTitle, design: .rounded, weight: .semibold).monospacedDigit())
                .foregroundStyle(.green)
            Text("Go do it. Come back when it's done.")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            Button {
                settle { model.complete(memo) }
            } label: {
                Label("Done", systemImage: "checkmark.circle.fill")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
            }
            .buttonStyle(.borderedProminent)
            .tint(.green)

            Button("Not now — back to choices") {
                withAnimation { doingSince = nil }
            }
            .font(.subheadline)
        }
        .padding(.horizontal, 24)
    }

    private var finished: some View {
        VStack(spacing: 16) {
            Spacer()
            Image(systemName: "sparkles")
                .font(.system(size: 56))
                .foregroundStyle(.tint)
                .accessibilityHidden(true)
            Text("Your head is clear")
                .font(.largeTitle.bold())
                .multilineTextAlignment(.center)
                .accessibilityAddTraits(.isHeader)
            if settledCount > 0 {
                Text("You settled \(settledCount) things. Nothing is left hanging.")
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            Spacer()
            // 다 정리한 직후 — 지금까지 내려놓은 수가 문턱을 넘었을 때만 응원 부탁 카드가 선다
            LeeoTipAskSlot<ExternalizeSpec>(tipJar: ExternalizeSpec.tipJar, reached: ExternalizeTipMoments.reachedNow)
            Button {
                dismiss()
            } label: {
                Text("Close")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
            }
            .buttonStyle(.borderedProminent)
            .padding(.horizontal, 24)
            .padding(.bottom, 24)
        }
        .padding(.horizontal, 24)
    }

    #if DEBUG
    private func startScreenshotScene() {
        guard let scene = ScreenshotScene.scene else { return }
        settledCount = ScreenshotScene.settled
        total = model.open.count + settledCount
        switch scene {
        case "donow": doingSince = .now.addingTimeInterval(-2)
        default: break
        }
    }
    #endif

    private func settle(_ action: () -> Void) {
        action()
        doingSince = nil
        settledCount += 1
        feedback += 1
    }
}

#Preview {
    ReviewView()
        .environment(MemoModel())
}
