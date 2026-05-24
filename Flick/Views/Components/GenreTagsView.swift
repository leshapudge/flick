import SwiftUI

struct GenreTagsView: View {
    let genreIds: [Int]
    var limit = 3

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(GenreCatalog.names(for: genreIds, limit: limit), id: \.self) { name in
                    Text(name)
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(.white.opacity(0.12), in: Capsule())
                        .overlay(Capsule().stroke(.white.opacity(0.08)))
                }
            }
        }
    }
}
