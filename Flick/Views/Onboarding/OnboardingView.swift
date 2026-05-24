import SwiftUI

struct OnboardingView: View {
    @Environment(UserLibraryStore.self) private var library
    @State private var selected: Set<Int> = []

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("STEP 1 OF 1")
                .font(.caption.weight(.semibold))
                .foregroundStyle(FlickTheme.accent)
                .tracking(1)

            Text("What do you love?")
                .font(.largeTitle.weight(.black))
                .foregroundStyle(.white)
                .padding(.top, 8)

            Text("Pick at least 3 genres — the more, the better your feed")
                .font(.body)
                .foregroundStyle(FlickTheme.textSecondary)
                .padding(.top, 8)

            ScrollView(showsIndicators: false) {
                FlowLayout(spacing: 10) {
                    ForEach(GenreCatalog.onboarding) { genre in
                        let isOn = selected.contains(genre.id)
                        Button {
                            UISelectionFeedbackGenerator().selectionChanged()
                            if isOn { selected.remove(genre.id) } else { selected.insert(genre.id) }
                        } label: {
                            Text(genre.name)
                                .font(.subheadline.weight(.semibold))
                                .padding(.horizontal, 16)
                                .padding(.vertical, 11)
                                .background(isOn ? FlickTheme.accent.opacity(0.2) : FlickTheme.card, in: Capsule())
                                .overlay(Capsule().stroke(isOn ? FlickTheme.accent : .white.opacity(0.08), lineWidth: 1.5))
                                .foregroundStyle(isOn ? .white : FlickTheme.textSecondary)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.top, 20)
                .padding(.bottom, 8)
            }
            .padding(.top, 8)

            Button {
                library.completeOnboarding(genreIds: Array(selected))
            } label: {
                Text("Start swiping (\(selected.count)/3+)")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 18)
            }
            .buttonStyle(.borderedProminent)
            .tint(FlickTheme.accent)
            .disabled(selected.count < 3)
            .padding(.top, 12)
        }
        .padding(24)
        .background(FlickTheme.background)
    }
}

/// Simple flow layout for genre chips
struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let result = arrange(proposal: proposal, subviews: subviews)
        return result.size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let result = arrange(proposal: proposal, subviews: subviews)
        for (index, frame) in result.frames.enumerated() {
            subviews[index].place(at: CGPoint(x: bounds.minX + frame.minX, y: bounds.minY + frame.minY), proposal: .unspecified)
        }
    }

    private func arrange(proposal: ProposedViewSize, subviews: Subviews) -> (size: CGSize, frames: [CGRect]) {
        let maxWidth = proposal.width ?? .infinity
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0
        var frames: [CGRect] = []

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x + size.width > maxWidth, x > 0 {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            frames.append(CGRect(origin: CGPoint(x: x, y: y), size: size))
            rowHeight = max(rowHeight, size.height)
            x += size.width + spacing
        }

        return (CGSize(width: maxWidth, height: y + rowHeight), frames)
    }
}
