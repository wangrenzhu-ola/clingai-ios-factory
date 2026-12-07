import Accelerate
import AVFoundation
import CoreMedia
import CoreVideo
import SwiftUI
import UIKit

@MainActor
final class KilnGlazeCameraProbe: NSObject, ObservableObject, AVCaptureVideoDataOutputSampleBufferDelegate {
    @Published var isRunning = false
    @Published var luminancePercent: Int = 0
    @Published var statusNote: String = "Tap Start Rim Reticle to check glaze sheen and rim symmetry."

    let session = AVCaptureSession()
    private let videoOutput = AVCaptureVideoDataOutput()
    private let workerQueue = DispatchQueue(label: "pvaunkread.kiln.rim.camera")
    private var configured = false

    func toggle() {
        if isRunning {
            stop()
            return
        }
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            startSession()
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { granted in
                Task { @MainActor in
                    if granted { self.startSession() }
                    else { self.statusNote = "Camera permission is off; rim reticle stays idle." }
                }
            }
        default:
            statusNote = "Enable camera access in iOS Settings to preview live pottery rims."
        }
    }

    func stop() {
        workerQueue.async { [weak self] in
            self?.session.stopRunning()
        }
        isRunning = false
    }

    private func startSession() {
        guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back) else {
            statusNote = "Live camera sensor is unavailable on this simulator."
            return
        }
        if !configured {
            session.beginConfiguration()
            session.sessionPreset = .medium
            if let input = try? AVCaptureDeviceInput(device: device), session.canAddInput(input) {
                session.addInput(input)
            }
            videoOutput.videoSettings = [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_420YpCbCr8BiPlanarFullRange]
            videoOutput.setSampleBufferDelegate(self, queue: workerQueue)
            if session.canAddOutput(videoOutput) {
                session.addOutput(videoOutput)
            }
            session.commitConfiguration()
            configured = true
        }
        workerQueue.async { [weak self] in
            self?.session.startRunning()
        }
        isRunning = true
        statusNote = "Center vessel foot ring inside the crosshair reticle."
    }

    nonisolated func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) {
        guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        CVPixelBufferLockBaseAddress(pixelBuffer, .readOnly)
        defer { CVPixelBufferUnlockBaseAddress(pixelBuffer, .readOnly) }
        guard let base = CVPixelBufferGetBaseAddressOfPlane(pixelBuffer, 0) else { return }
        let width = CVPixelBufferGetWidthOfPlane(pixelBuffer, 0)
        let height = CVPixelBufferGetHeightOfPlane(pixelBuffer, 0)
        let bytesPerRow = CVPixelBufferGetBytesPerRowOfPlane(pixelBuffer, 0)
        let ptr = base.assumingMemoryBound(to: UInt8.self)
        var sum = 0
        var samples = 0
        let stepY = max(1, height / 16)
        let stepX = max(1, width / 16)
        for y in stride(from: 0, to: height, by: stepY) {
            for x in stride(from: 0, to: width, by: stepX) {
                sum += Int(ptr[y * bytesPerRow + x])
                samples += 1
            }
        }
        let pct = samples > 0 ? min(100, max(0, Int((Double(sum) / Double(samples) / 255.0) * 100.0))) : 0
        Task { @MainActor [weak self] in
            self?.luminancePercent = pct
        }
    }
}

@MainActor
final class KilnPingResonanceProbe: ObservableObject {
    @Published var isListening = false
    @Published var peakDecibels: Float = -60
    @Published var resonanceNote: String = "Tap Start Ping Meter and lightly tap a fired rim."

    private var audioEngine: AVAudioEngine?

    func toggle() {
        if isListening {
            stop()
            return
        }
        AVAudioSession.sharedInstance().requestRecordPermission { granted in
            Task { @MainActor in
                if granted { self.beginMeter() }
                else { self.resonanceNote = "Microphone access is off; acoustic ring test is paused." }
            }
        }
    }

