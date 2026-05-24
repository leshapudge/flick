import SwiftUI

struct ActionButtonsView: View {
    var buttonSize: CGFloat = 46
    var spacing: CGFloat = 4
    var rowHeight: CGFloat = 66
    var isCompact: Bool = false
    let onAction: (SwipeAction) -> Void

    var body: some View {
        VStack(spacing: isCompact ? 4 : 6) {
            HStack(spacing: spacing) {
                actionButton(icon: "xmark", label: "Не моё", color: .red, action: .dislike)
                actionButton(icon: "eye.fill", label: "Смотрел", color: .cyan, action: .watched)
                actionButton(icon: "heart.fill", label: "Хочу", color: FlickTheme.accentSoft, action: .interested)
                actionButton(icon: "star.fill", label: "Избранное", color: FlickTheme.gold, action: .favorite)
            }

            if !isCompact {
                Text("Свайп вправо — «хочу», влево — «не моё»")
                    .font(.caption2)
                    .foregroundStyle(FlickTheme.textMuted)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
        }
        .frame(height: rowHeight, alignment: .bottom)
        .frame(maxWidth: .infinity)
    }

    private func actionButton(
        icon: String,
        label: String,
        color: Color,
        action: SwipeAction
    ) -> some View {
        Button {
            onAction(action)
        } label: {
            VStack(spacing: isCompact ? 3 : 4) {
                Image(systemName: icon)
                    .font(.system(size: isCompact ? 18 : 20, weight: .semibold))
                    .foregroundStyle(color)
                    .frame(width: buttonSize, height: buttonSize)
                    .background(color.opacity(0.14), in: Circle())
                    .overlay(Circle().stroke(color.opacity(0.35), lineWidth: 1))

                Text(label)
                    .font(isCompact ? .caption2.weight(.semibold) : .caption.weight(.semibold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(PressScaleButtonStyle())
    }
}

private struct PressScaleButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.92 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.6), value: configuration.isPressed)
    }
}
