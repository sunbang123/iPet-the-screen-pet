import SwiftUI

struct PetCharacterView: View {
    @EnvironmentObject private var pet: PetStore
    @State private var dragOffset: CGSize = .zero
    @State private var isHeld = false

    var body: some View {
        VStack(spacing: 2) {
            speechBubble
                .frame(maxWidth: 290)

            ParrotPixelView(expression: pet.reaction)
                .frame(width: 240, height: 240)
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .stroke(.white.opacity(0.75), lineWidth: 3)
                }
                .scaleEffect(isHeld ? 1.06 : 1)
                .rotationEffect(.degrees(Double(dragOffset.width / 28)))
                .offset(dragOffset)
                .contentShape(Rectangle())
                .gesture(interactionGesture)
                .animation(.spring(response: 0.25, dampingFraction: 0.7), value: isHeld)
                .accessibilityHint("쓰다듬거나 잡아당겨서 교감합니다")
        }
        .frame(width: 310, height: 370)
    }

    private var speechBubble: some View {
        VStack(spacing: 0) {
            Text(pet.speechText)
                .font(.callout.weight(.semibold))
                .foregroundStyle(Color.black.opacity(0.84))
                .multilineTextAlignment(.center)
                .lineLimit(4)
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .background(
                    Color.white.opacity(0.94),
                    in: RoundedRectangle(cornerRadius: 18, style: .continuous)
                )
                .overlay {
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .stroke(.orange.opacity(0.35), lineWidth: 2)
                }
                .shadow(color: .black.opacity(0.09), radius: 8, y: 4)

            Triangle()
                .fill(Color.white.opacity(0.94))
                .frame(width: 22, height: 12)
                .rotationEffect(.degrees(180))
                .offset(y: -1)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("앵무새가 말합니다. \(pet.speechText)")
    }

    private var interactionGesture: some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { value in
                isHeld = true
                dragOffset = CGSize(
                    width: max(-90, min(90, value.translation.width)),
                    height: max(-70, min(70, value.translation.height))
                )
            }
            .onEnded { value in
                let distance = hypot(value.translation.width, value.translation.height)
                if distance < 10 {
                    pet.pet()
                } else {
                    pet.play()
                }
                withAnimation(.spring(response: 0.45, dampingFraction: 0.58)) {
                    dragOffset = .zero
                    isHeld = false
                }
            }
    }

}

private struct Triangle: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.midX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}
