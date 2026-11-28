import SwiftUI

struct PetCharacterView: View {
    @EnvironmentObject private var pet: PetStore
    @State private var dragOffset: CGSize = .zero
    @State private var isHeld = false

    var body: some View {
        ZStack {
            Ellipse()
                .fill(.black.opacity(0.12))
                .frame(width: 150, height: 28)
                .offset(y: 92)

            VStack(spacing: -22) {
                ZStack {
                    HStack(spacing: 58) {
                        ear.rotationEffect(.degrees(-10))
                        ear.rotationEffect(.degrees(10))
                    }
                    .offset(y: -37)

                    Circle()
                        .fill(Color(red: 1.0, green: 0.72, blue: 0.38))
                        .frame(width: 132, height: 132)

                    HStack(spacing: 30) {
                        eye
                        eye
                    }
                    .offset(y: -4)

                    VStack(spacing: 3) {
                        Circle()
                            .fill(.pink.opacity(0.85))
                            .frame(width: 11, height: 8)
                        Capsule()
                            .fill(.brown.opacity(0.7))
                            .frame(width: 22, height: 4)
                    }
                    .offset(y: 25)
                }

                RoundedRectangle(cornerRadius: 48, style: .continuous)
                    .fill(Color(red: 1.0, green: 0.66, blue: 0.30))
                    .frame(width: 145, height: 118)
                    .overlay(alignment: .bottom) {
                        HStack(spacing: 45) {
                            Capsule().fill(.orange).frame(width: 28, height: 48)
                            Capsule().fill(.orange).frame(width: 28, height: 48)
                        }
                        .offset(y: 17)
                    }
            }
            .scaleEffect(isHeld ? 1.08 : 1)
            .rotationEffect(.degrees(Double(dragOffset.width / 24)))
        }
        .frame(width: 240, height: 280)
        .contentShape(Rectangle())
        .offset(dragOffset)
        .gesture(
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
        )
        .animation(.spring(response: 0.25, dampingFraction: 0.7), value: isHeld)
        .accessibilityLabel("화면 펫")
        .accessibilityHint("쓰다듬거나 잡아당겨서 교감합니다")
    }

    private var eye: some View {
        Capsule()
            .fill(.brown.opacity(0.85))
            .frame(width: 9, height: isHeld ? 5 : 18)
    }

    private var ear: some View {
        Triangle()
            .fill(Color(red: 0.96, green: 0.58, blue: 0.25))
            .frame(width: 48, height: 62)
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
