import AVFoundation
import AVKit
import CoreMedia
import SwiftUI
import UIKit

final class PetPiPController: NSObject, ObservableObject {
    @Published private(set) var isActive = false
    @Published private(set) var isReady = false
    @Published private(set) var statusMessage = "PiP 화면을 준비하는 중이에요."

    private weak var inlineView: PetSampleBufferView?
    private var pictureInPictureView: PetSampleBufferView?
    private var videoCallViewController: AVPictureInPictureVideoCallViewController?
    private var controller: AVPictureInPictureController?
    private var possibleObservation: NSKeyValueObservation?
    private var frameTimer: Timer?
    private var frameNumber: Int64 = 0
    private var expression: ParrotExpression = .idle
    private var speechText = "오늘 메모를 들려줘!"

    override init() {
        super.init()
        statusMessage = AVPictureInPictureController.isPictureInPictureSupported()
            ? "펫 미리보기가 나타나면 PiP를 시작할 수 있어요."
            : "이 기기에서는 PiP를 사용할 수 없어요."
    }

    deinit {
        frameTimer?.invalidate()
    }

    func connect(to view: PetSampleBufferView) {
        guard view.window != nil, inlineView !== view else { return }
        inlineView = view
        view.sampleBufferLayer.videoGravity = .resizeAspect

        let pipView = PetSampleBufferView()
        pipView.translatesAutoresizingMaskIntoConstraints = false
        pipView.sampleBufferLayer.videoGravity = .resizeAspect

        let videoCallController = AVPictureInPictureVideoCallViewController()
        videoCallController.preferredContentSize = CGSize(
            width: CGFloat(PetFrameRenderer.width),
            height: CGFloat(PetFrameRenderer.height)
        )
        videoCallController.view.backgroundColor = ParrotPixelArt.skyColor
        videoCallController.view.addSubview(pipView)
        NSLayoutConstraint.activate([
            pipView.leadingAnchor.constraint(equalTo: videoCallController.view.leadingAnchor),
            pipView.trailingAnchor.constraint(equalTo: videoCallController.view.trailingAnchor),
            pipView.topAnchor.constraint(equalTo: videoCallController.view.topAnchor),
            pipView.bottomAnchor.constraint(equalTo: videoCallController.view.bottomAnchor)
        ])

        let source = AVPictureInPictureController.ContentSource(
            activeVideoCallSourceView: view,
            contentViewController: videoCallController
        )
        let pictureInPicture = AVPictureInPictureController(contentSource: source)
        pictureInPicture.delegate = self
        pictureInPicture.canStartPictureInPictureAutomaticallyFromInline = false
        pictureInPictureView = pipView
        videoCallViewController = videoCallController
        controller = pictureInPicture

        possibleObservation = pictureInPicture.observe(
            \.isPictureInPicturePossible,
            options: [.initial, .new]
        ) { [weak self] observedController, _ in
            DispatchQueue.main.async {
                guard let self else { return }
                self.isReady = observedController.isPictureInPicturePossible
                self.statusMessage = self.isReady
                    ? "PiP를 시작하면 다른 앱 위에 펫이 표시돼요."
                    : "펫 영상 레이어를 준비하는 중이에요."
            }
        }

        configureAudioSession()
        startFrames()
    }

    func start() {
        guard let controller else { return }
        guard controller.isPictureInPicturePossible else {
            statusMessage = "잠시 기다린 뒤 다시 눌러 주세요. PiP가 아직 준비되지 않았어요."
            return
        }
        controller.startPictureInPicture()
    }

    func stop() {
        controller?.stopPictureInPicture()
    }

    func setPresentation(expression: ParrotExpression, speechText: String) {
        self.expression = expression
        self.speechText = speechText
    }

