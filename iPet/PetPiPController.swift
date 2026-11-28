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
        videoCallController.view.backgroundColor = .black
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
              let sample = PetFrameRenderer.makeSampleBuffer(frame: frameNumber) else { return }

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

    func makeUIView(context: Context) -> PetSampleBufferView {
        let view = PetSampleBufferView()
        view.onAttachedToWindow = { [weak pictureInPicture] attachedView in
            pictureInPicture?.connect(to: attachedView)
        }
        return view
    }

    func updateUIView(_ uiView: PetSampleBufferView, context: Context) {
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
    static let width = 480
    static let height = 270
    static let framesPerSecond: Int32 = 12

    static func makeSampleBuffer(frame: Int64) -> CMSampleBuffer? {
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

        drawPet(into: pixelBuffer, frame: frame)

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

    private static func drawPet(into pixelBuffer: CVPixelBuffer, frame: Int64) {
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

        let bounce = CGFloat(sin(Double(frame) * 0.24) * 8)
        context.setFillColor(UIColor(red: 0.10, green: 0.12, blue: 0.18, alpha: 1).cgColor)
        context.fill(CGRect(x: 0, y: 0, width: width, height: height))

        context.setFillColor(UIColor.black.withAlphaComponent(0.28).cgColor)
        context.fillEllipse(in: CGRect(x: 144, y: 35, width: 192, height: 28))

        let orange = UIColor(red: 1.0, green: 0.62, blue: 0.24, alpha: 1).cgColor
        let lightOrange = UIColor(red: 1.0, green: 0.74, blue: 0.40, alpha: 1).cgColor
        context.setFillColor(orange)
        context.fillEllipse(in: CGRect(x: 170, y: 50 + bounce, width: 140, height: 116))
        context.setFillColor(lightOrange)
        context.fillEllipse(in: CGRect(x: 153, y: 112 + bounce, width: 174, height: 136))

        context.setFillColor(orange)
        let leftEar = CGMutablePath()
        leftEar.move(to: CGPoint(x: 176, y: 205 + bounce))
        leftEar.addLine(to: CGPoint(x: 188, y: 264 + bounce))
        leftEar.addLine(to: CGPoint(x: 220, y: 228 + bounce))
        leftEar.closeSubpath()
        context.addPath(leftEar)
        context.fillPath()

        let rightEar = CGMutablePath()
        rightEar.move(to: CGPoint(x: 260, y: 228 + bounce))
        rightEar.addLine(to: CGPoint(x: 292, y: 264 + bounce))
        rightEar.addLine(to: CGPoint(x: 304, y: 205 + bounce))
        rightEar.closeSubpath()
        context.addPath(rightEar)
        context.fillPath()

        context.setFillColor(UIColor(red: 0.25, green: 0.16, blue: 0.12, alpha: 1).cgColor)
        let blink = frame % 48 > 43
        let eyeHeight: CGFloat = blink ? 4 : 19
        context.fillEllipse(in: CGRect(x: 200, y: 171 + bounce, width: 11, height: eyeHeight))
        context.fillEllipse(in: CGRect(x: 269, y: 171 + bounce, width: 11, height: eyeHeight))

        context.setFillColor(UIColor.systemPink.cgColor)
        context.fillEllipse(in: CGRect(x: 235, y: 151 + bounce, width: 12, height: 9))
    }
}
