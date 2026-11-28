import PencilKit
import UIKit
import Vision

enum HandwritingRecognitionError: LocalizedError {
    case emptyDrawing
    case imageCreationFailed
    case noTextFound

    var errorDescription: String? {
        switch self {
        case .emptyDrawing: "먼저 Apple Pencil로 내용을 적어 주세요."
        case .imageCreationFailed: "필기 이미지를 만들지 못했어요."
        case .noTextFound: "글씨를 인식하지 못했어요. 조금 더 크게 다시 적어 보세요."
        }
    }
}

enum HandwritingRecognizer {
    static func recognize(drawing: PKDrawing) async throws -> String {
        guard !drawing.strokes.isEmpty else {
            throw HandwritingRecognitionError.emptyDrawing
        }

        let cgImage = await MainActor.run { makeImage(from: drawing) }
        guard let cgImage else {
            throw HandwritingRecognitionError.imageCreationFailed
        }

        return try await withCheckedThrowingContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                do {
                    let request = VNRecognizeTextRequest()
                    request.recognitionLevel = .accurate
                    request.usesLanguageCorrection = true
                    request.automaticallyDetectsLanguage = true

                    let preferredLanguages = ["ko-KR", "en-US"]
                    let supportedLanguages = try request.supportedRecognitionLanguages()
                    let availableLanguages = preferredLanguages.filter(supportedLanguages.contains)
                    if !availableLanguages.isEmpty {
                        request.recognitionLanguages = availableLanguages
                    }

                    let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
                    try handler.perform([request])

                    let observations = request.results ?? []
                    let ordered = observations.sorted { left, right in
                        let rowDistance = abs(left.boundingBox.midY - right.boundingBox.midY)
                        if rowDistance > 0.025 {
                            return left.boundingBox.midY > right.boundingBox.midY
                        }
                        return left.boundingBox.minX < right.boundingBox.minX
                    }
                    let text = ordered
                        .compactMap { $0.topCandidates(1).first?.string }
                        .joined(separator: "\n")
                        .trimmingCharacters(in: .whitespacesAndNewlines)

                    guard !text.isEmpty else {
                        throw HandwritingRecognitionError.noTextFound
                    }
                    continuation.resume(returning: text)
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }

    @MainActor
    private static func makeImage(from drawing: PKDrawing) -> CGImage? {
        let paddedBounds = drawing.bounds.insetBy(dx: -24, dy: -24)
        let inkImage = drawing.image(from: paddedBounds, scale: 3)
        let renderer = UIGraphicsImageRenderer(size: inkImage.size)
        let flattenedImage = renderer.image { renderContext in
            UIColor.white.setFill()
            renderContext.fill(CGRect(origin: .zero, size: inkImage.size))
            inkImage.draw(at: .zero)
        }
        return flattenedImage.cgImage
    }
}