    func stop() {
        audioEngine?.inputNode.removeTap(onBus: 0)
        audioEngine?.stop()
        audioEngine = nil
        isListening = false
    }

    private func beginMeter() {
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playAndRecord, mode: .measurement, options: [.mixWithOthers])
            try session.setActive(true)
            let engine = AVAudioEngine()
            let input = engine.inputNode
            let format = input.outputFormat(forBus: 0)
            guard format.channelCount > 0 else {
                resonanceNote = "Microphone input is unavailable on this simulator."
                return
            }
            input.installTap(onBus: 0, bufferSize: 1024, format: format) { [weak self] buffer, _ in
                guard let channelData = buffer.floatChannelData else { return }
                let count = vDSP_Length(buffer.frameLength)
                var rms: Float = 0
                vDSP_rmsqv(channelData[0], 1, &rms, count)
                let db = 20.0 * log10(max(rms, 1e-6))
                Task { @MainActor [weak self] in
                    self?.peakDecibels = max(-60, min(0, db))
                }
            }
            try engine.start()
            audioEngine = engine
            isListening = true
            resonanceNote = "Listening for vessel ring resonance (clear chime > -24 dBFS)."
        } catch {
            resonanceNote = "Acoustic meter unavailable: \(error.localizedDescription)"
        }
    }
}

private struct KilnPreviewLayerView: UIViewRepresentable {
    let session: AVCaptureSession

    final class PreviewContainer: UIView {
        override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }
        var previewLayer: AVCaptureVideoPreviewLayer { layer as! AVCaptureVideoPreviewLayer }
    }

    func makeUIView(context: Context) -> PreviewContainer {
        let view = PreviewContainer()
        view.previewLayer.session = session
        view.previewLayer.videoGravity = .resizeAspectFill
        return view
    }

    func updateUIView(_ uiView: PreviewContainer, context: Context) {
        uiView.previewLayer.session = session
    }
}

struct KilnInspectionView: View {
    @StateObject private var cameraProbe = KilnGlazeCameraProbe()
    @StateObject private var pingProbe = KilnPingResonanceProbe()

    var body: some View {
        PageScaffold(
            eyebrow: "Kiln Bench",
            title: "Rim & Ping Check",
            subtitle: "Inspect glaze lighting inside the rim reticle and check stoneware ring resonance on device.",
            showsBack: true
        ) {
            SoftCard {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Glaze & Rim Reticle")
                        .font(.headline)
                        .foregroundColor(AppColor.ink)
                    ZStack {
                        KilnPreviewLayerView(session: cameraProbe.session)
                            .frame(height: 180)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        Circle()
                            .stroke(AppColor.accent, lineWidth: 2)
                            .frame(width: 96, height: 96)
                    }
                    Text("Surface luminance: \(cameraProbe.luminancePercent)% · \(cameraProbe.statusNote)")
                        .font(.caption)
                        .foregroundColor(AppColor.inkSecondary)
                    SoftButton(title: cameraProbe.isRunning ? "Stop Rim Reticle" : "Start Rim Reticle") {
                        cameraProbe.toggle()
                    }
                }
            }

            SoftCard {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Fired Resonance Ping")
                        .font(.headline)
                        .foregroundColor(AppColor.ink)
                    Text(String(format: "Live dBFS: %.1f dB", pingProbe.peakDecibels))
                        .font(.title3.bold())
                        .foregroundColor(pingProbe.peakDecibels > -24 ? AppColor.accent : AppColor.ink)
                    Text(pingProbe.resonanceNote)
                        .font(.caption)
                        .foregroundColor(AppColor.inkSecondary)
                    SoftButton(title: pingProbe.isListening ? "Stop Ping Meter" : "Start Ping Meter") {
                        pingProbe.toggle()
                    }
                }
            }
        }
        .onDisappear {
            cameraProbe.stop()
            pingProbe.stop()
        }
    }
}