    private func configureAudioSession() {
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .moviePlayback)
            try session.setActive(true)
        } catch {
            statusMessage = "오디오 세션 준비 실패: \(error.localizedDescription)"
        }
    }

    private func startFrames() {
        frameTimer?.invalidate()
        frameTimer = Timer.scheduledTimer(withTimeInterval: 1.0 / 12.0, repeats: true) { [weak self] _ in
            self?.enqueueNextFrame()
        }
        frameTimer?.tolerance = 0.01
        enqueueNextFrame()
    }

    private func enqueueNextFrame() {
        let layers = [
            inlineView?.sampleBufferLayer,
            pictureInPictureView?.sampleBufferLayer
        ].compactMap { $0 }
        guard !layers.isEmpty,
              let sample = PetFrameRenderer.makeSampleBuffer(
                frame: frameNumber,
                expression: expression,
                speechText: speechText
              ) else { return }

        var didEnqueue = false
        for layer in layers {
            if layer.status == .failed {
                layer.flush()
            }
            if layer.isReadyForMoreMediaData {
                layer.enqueue(sample)
                didEnqueue = true
            }
        }
        if didEnqueue {
            frameNumber += 1
        }
    }
}

extension PetPiPController: AVPictureInPictureControllerDelegate {
    func pictureInPictureControllerWillStartPictureInPicture(_ pictureInPictureController: AVPictureInPictureController) {
        isActive = true
        statusMessage = "PiP 펫이 활동 중이에요."
    }

    func pictureInPictureControllerDidStopPictureInPicture(_ pictureInPictureController: AVPictureInPictureController) {
        isActive = false
        statusMessage = "PiP가 종료됐어요."
    }

    func pictureInPictureController(
        _ pictureInPictureController: AVPictureInPictureController,
        failedToStartPictureInPictureWithError error: Error
    ) {
        isActive = false
        statusMessage = "PiP 시작 실패: \(error.localizedDescription)"
    }

    func pictureInPictureController(
        _ pictureInPictureController: AVPictureInPictureController,
        restoreUserInterfaceForPictureInPictureStopWithCompletionHandler completionHandler: @escaping (Bool) -> Void
    ) {
        completionHandler(true)
    }
}

struct PetPiPSourceView: UIViewRepresentable {
    @ObservedObject var pictureInPicture: PetPiPController
    let expression: ParrotExpression
    let speechText: String

    func makeUIView(context: Context) -> PetSampleBufferView {
        let view = PetSampleBufferView()
        pictureInPicture.setPresentation(expression: expression, speechText: speechText)
        view.onAttachedToWindow = { [weak pictureInPicture] attachedView in
            pictureInPicture?.connect(to: attachedView)
        }
        return view
    }

    func updateUIView(_ uiView: PetSampleBufferView, context: Context) {
        pictureInPicture.setPresentation(expression: expression, speechText: speechText)
        if uiView.window != nil {
            pictureInPicture.connect(to: uiView)
        }
    }
}

final class PetSampleBufferView: UIView {
    var onAttachedToWindow: ((PetSampleBufferView) -> Void)?

    override class var layerClass: AnyClass {
        AVSampleBufferDisplayLayer.self
    }

    var sampleBufferLayer: AVSampleBufferDisplayLayer {
        layer as! AVSampleBufferDisplayLayer
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        if window != nil {
            onAttachedToWindow?(self)
        }
    }
}

enum PetFrameRenderer {
    static let width = 320
    static let height = 320
    static let framesPerSecond: Int32 = 12

