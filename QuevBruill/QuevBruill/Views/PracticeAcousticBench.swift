import Accelerate
import AVFoundation
import CoreMedia
import CoreVideo
import SwiftUI
import UIKit

@MainActor
final class ChordStandCameraProbe: NSObject, ObservableObject, AVCaptureVideoDataOutputSampleBufferDelegate {
    @Published var isActive = false
    @Published var standLuminance: Int = 0
    @Published var standNote = "Tap Start Stand View to frame sheet music or fretboard posture."

    let captureSession = AVCaptureSession()
    private let videoFeed = AVCaptureVideoDataOutput()
    private let workerQueue = DispatchQueue(label: "quevbruill.stand.cam")
    private var pipelineReady = false

    func toggle() {
        if isActive {
            stop()
            return
        }
        let permission = AVCaptureDevice.authorizationStatus(for: .video)
        if permission == .authorized {
            launchCapture()
        } else if permission == .notDetermined {
            AVCaptureDevice.requestAccess(for: .video) { granted in
                Task { @MainActor [weak self] in
                    guard let probe = self else { return }
                    if granted {
                        probe.launchCapture()
                    } else {
                        probe.standNote = "Camera permission is off; stand framing stays idle."
                    }
                }
            }
        } else {
            standNote = "Allow camera access in Settings for live music-stand framing."
        }
    }

    func stop() {
        workerQueue.async { [weak self] in
            self?.captureSession.stopRunning()
        }
        isActive = false
    }

    private func launchCapture() {
        guard let rearCam = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back) else {
            standNote = "Camera sensor is unavailable on this simulator."
            return
        }
        configurePipelineIfNeeded(camera: rearCam)
        workerQueue.async { [weak self] in
            self?.captureSession.startRunning()
        }
        isActive = true
        standNote = "Check page lighting across your written chart."
    }

    private func configurePipelineIfNeeded(camera: AVCaptureDevice) {
        guard !pipelineReady else { return }
        captureSession.beginConfiguration()
        captureSession.sessionPreset = .medium
        if let camInput = try? AVCaptureDeviceInput(device: camera), captureSession.canAddInput(camInput) {
            captureSession.addInput(camInput)
        }
        videoFeed.videoSettings = [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_420YpCbCr8BiPlanarFullRange,
        ]
        videoFeed.setSampleBufferDelegate(self, queue: workerQueue)
        if captureSession.canAddOutput(videoFeed) {
            captureSession.addOutput(videoFeed)
        }
        captureSession.commitConfiguration()
        pipelineReady = true
    }

    nonisolated func captureOutput(
        _ output: AVCaptureOutput,
        didOutput sampleBuffer: CMSampleBuffer,
        from connection: AVCaptureConnection
    ) {
        guard let lumaBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        let brightnessPct = Self.measureFrameLuminance(lumaBuffer)
        Task { @MainActor [weak self] in
            self?.standLuminance = brightnessPct
        }
    }

    private nonisolated static func measureFrameLuminance(_ pixelBuf: CVImageBuffer) -> Int {
        CVPixelBufferLockBaseAddress(pixelBuf, .readOnly)
        defer { CVPixelBufferUnlockBaseAddress(pixelBuf, .readOnly) }
        guard let planePtr = CVPixelBufferGetBaseAddressOfPlane(pixelBuf, 0)?.assumingMemoryBound(to: UInt8.self) else {
            return 0
        }
        let planeW = CVPixelBufferGetWidthOfPlane(pixelBuf, 0)
        let planeH = CVPixelBufferGetHeightOfPlane(pixelBuf, 0)
        let strideBytes = CVPixelBufferGetBytesPerRowOfPlane(pixelBuf, 0)
        let stepY = max(1, planeH / 14)
        let stepX = max(1, planeW / 14)

        var accum = 0
        var samples = 0
        var rowIdx = 0
        while rowIdx < planeH {
            var colIdx = 0
            let rowOffset = rowIdx * strideBytes
            while colIdx < planeW {
                accum += Int(planePtr[rowOffset + colIdx])
                samples += 1
                colIdx += stepX
            }
            rowIdx += stepY
        }
        guard samples > 0 else { return 0 }
        let ratio = (Double(accum) / Double(samples)) / 255.0
        return min(100, max(0, Int(ratio * 100.0)))
    }
}

