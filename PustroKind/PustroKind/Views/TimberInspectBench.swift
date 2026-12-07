import Accelerate
import AVFoundation
import CoreMedia
import CoreVideo
import SwiftUI
import UIKit

@MainActor
final class TimberEdgeCameraProbe: NSObject, ObservableObject, AVCaptureVideoDataOutputSampleBufferDelegate {
    @Published var isActive = false
    @Published var grainLuminance: Int = 0
    @Published var note = "Tap Start Edge Guide to sight along a board face for bow or twist."

    let session = AVCaptureSession()
    private let output = AVCaptureVideoDataOutput()
    private let q = DispatchQueue(label: "pustrokind.timber.cam")
    private var prepared = false

    func toggle() {
        if isActive {
            stop()
            return
        }
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            start()
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { ok in
                Task { @MainActor in
                    if ok { self.start() }
                    else { self.note = "Camera permission is off; edge guide stays paused." }
                }
            }
        default:
            note = "Enable camera permission in Settings to inspect lumber edges."
        }
    }

    func stop() {
        q.async { [weak self] in self?.session.stopRunning() }
        isActive = false
    }

    private func start() {
        guard let dev = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back) else {
            note = "Camera sensor is unavailable on this simulator."
            return
        }
        if !prepared {
            session.beginConfiguration()
            session.sessionPreset = .medium
            if let inp = try? AVCaptureDeviceInput(device: dev), session.canAddInput(inp) { session.addInput(inp) }
            output.videoSettings = [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_420YpCbCr8BiPlanarFullRange]
            output.setSampleBufferDelegate(self, queue: q)
            if session.canAddOutput(output) { session.addOutput(output) }
            session.commitConfiguration()
            prepared = true
        }
        q.async { [weak self] in self?.session.startRunning() }
        isActive = true
        note = "Sight board edge against the vertical caliper rule."
    }

    nonisolated func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) {
        guard let pb = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        CVPixelBufferLockBaseAddress(pb, .readOnly)
        defer { CVPixelBufferUnlockBaseAddress(pb, .readOnly) }
        guard let ptr = CVPixelBufferGetBaseAddressOfPlane(pb, 0)?.assumingMemoryBound(to: UInt8.self) else { return }
        let w = CVPixelBufferGetWidthOfPlane(pb, 0)
        let h = CVPixelBufferGetHeightOfPlane(pb, 0)
        let row = CVPixelBufferGetBytesPerRowOfPlane(pb, 0)
        var sum = 0
        var n = 0
        for y in stride(from: 0, to: h, by: max(1, h / 14)) {
            for x in stride(from: 0, to: w, by: max(1, w / 14)) {
                sum += Int(ptr[y * row + x])
                n += 1
            }
        }
        let pct = n > 0 ? min(100, max(0, Int((Double(sum) / Double(n) / 255.0) * 100.0))) : 0
        Task { @MainActor [weak self] in self?.grainLuminance = pct }
    }
}

@MainActor
final class TimberKnockAudioProbe: ObservableObject {
    @Published var isListening = false
    @Published var knockDb: Float = -60
    @Published var knockNote = "Tap Start Knock Check and tap board end-grain to listen for hollow checks."

    private var engine: AVAudioEngine?

    func toggle() {
        if isListening {
            stop()
            return
        }
        AVAudioSession.sharedInstance().requestRecordPermission { ok in
            Task { @MainActor in
                if ok { self.begin() }
                else { self.knockNote = "Microphone permission is off; knock check is paused." }
            }
        }
    }

    func stop() {
        engine?.inputNode.removeTap(onBus: 0)
        engine?.stop()
        engine = nil
        isListening = false
    }

    private func begin() {
        do {
            let s = AVAudioSession.sharedInstance()
            try s.setCategory(.playAndRecord, mode: .measurement, options: [.mixWithOthers])
            try s.setActive(true)
            let eng = AVAudioEngine()
            let inp = eng.inputNode
            let fmt = inp.outputFormat(forBus: 0)
            guard fmt.channelCount > 0 else {
                knockNote = "Microphone input is unavailable on this simulator."
                return
            }
            inp.installTap(onBus: 0, bufferSize: 1024, format: fmt) { [weak self] buf, _ in
                guard let ch = buf.floatChannelData else { return }
                var rms: Float = 0
                vDSP_rmsqv(ch[0], 1, &rms, vDSP_Length(buf.frameLength))
                let db = 20.0 * log10(max(rms, 1e-6))
                Task { @MainActor [weak self] in self?.knockDb = max(-60, min(0, db)) }
            }
            try eng.start()
            engine = eng
            isListening = true
            knockNote = "Listening for solid timber knock dBFS response."
        } catch {
            knockNote = "Knock check unavailable: \(error.localizedDescription)"
        }
    }
}

private struct TimberEdgePreview: UIViewRepresentable {
    let session: AVCaptureSession

    final class Box: UIView {
        override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }
        var preview: AVCaptureVideoPreviewLayer { layer as! AVCaptureVideoPreviewLayer }
    }

    func makeUIView(context: Context) -> Box {
        let b = Box()
        b.preview.session = session
        b.preview.videoGravity = .resizeAspectFill
        return b
    }

    func updateUIView(_ uiView: Box, context: Context) {
        uiView.preview.session = session
    }
}

struct TimberInspectSection: View {
    @StateObject private var cam = TimberEdgeCameraProbe()
    @StateObject private var knock = TimberKnockAudioProbe()

    var body: some View {
        SoftCard {
            VStack(alignment: .leading, spacing: 10) {
                Text("Board Edge & Knock Bench")
                    .font(.headline)
                    .foregroundColor(AppColor.ink)
                ZStack {
                    TimberEdgePreview(session: cam.session)
                        .frame(height: 160)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    Rectangle()
                        .fill(AppColor.accent.opacity(0.8))
                        .frame(width: 2)
                        .padding(.vertical, 16)
                }
                Text("Surface luminance: \(cam.grainLuminance)% · \(cam.note)")
                    .font(.caption)
                    .foregroundColor(AppColor.inkSecondary)
                QuietButton(title: cam.isActive ? "Stop Edge Guide" : "Start Edge Guide") {
                    cam.toggle()
                }
                Divider()
                Text(String(format: "Knock level: %.1f dBFS", knock.knockDb))
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(AppColor.accent)
                Text(knock.knockNote)
                    .font(.caption)
                    .foregroundColor(AppColor.inkSecondary)
                SoftButton(title: knock.isListening ? "Stop Knock Check" : "Start Knock Check") {
                    knock.toggle()
                }
            }
        }
        .onDisappear {
            cam.stop()
            knock.stop()
        }
    }
}
