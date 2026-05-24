import SwiftUI

/// Standard theatrical one-sheet poster (27″ × 40″).
enum MoviePosterAspect {
    static let widthInches: CGFloat = 27
    static let heightInches: CGFloat = 40

    /// Width ÷ height for SwiftUI `aspectRatio`.
    static var ratio: CGFloat { widthInches / heightInches }

    static func height(forWidth width: CGFloat) -> CGFloat {
        width * heightInches / widthInches
    }

    static func width(forHeight height: CGFloat) -> CGFloat {
        height * widthInches / heightInches
    }
}

struct FlickLayoutMetrics: Equatable {
    var isCompact: Bool
    var cardWidth: CGFloat
    var cardHeight: CGFloat
    var deckTopPadding: CGFloat
    var deckButtonGap: CGFloat
    var cardPadding: CGFloat
    var buttonSize: CGFloat
    var buttonSpacing: CGFloat
    var buttonRowHeight: CGFloat
    var horizontalPadding: CGFloat
    var bottomPadding: CGFloat
    var cardSizeInset: CGFloat
    var feedBottomInset: CGFloat

    var deckHeight: CGFloat { cardHeight }

    static func make(size: CGSize, safeArea: EdgeInsets) -> FlickLayoutMetrics {
        let contentHeight = size.height - safeArea.top - safeArea.bottom
        let isCompact = size.width <= 375 || contentHeight < 620

        let horizontalPadding: CGFloat = isCompact ? 8 : 10
        let deckTopPadding: CGFloat = isCompact ? 4 : 6
        let deckButtonGap: CGFloat = isCompact ? 6 : 8
        let bottomPadding: CGFloat = 0
        let cardSizeInset: CGFloat = isCompact ? 6 : 8
        let feedBottomInset: CGFloat = isCompact ? 10 : 14

        let buttonSize: CGFloat = isCompact ? 42 : 46
        let buttonSpacing: CGFloat = isCompact ? 2 : 4
        let buttonRowHeight: CGFloat = isCompact ? 58 : 66

        let cardWidth = size.width - horizontalPadding * 2
        let cardHeight = max(
            contentHeight
                - buttonRowHeight
                - deckTopPadding
                - deckButtonGap
                - bottomPadding
                - feedBottomInset
                - cardSizeInset,
            120
        )

        return FlickLayoutMetrics(
            isCompact: isCompact,
            cardWidth: cardWidth,
            cardHeight: cardHeight,
            deckTopPadding: deckTopPadding,
            deckButtonGap: deckButtonGap,
            cardPadding: isCompact ? 12 : 14,
            buttonSize: buttonSize,
            buttonSpacing: buttonSpacing,
            buttonRowHeight: buttonRowHeight,
            horizontalPadding: horizontalPadding,
            bottomPadding: bottomPadding,
            cardSizeInset: cardSizeInset,
            feedBottomInset: feedBottomInset
        )
    }
}

private struct FlickLayoutKey: EnvironmentKey {
    static let defaultValue = FlickLayoutMetrics(
        isCompact: false,
        cardWidth: 360,
        cardHeight: 520,
        deckTopPadding: 0,
        deckButtonGap: 4,
        cardPadding: 14,
        buttonSize: 46,
        buttonSpacing: 4,
        buttonRowHeight: 66,
        horizontalPadding: 10,
        bottomPadding: 0,
        cardSizeInset: 8,
        feedBottomInset: 14
    )
}

extension EnvironmentValues {
    var flickLayout: FlickLayoutMetrics {
        get { self[FlickLayoutKey.self] }
        set { self[FlickLayoutKey.self] = newValue }
    }
}
