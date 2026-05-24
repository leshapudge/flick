import SwiftUI

struct RatingBadgeView: View {
    let rating: Double

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: "star.fill")
                .font(.caption)
                .foregroundStyle(FlickTheme.gold)
            Text(Formatters.rating(rating))
                .font(.caption.weight(.bold))
                .foregroundStyle(FlickTheme.gold)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(FlickTheme.gold.opacity(0.15), in: RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(FlickTheme.gold.opacity(0.3)))
    }
}