    static func makeSampleBuffer(
        frame: Int64,
        expression: ParrotExpression,
        speechText: String
    ) -> CMSampleBuffer? {
        var pixelBuffer: CVPixelBuffer?
        let attributes: [CFString: Any] = [
            kCVPixelBufferCGImageCompatibilityKey: true,
            kCVPixelBufferCGBitmapContextCompatibilityKey: true,
            kCVPixelBufferIOSurfacePropertiesKey: [:]
        ]
        let pixelStatus = CVPixelBufferCreate(
            kCFAllocatorDefault,
            width,
            height,
            kCVPixelFormatType_32BGRA,
            attributes as CFDictionary,
            &pixelBuffer
        )
        guard pixelStatus == kCVReturnSuccess, let pixelBuffer else { return nil }

        drawPet(
            into: pixelBuffer,
            frame: frame,
            expression: expression,
            speechText: speechText
        )

        var formatDescription: CMVideoFormatDescription?
        guard CMVideoFormatDescriptionCreateForImageBuffer(
            allocator: kCFAllocatorDefault,
            imageBuffer: pixelBuffer,
            formatDescriptionOut: &formatDescription
        ) == noErr, let formatDescription else { return nil }

        var timing = CMSampleTimingInfo(
            duration: CMTime(value: 1, timescale: framesPerSecond),
            presentationTimeStamp: CMTime(value: frame, timescale: framesPerSecond),
            decodeTimeStamp: .invalid
        )
        var sampleBuffer: CMSampleBuffer?
        guard CMSampleBufferCreateReadyWithImageBuffer(
            allocator: kCFAllocatorDefault,
            imageBuffer: pixelBuffer,
            formatDescription: formatDescription,
            sampleTiming: &timing,
            sampleBufferOut: &sampleBuffer
        ) == noErr, let sampleBuffer else { return nil }

        if let attachments = CMSampleBufferGetSampleAttachmentsArray(sampleBuffer, createIfNecessary: true) as? [NSMutableDictionary],
           let first = attachments.first {
            first[kCMSampleAttachmentKey_DisplayImmediately] = true
        }
        return sampleBuffer
    }

    private static func drawPet(
        into pixelBuffer: CVPixelBuffer,
        frame: Int64,
        expression: ParrotExpression,
        speechText: String
    ) {
        CVPixelBufferLockBaseAddress(pixelBuffer, [])
        defer { CVPixelBufferUnlockBaseAddress(pixelBuffer, []) }

        guard let baseAddress = CVPixelBufferGetBaseAddress(pixelBuffer),
              let context = CGContext(
                data: baseAddress,
                width: width,
                height: height,
                bitsPerComponent: 8,
                bytesPerRow: CVPixelBufferGetBytesPerRow(pixelBuffer),
                space: CGColorSpaceCreateDeviceRGB(),
                bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue
              ) else { return }

        let canvas = CGRect(x: 0, y: 0, width: width, height: height)
        ParrotPixelArt.drawSky(in: context, rect: canvas)
        drawSpeechBubble(in: context, text: speechText)
        ParrotPixelArt.draw(
            in: context,
            rect: CGRect(x: 38, y: 4, width: 244, height: 226),
            phase: Double(frame) / Double(framesPerSecond),
            expression: expression
        )
    }

    private static func drawSpeechBubble(in context: CGContext, text: String) {
        context.saveGState()
        defer { context.restoreGState() }
        UIGraphicsPushContext(context)
        defer { UIGraphicsPopContext() }

        context.translateBy(x: 0, y: CGFloat(height))
        context.scaleBy(x: 1, y: -1)

        let bubbleRect = CGRect(x: 14, y: 12, width: 292, height: 82)
        UIColor.white.withAlphaComponent(0.94).setFill()
        UIBezierPath(roundedRect: bubbleRect, cornerRadius: 18).fill()

        UIColor.systemOrange.withAlphaComponent(0.35).setStroke()
        let outline = UIBezierPath(roundedRect: bubbleRect, cornerRadius: 18)
        outline.lineWidth = 2
        outline.stroke()

        let tail = UIBezierPath()
        tail.move(to: CGPoint(x: 146, y: bubbleRect.maxY - 1))
        tail.addLine(to: CGPoint(x: 160, y: bubbleRect.maxY + 13))
        tail.addLine(to: CGPoint(x: 174, y: bubbleRect.maxY - 1))
        tail.close()
        UIColor.white.withAlphaComponent(0.94).setFill()
        tail.fill()

        let paragraph = NSMutableParagraphStyle()
        paragraph.alignment = .center
        paragraph.lineBreakMode = .byTruncatingTail
        let attributes: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 15, weight: .semibold),
            .foregroundColor: UIColor.black.withAlphaComponent(0.82),
            .paragraphStyle: paragraph
        ]
        let textRect = bubbleRect.insetBy(dx: 14, dy: 10)
        (text as NSString).draw(
            with: textRect,
            options: [.usesLineFragmentOrigin, .usesFontLeading, .truncatesLastVisibleLine],
            attributes: attributes,
            context: nil
        )
    }
}
