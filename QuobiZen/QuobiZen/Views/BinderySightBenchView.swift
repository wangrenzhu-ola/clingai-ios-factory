import Accelerate
import AVFoundation
import CoreMedia
import CoreVideo
import SwiftUI
import UIKit

@MainActor
final class BinderySquareCameraProbe: NSObject, ObservableObject, AVCaptureVideoDataOutputSampleBufferDelegate {
    @Published var isRunning = false
    @Published var sheetBrightnessPct: Int = 0
    @Published var benchNote: String = "Tap Start Board Reticle to align millboard corners."

    let session = AVCaptureSession()
    private let videoOutput = AVCaptureVideoDataOutput()
    private let frameQueue = DispatchQueue(label: "quobizen.bindery.square.camera")
    private var isSetup = false

    func toggle() {
        if isRunning {
            stop()
            return
        }
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            activateCapture()
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { ok in
                Task { @MainActor in
                    if ok { self.activateCapture() }
                    else { self.benchNote = "Camera permission is off; board reticle stays paused." }
                }
            }
        default:
            benchNote = "Enable camera access in iOS Settings for live folio framing."
        }
    }

    func stop() {
        frameQueue.async { [weak self] in
            self?.session.stopRunning()
        }
        isRunning = false
    }

    private func activateCapture() {
        guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back) else {
            benchNote = "Live camera sensor is unavailable on this simulator."
            return
        }
        if !isSetup {
            session.beginConfiguration()
            session.sessionPreset = .medium
            if let input = try? AVCaptureDeviceInput(device: device), session.canAddInput(input) {
                session.addInput(input)
            }
            videoOutput.videoSettings = [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_420YpCbCr8BiPlanarFullRange]
            videoOutput.setSampleBufferDelegate(self, queue: frameQueue)
            if session.canAddOutput(videoOutput) {
                session.addOutput(videoOutput)
            }
            session.commitConfiguration()
            isSetup = true
        }
        frameQueue.async { [weak self] in
            self?.session.startRunning()
        }
        isRunning = true
        benchNote = "Align spine headcap and board square inside the grid."
    }

    nonisolated func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) {
        guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        CVPixelBufferLockBaseAddress(pixelBuffer, .readOnly)
        defer { CVPixelBufferUnlockBaseAddress(pixelBuffer, .readOnly) }
        guard let ptr = CVPixelBufferGetBaseAddressOfPlane(pixelBuffer, 0)?.assumingMemoryBound(to: UInt8.self) else { return }
        let width = CVPixelBufferGetWidthOfPlane(pixelBuffer, 0)
        let height = CVPixelBufferGetHeightOfPlane(pixelBuffer, 0)
        let rowBytes = CVPixelBufferGetBytesPerRowOfPlane(pixelBuffer, 0)
        var acc = 0
        var count = 0
        for y in stride(from: 0, to: height, by: max(1, height / 14)) {
            for x in stride(from: 0, to: width, by: max(1, width / 14)) {
                acc += Int(ptr[y * rowBytes + x])
                count += 1
            }
        }
        let pct = count > 0 ? min(100, max(0, Int((Double(acc) / Double(count) / 255.0) * 100.0))) : 0
        Task { @MainActor [weak self] in
            self?.sheetBrightnessPct = pct
        }
    }
}

@MainActor
final class BinderyFoldSoundProbe: ObservableObject {
    @Published var isListening = false
    @Published var crispnessDb: Float = -60
    @Published var foldNote: String = "Tap Start Acoustic Check while bone-folding signatures."

    private var engine: AVAudioEngine?

    func toggle() {
        if isListening {
            stop()
            return
        }
        AVAudioSession.sharedInstance().requestRecordPermission { ok in
            Task { @MainActor in
                if ok { self.startMeter() }
                else { self.foldNote = "Microphone permission is off; fold meter stays paused." }
            }
        }
    }

    func stop() {
        engine?.inputNode.removeTap(onBus: 0)
        engine?.stop()
        engine = nil
        isListening = false
    }

    private func startMeter() {
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playAndRecord, mode: .measurement, options: [.mixWithOthers])
            try session.setActive(true)
            let eng = AVAudioEngine()
            let input = eng.inputNode
            let fmt = input.outputFormat(forBus: 0)
            guard fmt.channelCount > 0 else {
                foldNote = "Microphone input is unavailable on this simulator."
                return
            }
            input.installTap(onBus: 0, bufferSize: 1024, format: fmt) { [weak self] buf, _ in
                guard let ch = buf.floatChannelData else { return }
                var rms: Float = 0
                vDSP_rmsqv(ch[0], 1, &rms, vDSP_Length(buf.frameLength))
                let db = 20.0 * log10(max(rms, 1e-6))
                Task { @MainActor [weak self] in
                    self?.crispnessDb = max(-60, min(0, db))
                }
            }
            try eng.start()
            engine = eng
            isListening = true
            foldNote = "Listening for signature bone-fold and press snap levels."
        } catch {
            foldNote = "Audio check unavailable: \(error.localizedDescription)"
        }
    }
}

private struct BinderyCameraPreview: UIViewRepresentable {
    let session: AVCaptureSession

    final class HostView: UIView {
        override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }
        var previewLayer: AVCaptureVideoPreviewLayer { layer as! AVCaptureVideoPreviewLayer }
    }

    func makeUIView(context: Context) -> HostView {
        let v = HostView()
        v.previewLayer.session = session
        v.previewLayer.videoGravity = .resizeAspectFill
        return v
    }

    func updateUIView(_ uiView: HostView, context: Context) {
        uiView.previewLayer.session = session
    }
}

struct BinderySightBenchView: View {
    @StateObject private var camProbe = BinderySquareCameraProbe()
    @StateObject private var soundProbe = BinderyFoldSoundProbe()

    var body: some View {
        PageScaffold(title: "Sight & Fold Bench", showsBack: true) {
            SoftCard {
                Text("Board Square Reticle")
                    .font(.headline)
                    .foregroundColor(AppTheme.ink)
                ZStack {
                    BinderyCameraPreview(session: camProbe.session)
                        .frame(height: 180)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(AppTheme.accent, lineWidth: 2)
                        .frame(width: 140, height: 100)
                }
                Text("Paper luminance: \(camProbe.sheetBrightnessPct)% · \(camProbe.benchNote)")
                    .font(.caption)
                    .foregroundColor(AppTheme.ink.opacity(0.74))
                SoftButton(title: camProbe.isRunning ? "Stop Board Reticle" : "Start Board Reticle") {
                    camProbe.toggle()
                }
            }

            SoftCard {
                Text("Fold & Spine Acoustic Check")
                    .font(.headline)
                    .foregroundColor(AppTheme.ink)
                Text(String(format: "Amplitude: %.1f dBFS", soundProbe.crispnessDb))
                    .font(.title3.bold())
                    .foregroundColor(AppTheme.accent)
                Text(soundProbe.foldNote)
                    .font(.caption)
                    .foregroundColor(AppTheme.ink.opacity(0.74))
                SoftButton(title: soundProbe.isListening ? "Stop Acoustic Check" : "Start Acoustic Check") {
                    soundProbe.toggle()
                }
            }
        }
        .onDisappear {
            camProbe.stop()
            soundProbe.stop()
        }
    }
}
