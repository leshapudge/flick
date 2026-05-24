import SwiftUI

struct WatchRatingSheet: View {
    let movie: Movie
    var initialRating: Double? = nil
    var title: String = "Как фильм?"
    var showsSkip: Bool = true
    let onSubmit: (Double) -> Void
    var onSkip: (() -> Void)? = nil

    @State private var rating: Double = 7
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                if let url = ImageURLBuilder.poster(movie.posterPath, size: "w342") {
                    AsyncImage(url: url) { phase in
                        if case .success(let image) = phase {
                            image.resizable().scaledToFill()
                        } else {
                            Rectangle().fill(FlickTheme.surface)
                        }
                    }
                    .frame(width: 100, height: 150)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }

                VStack(spacing: 6) {
                    Text(title)
                        .font(.title2.weight(.bold))
                        .foregroundStyle(.white)
                    Text(movie.title)
                        .font(.subheadline)
                        .foregroundStyle(FlickTheme.textSecondary)
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                }

                VStack(spacing: 12) {
                    Text(Formatters.rating(rating))
                        .font(.system(size: 44, weight: .heavy, design: .rounded))
                        .foregroundStyle(FlickTheme.gold)

                    Slider(value: $rating, in: 1...10, step: 0.5)
                        .tint(FlickTheme.accent)

                    HStack {
                        Text("1")
                        Spacer()
                        Text("10")
                    }
                    .font(.caption)
                    .foregroundStyle(FlickTheme.textMuted)
                }
                .padding(.horizontal, 8)

                Button {
                    onSubmit(rating)
                    dismiss()
                } label: {
                    Text("Сохранить оценку")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                }
                .buttonStyle(.borderedProminent)
                .tint(FlickTheme.accent)

                if showsSkip, let onSkip {
                    Button("Без оценки") {
                        onSkip()
                        dismiss()
                    }
                    .foregroundStyle(FlickTheme.textSecondary)
                }

                Spacer(minLength: 0)
            }
            .padding(24)
            .background(FlickTheme.background)
            .navigationBarTitleDisplayMode(.inline)
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        .onAppear {
            if let initialRating {
                rating = initialRating
            }
        }
    }
}
