import PencilKit
import SwiftUI

struct WritingRewardView: View {
    @EnvironmentObject private var pet: PetStore
    @State private var drawing = PKDrawing()
    @State private var strokeCount = 0
    @State private var recognizedText = ""
    @State private var isRecognizing = false
    @State private var statusMessage = "세 획 이상 필기하면 글씨를 인식할 수 있어요."
    @State private var notePendingDeletion: DailyNote?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    HStack {
                        Label("간식 포인트 \(pet.writingPoints)", systemImage: "carrot.fill")
                            .font(.headline)
                        Spacer()
                        Button("지우기") {
                            drawing = PKDrawing()
                            strokeCount = 0
                            recognizedText = ""
                            statusMessage = "새 메모를 시작했어요."
                        }
                    }

                    PencilCanvas(drawing: $drawing) { count in
                        strokeCount = count
                    }
                    .frame(minHeight: 360)
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .stroke(.orange.opacity(0.25), lineWidth: 2)
                    }

                    HStack {
                        Text(statusMessage)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        Spacer()
                        Button(action: recognizeHandwriting) {
                            if isRecognizing {
                                ProgressView()
                            } else {
                                Label("글씨 인식", systemImage: "text.viewfinder")
                            }
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(.orange)
                        .disabled(strokeCount < 3 || isRecognizing)
                    }

                    if !recognizedText.isEmpty {
                        recognizedTextEditor
                    }

                    if !pet.notes.isEmpty {
                        savedNotes
                    }
                }
                .padding()
                .frame(maxWidth: 760)
                .frame(maxWidth: .infinity)
            }
            .navigationTitle("펫 메모")
            .alert("메모를 삭제할까요?", isPresented: deleteAlertIsPresented) {
                Button("취소", role: .cancel) {
                    notePendingDeletion = nil
                }
                Button("삭제", role: .destructive) {
                    deletePendingNote()
                }
            } message: {
                Text(notePendingDeletion?.text ?? "")
            }
        }
    }

    private var recognizedTextEditor: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("인식된 오늘의 필기", systemImage: "character.cursor.ibeam")
                .font(.headline)

            TextEditor(text: $recognizedText)
                .font(.body)
                .frame(minHeight: 100)
                .padding(8)
                .background(.background, in: RoundedRectangle(cornerRadius: 12))

            Text("인식이 틀린 부분은 직접 고친 뒤 저장할 수 있어요.")
                .font(.caption)
                .foregroundStyle(.secondary)

            Button(action: saveRecognizedNote) {
                Label("오늘의 기록으로 저장", systemImage: "checkmark.circle.fill")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .tint(.red)
            .disabled(recognizedText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        }
        .padding()
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private var savedNotes: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("저장한 기록", systemImage: "calendar")
                .font(.headline)

            ForEach(pet.notes) { note in
                HStack(alignment: .top, spacing: 12) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(note.text)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        Text(note.createdAt, format: .dateTime.month().day().hour().minute())
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    Button(role: .destructive) {
                        notePendingDeletion = note
                    } label: {
                        Image(systemName: "trash")
                            .frame(width: 32, height: 32)
                    }
                    .buttonStyle(.borderless)
                    .accessibilityLabel("메모 삭제")
                }
                .padding(12)
                .background(.background.opacity(0.75), in: RoundedRectangle(cornerRadius: 12))
            }
        }
        .padding()
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private func recognizeHandwriting() {
        let currentDrawing = drawing
        isRecognizing = true
        statusMessage = "기기에서 필기를 읽는 중이에요…"

        Task {
            do {
                recognizedText = try await HandwritingRecognizer.recognize(drawing: currentDrawing)
                statusMessage = "인식 결과를 확인하고 저장해 주세요."
            } catch {
                statusMessage = error.localizedDescription
            }
            isRecognizing = false
        }
    }

    private func saveRecognizedNote() {
        let trimmed = recognizedText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        pet.saveTodayNote(trimmed)
        let reward = pet.rewardWriting(strokeCount: strokeCount)
        statusMessage = "오늘의 기록을 저장하고 +\(reward) 간식 포인트를 받았어요!"
        drawing = PKDrawing()
        strokeCount = 0
        recognizedText = ""
    }

    private var deleteAlertIsPresented: Binding<Bool> {
        Binding(
            get: { notePendingDeletion != nil },
            set: { isPresented in
                if !isPresented {
                    notePendingDeletion = nil
                }
            }
        )
    }

    private func deletePendingNote() {
        guard let note = notePendingDeletion else { return }
        pet.deleteNote(id: note.id)
        notePendingDeletion = nil
        statusMessage = "저장한 메모를 삭제했어요."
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
