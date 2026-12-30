import Charts
import LeeoKit
import SwiftUI

/// Looking back: what you settled this week, what keeps getting put off, and every recent ending.
struct InsightsView: View {
    @Environment(MemoModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    /// Picked a thought that keeps getting put off — the caller opens its three endings.
    let onDecide: (Memo) -> Void

    @State private var records: [DecisionRecord] = DecisionLog.shared.load()

    private var insight: WeekInsight { WeekInsight(records: records) }
    private var stuck: [Memo] {
        (model.open + model.scheduled).filter { $0.postponeCount >= 3 }
    }

    var body: some View {
        NavigationStack {
            List {
                if records.isEmpty {
                    ContentUnavailableView {
                        Label("Nothing settled yet", systemImage: "chart.bar")
                    } description: {
                        Text("Every thought you finish or drop shows up here, so you can see your week.")
                    }
                    .listRowBackground(Color.clear)
                } else {
                    week
                }

                if !stuck.isEmpty {
                    Section {
                        ForEach(stuck) { memo in
                            Button {
                                dismiss()
                                onDecide(memo)
                            } label: {
                                MemoRow(memo: memo)
                            }
                            .tint(.primary)
                        }
                    } header: {
                        Text("Keeps getting put off")
                    } footer: {
                        Text("Put off three times or more. Do it, give it a real time, or admit it doesn't need doing.")
                    }
                }

                if !records.isEmpty {
                    Section {
                        ForEach(records.prefix(50)) { record in
                            EndingRow(record: record)
                                .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                    Button {
                                        model.bringBack(record)
                                        records = DecisionLog.shared.load()
                                    } label: {
                                        Label("Bring back", systemImage: "arrow.uturn.backward")
                                    }
                                    .tint(.blue)
                                }
                        }
                    } header: {
                        Text("Recent endings")
                    } footer: {
                        Text("Swipe an ending to bring the thought back.")
                    }
                }
            }
            .navigationTitle("Looking back")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button { dismiss() } label: { Label("Close", systemImage: "xmark") }
                }
            }
        }
    }

    @ViewBuilder
    private var week: some View {
        let insight = insight
        Section {
            HStack(spacing: 12) {
                Figure(value: insight.done, title: "Done", tint: .green)
                Figure(value: insight.dropped, title: "Dropped", tint: .secondary)
                Figure(value: insight.streak, title: "Days in a row", tint: .orange)
            }
            .listRowBackground(Color.clear)
            .listRowInsets(EdgeInsets(top: 4, leading: 0, bottom: 4, trailing: 0))

            Chart(insight.days) { day in
                BarMark(x: .value("Day", day.date, unit: .day), y: .value("Count", day.done))
                    .foregroundStyle(by: .value("Ending", String(localized: "Done")))
                BarMark(x: .value("Day", day.date, unit: .day), y: .value("Count", day.dropped))
                    .foregroundStyle(by: .value("Ending", String(localized: "Dropped")))
            }
            .chartForegroundStyleScale([String(localized: "Done"): Color.green, String(localized: "Dropped"): Color.gray])
            .chartXAxis {
                AxisMarks(values: .stride(by: .day)) { _ in
                    AxisValueLabel(format: .dateTime.weekday(.narrow), centered: true)
                }
            }
            .chartYAxis { AxisMarks(values: .automatic(desiredCount: 3)) }
            .frame(height: 160)
            .padding(.vertical, 6)
            .accessibilityLabel("This week")
            .accessibilityValue("Done \(insight.done), dropped \(insight.dropped)")

            if let hours = insight.medianHoursToDecide {
                LabeledContent("Usually decided within") {
                    Text(Duration.seconds(max(hours, 1.0 / 60) * 3_600),
                         format: .units(allowed: [.days, .hours, .minutes], width: .wide, maximumUnitCount: 1))
                }
            }
        } header: {
            Text("This week")
        }
    }
}

/// One big number with its name underneath.
private struct Figure: View {
    let value: Int
    let title: LocalizedStringKey
    let tint: Color

    var body: some View {
        VStack(spacing: 2) {
            Text(value, format: .number)
                .font(.system(.title, design: .rounded).weight(.bold).monospacedDigit())
                .leeoRolling(value)
                .foregroundStyle(tint)
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14))
        .accessibilityElement(children: .combine)
    }
}

private struct EndingRow: View {
    let record: DecisionRecord

    var body: some View {
        Label {
            VStack(alignment: .leading, spacing: 2) {
                Text(record.text)
                    .strikethrough(record.outcome == .dropped)
                Text(record.decidedAt, format: .relative(presentation: .named))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        } icon: {
            Image(systemName: record.outcome == .done ? "checkmark.circle.fill" : "trash")
                .foregroundStyle(record.outcome == .done ? Color.green : Color.secondary)
        }
        .accessibilityElement(children: .combine)
        .accessibilityValue(record.outcome == .done ? Text("Done") : Text("Dropped"))
    }
}

#Preview {
    InsightsView { _ in }
        .environment(MemoModel())
}
