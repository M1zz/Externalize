import SwiftUI

/// Why getting a thought out of your head and giving it an ending works: three studies, each with its source.
/// 연구는 방법을 시험한 것이지 이 앱을 시험한 것이 아니다 — 맨 아래 줄을 빼지 않는다.
struct WhyView: View {
    private struct Study: Identifiable {
        let symbol: String
        let finding: LocalizedStringKey
        let citation: String
        let url: URL
        var id: URL { url }
    }

    private let studies = [
        Study(symbol: "calendar.badge.clock",
              finding: "In experiments, unfinished goals stopped intruding on people's thoughts once they wrote a specific plan for them.",
              citation: "Masicampo & Baumeister, 2011",
              url: URL(string: "https://pubmed.ncbi.nlm.nih.gov/21688924/")!),
        Study(symbol: "moon.stars.fill",
              finding: "People who spent five minutes before bed writing a to-do list fell asleep faster than people who listed what they had already done.",
              citation: "Scullin et al., 2018",
              url: URL(string: "https://pubmed.ncbi.nlm.nih.gov/29058942/")!),
        Study(symbol: "brain.head.profile",
              finding: "A review of the research found that leaving reminders outside your head is a highly effective way to remember what you meant to do.",
              citation: "Gilbert et al., 2022",
              url: URL(string: "https://pubmed.ncbi.nlm.nih.gov/35789477/")!),
    ]

    var body: some View {
        List {
            Section {
                Text("Not a to-do list, not a notes app. One line to write on, one reminder in the evening, and three endings.")
                    .font(.headline)
            }
            Section {
                ForEach(studies) { study in
                    VStack(alignment: .leading, spacing: 8) {
                        Label { Text(study.finding) } icon: { Image(systemName: study.symbol) }
                        Link(destination: study.url) { Text(verbatim: study.citation) }
                    }
                    .padding(.vertical, 4)
                }
            } footer: {
                Text("These studies tested the methods, not this app.")
                    .font(.body)
            }
        }
        .navigationTitle("Why this works")
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview {
    NavigationStack { WhyView() }
}