@MainActor
final class ChordPulseAudioProbe: ObservableObject {
    @Published var isListening = false
    @Published var liveDb: Float = -60
    @Published var pulseNote = "Tap Start Acoustic Monitor to check instrument balance."

    private var audioGraph: AVAudioEngine?

    func toggle() {
        if isListening {
            stop()
            return
        }
        AVAudioSession.sharedInstance().requestRecordPermission { granted in
            Task { @MainActor [weak self] in
                guard let meter = self else { return }
                if granted {
                    meter.activateAudioTap()
                } else {
                    meter.pulseNote = "Microphone permission is off; acoustic monitor paused."
                }
            }
        }
    }

    func stop() {
        if let activeGraph = audioGraph {
            activeGraph.inputNode.removeTap(onBus: 0)
            activeGraph.stop()
        }
        audioGraph = nil
        isListening = false
    }

    private func activateAudioTap() {
        do {
            let sharedAudio = AVAudioSession.sharedInstance()
            try sharedAudio.setCategory(.playAndRecord, mode: .measurement, options: [.mixWithOthers])
            try sharedAudio.setActive(true)

            let graph = AVAudioEngine()
            let micNode = graph.inputNode
            let streamFmt = micNode.outputFormat(forBus: 0)
            if streamFmt.channelCount == 0 {
                pulseNote = "Microphone input is unavailable on this simulator."
                return
            }
            micNode.installTap(onBus: 0, bufferSize: 1024, format: streamFmt) { [weak self] pcmFrame, _ in
                guard let clampedDb = Self.computeDecibels(from: pcmFrame) else { return }
                Task { @MainActor [weak self] in
                    self?.liveDb = clampedDb
                }
            }
            try graph.start()
            audioGraph = graph
            isListening = true
            pulseNote = "Monitoring acoustic practice level in dBFS."
        } catch {
            pulseNote = "Acoustic monitor unavailable: " + error.localizedDescription
        }
    }

    private nonisolated static func computeDecibels(from pcmFrame: AVAudioPCMBuffer) -> Float? {
        guard let channels = pcmFrame.floatChannelData else { return nil }
        var levelRms: Float = 0
        vDSP_rmsqv(channels[0], 1, &levelRms, vDSP_Length(pcmFrame.frameLength))
        let rawDb = 20.0 * log10(max(levelRms, 1e-6))
        return max(-60, min(0, rawDb))
    }
}

private struct ChordStandPreview: UIViewRepresentable {
    let captureSession: AVCaptureSession

    final class QBStandLayerHost: UIView {
        override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }
        var videoLayer: AVCaptureVideoPreviewLayer { layer as! AVCaptureVideoPreviewLayer }
    }

    func makeUIView(context: Context) -> QBStandLayerHost {
        let hostView = QBStandLayerHost()
        hostView.videoLayer.session = captureSession
        hostView.videoLayer.videoGravity = .resizeAspectFill
        return hostView
    }

    func updateUIView(_ uiView: QBStandLayerHost, context: Context) {
        uiView.videoLayer.session = captureSession
    }
}

struct PracticeAcousticSection: View {
    @StateObject private var standCam = ChordStandCameraProbe()
    @StateObject private var roomMeter = ChordPulseAudioProbe()

    var body: some View {
        QBSoftCard {
            VStack(alignment: .leading, spacing: 10) {
                Text("Stand Lighting & Acoustic Monitor")
                    .font(.headline)
                    .foregroundColor(QBPalette.ink)
                ZStack {
                    ChordStandPreview(captureSession: standCam.captureSession)
                        .frame(height: 160)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(QBPalette.accent, lineWidth: 2)
                        .frame(width: 120, height: 80)
                }
                Text("Stand lighting: \(standCam.standLuminance)% · \(standCam.standNote)")
                    .font(.caption)
                    .foregroundColor(QBPalette.inkSecondary)
                QBQuietButton(title: standCam.isActive ? "Stop Stand View" : "Start Stand View") {
                    standCam.toggle()
                }
                Divider()
                Text(String(format: "Live signal: %.1f dBFS", roomMeter.liveDb))
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(QBPalette.accent)
                Text(roomMeter.pulseNote)
                    .font(.caption)
                    .foregroundColor(QBPalette.inkSecondary)
                QBSoftButton(title: roomMeter.isListening ? "Stop Acoustic Monitor" : "Start Acoustic Monitor") {
                    roomMeter.toggle()
                }
            }
        }
        .onDisappear {
            standCam.stop()
            roomMeter.stop()
        }
    }
}
