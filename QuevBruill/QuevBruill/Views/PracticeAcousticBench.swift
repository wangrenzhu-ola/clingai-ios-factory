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

    let session = AVCaptureSession()
    private let output = AVCaptureVideoDataOutput()
    private let q = DispatchQueue(label: "quevbruill.stand.cam")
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
                    else { self.standNote = "Camera permission is off; stand framing stays idle." }
                }
            }
        default:
            standNote = "Allow camera access in Settings for live music-stand framing."
        }
    }

    func stop() {
        q.async { [weak self] in self?.session.stopRunning() }
        isActive = false
    }

    private func start() {
        guard let dev = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back) else {
            standNote = "Camera sensor is unavailable on this simulator."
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
        standNote = "Check page lighting across your written chart."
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
        Task { @MainActor [weak self] in self?.standLuminance = pct }
    }
}

@MainActor
final class ChordPulseAudioProbe: ObservableObject {
    @Published var isListening = false
    @Published var liveDb: Float = -60
    @Published var pulseNote = "Tap Start Acoustic Monitor to check instrument balance."

    private var engine: AVAudioEngine?

    func toggle() {
        if isListening {
            stop()
            return
        }
        AVAudioSession.sharedInstance().requestRecordPermission { ok in
            Task { @MainActor in
                if ok { self.begin() }
                else { self.pulseNote = "Microphone permission is off; acoustic monitor paused." }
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
                pulseNote = "Microphone input is unavailable on this simulator."
                return
            }
            inp.installTap(onBus: 0, bufferSize: 1024, format: fmt) { [weak self] buf, _ in
                guard let ch = buf.floatChannelData else { return }
                var rms: Float = 0
                vDSP_rmsqv(ch[0], 1, &rms, vDSP_Length(buf.frameLength))
                let db = 20.0 * log10(max(rms, 1e-6))
                Task { @MainActor [weak self] in self?.liveDb = max(-60, min(0, db)) }
            }
            try eng.start()
            engine = eng
            isListening = true
            pulseNote = "Monitoring acoustic practice level in dBFS."
        } catch {
            pulseNote = "Acoustic monitor unavailable: \(error.localizedDescription)"
        }
    }
}

private struct ChordStandPreview: UIViewRepresentable {
    let session: AVCaptureSession

    final class Holder: UIView {
        override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }
        var preview: AVCaptureVideoPreviewLayer { layer as! AVCaptureVideoPreviewLayer }
    }

    func makeUIView(context: Context) -> Holder {
        let h = Holder()
        h.preview.session = session
        h.preview.videoGravity = .resizeAspectFill
        return h
    }

    func updateUIView(_ uiView: Holder, context: Context) {
        uiView.preview.session = session
    }
}

struct PracticeAcousticSection: View {
    @StateObject private var cam = ChordStandCameraProbe()
    @StateObject private var audio = ChordPulseAudioProbe()

    var body: some View {
        SoftCard {
            VStack(alignment: .leading, spacing: 10) {
                Text("Stand Lighting & Acoustic Monitor")
                    .font(.headline)
                    .foregroundColor(AppColor.ink)
                ZStack {
                    ChordStandPreview(session: cam.session)
                        .frame(height: 160)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(AppColor.accent, lineWidth: 2)
                        .frame(width: 120, height: 80)
                }
                Text("Stand lighting: \(cam.standLuminance)% · \(cam.standNote)")
                    .font(.caption)
                    .foregroundColor(AppColor.inkSecondary)
                QuietButton(title: cam.isActive ? "Stop Stand View" : "Start Stand View") {
                    cam.toggle()
                }
                Divider()
                Text(String(format: "Live signal: %.1f dBFS", audio.liveDb))
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(AppColor.accent)
                Text(audio.pulseNote)
                    .font(.caption)
                    .foregroundColor(AppColor.inkSecondary)
                SoftButton(title: audio.isListening ? "Stop Acoustic Monitor" : "Start Acoustic Monitor") {
                    audio.toggle()
                }
            }
        }
        .onDisappear {
            cam.stop()
            audio.stop()
        }
    }
}
