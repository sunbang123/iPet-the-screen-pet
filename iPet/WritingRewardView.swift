import PencilKit
import SwiftUI

struct WritingRewardView: View {
    @EnvironmentObject private var pet: PetStore
    @State private var drawing = PKDrawing()
    @State private var strokeCount = 0
    @State private var rewardMessage = "세 획 이상 필기하면 간식을 얻을 수 있어요."

    var body: some View {
        NavigationStack {
            VStack(spacing: 14) {
                HStack {
                    Label("간식 포인트 \(pet.writingPoints)", systemImage: "carrot.fill")
                        .font(.headline)
                    Spacer()
                    Button("지우기") {
                        drawing = PKDrawing()
                        strokeCount = 0
                        rewardMessage = "새 메모를 시작했어요."
                    }
                }

                PencilCanvas(drawing: $drawing) { count in
                    strokeCount = count
                }
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .stroke(.orange.opacity(0.25), lineWidth: 2)
                }

                HStack {
                    Text(rewardMessage)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Button {
                        let reward = pet.rewardWriting(strokeCount: strokeCount)
                        rewardMessage = "+\(reward) 간식 포인트를 받았어요!"
                        drawing = PKDrawing()
                        strokeCount = 0
                    } label: {
                        Label("필기 완료", systemImage: "pencil.and.scribble")
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.orange)
                    .disabled(strokeCount < 3)
                }
            }
            .padding()
            .navigationTitle("펫 메모")
        }
    }
}
private struct PencilCanvas: UIViewRepresentable {
    @Binding var drawing: PKDrawing
    var onStrokeCountChanged: (Int) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(parent: self)
    }

    func makeUIView(context: Context) -> PKCanvasView {
        let canvas = PKCanvasView()
        canvas.delegate = context.coordinator
        canvas.drawing = drawing
        canvas.drawingPolicy = .anyInput
        canvas.tool = PKInkingTool(.pen, color: .label, width: 4)
        canvas.backgroundColor = .secondarySystemBackground
        canvas.isOpaque = true
        return canvas
    }

    func updateUIView(_ canvas: PKCanvasView, context: Context) {
        if canvas.drawing != drawing {
            canvas.drawing = drawing
        }
    }

    final class Coordinator: NSObject, PKCanvasViewDelegate {
        var parent: PencilCanvas

        init(parent: PencilCanvas) {
            self.parent = parent
        }

        func canvasViewDrawingDidChange(_ canvasView: PKCanvasView) {
            parent.drawing = canvasView.drawing
            parent.onStrokeCountChanged(canvasView.drawing.strokes.count)
        }
    }
}
