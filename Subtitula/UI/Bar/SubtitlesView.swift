import SubtitulaCore
import SwiftUI

/// Roll-up subtitles like TV captions. The current sentence only grows (confirmed words are
/// appended, never rewritten); when it ends, the next enters from below and the previous dims.
struct SubtitlesView: View {
    let lines: [CaptionLine]
    let placeholder: String
    let bar: BarSettings

    var body: some View {
        let style = CaptionStyle(bar: bar)
        let rows = Array(lines.suffix(2))
        let lastID = rows.last?.id

        VStack(alignment: .leading, spacing: 4) {
            if rows.isEmpty {
                Text(verbatim: placeholder)
                    .font(.system(size: bar.fontSize * 0.8, weight: .medium))
                    .foregroundStyle(style.secondary)
            }
            ForEach(rows) { line in
                let isCurrent = line.id == lastID
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: line.translation)
                        .font(.system(size: isCurrent ? bar.fontSize : bar.fontSize * 0.7,
                                      weight: isCurrent ? bar.weight : .medium))
                        .foregroundStyle(isCurrent ? style.primary : style.secondary)
                        .lineLimit(isCurrent ? 2 : 1)
                        .truncationMode(.head)   // a growing sentence keeps its newest words visible
                    if isCurrent && bar.showOriginal {
                        Text(verbatim: "\(line.language.uppercased()) · \(line.original)")
                            .font(.system(size: bar.fontSize * 0.55))
                            .foregroundStyle(style.tertiary)
                            .lineLimit(1)
                            .truncationMode(.head)
                    }
                }
                .transition(.asymmetric(
                    insertion: .move(edge: .bottom).combined(with: .opacity),
                    removal: .move(edge: .top).combined(with: .opacity)))
            }
        }
        .animation(.spring(duration: 0.4, bounce: 0), value: lastID)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
        .padding(.trailing, 22)
        .padding(.vertical, 14)
        .clipped()
    }
}
