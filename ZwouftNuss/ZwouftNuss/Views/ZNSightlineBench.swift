import Accelerate
import AVFoundation
import CoreMedia
import CoreVideo
import SwiftUI
import UIKit

@MainActor
final class ZNSightlineCameraModel: NSObject, ObservableObject, AVCaptureVideoDataOutputSampleBufferDelegate {
    @Published var isActive = false
    @Published var roomLuminancePct: Int = 0
    @Published var note = "Tap Start Sightline Guide to frame sofa or rug placement."

    let session = AVCaptureSession()
    private let output = AVCaptureVideoDataOutput()
    private let q = DispatchQueue(label: "zwouftnuss.sightline.cam")
    private var prepared = false

    func toggle() {
        if isActive {
            stop()
            return
        }
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            startSession()
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { ok in
                Task { @MainActor in
                    if ok { self.startSession() }
                    else { self.note = "Camera access declined; room sightline remains off." }
                }
            }
        default:
            note = "Enable camera permission in Settings to preview room horizon."
        }
    }

    func stop() {
        q.async { [weak self] in self?.session.stopRunning() }
        isActive = false
    }

    private func startSession() {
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
        note = "Align baseboard or rug edge along the horizontal guide."
    }

    nonisolated func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) {
        guard let pb = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        CVPixelBufferLockBaseAddress(pb, .readOnly)
        defer { CVPixelBufferUnlockBaseAddress(pb, .readOnly) }
        guard let ptr = CVPixelBufferGetBaseAddressOfPlane(pb, 0)?.assumingMemoryBound(to: UInt8.self) else { return }
        let w = CVPixelBufferGetWidthOfPlane(pb, 0)
        let h = CVPixelBufferGetHeightOfPlane(pb, 0)
        let strideBytes = CVPixelBufferGetBytesPerRowOfPlane(pb, 0)
        var total = 0
        var n = 0
        for y in stride(from: 0, to: h, by: max(1, h / 12)) {
            for x in stride(from: 0, to: w, by: max(1, w / 12)) {
                total += Int(ptr[y * strideBytes + x])
                n += 1
            }
        }
        let pct = n > 0 ? min(100, max(0, Int((Double(total) / Double(n) / 255.0) * 100.0))) : 0
        Task { @MainActor [weak self] in self?.roomLuminancePct = pct }
    }
}

@MainActor
final class ZNAcousticEchoMeter: ObservableObject {
    @Published var isListening = false
    @Published var levelDb: Float = -60
    @Published var echoHint = "Tap Start Room Acoustics to check ambient noise floor."

    private var eng: AVAudioEngine?

    func toggle() {
        if isListening {
            stop()
            return
        }
        AVAudioSession.sharedInstance().requestRecordPermission { ok in
            Task { @MainActor in
                if ok { self.startAudio() }
                else { self.echoHint = "Microphone permission declined; room acoustic check is off." }
            }
        }
    }

    func stop() {
        eng?.inputNode.removeTap(onBus: 0)
        eng?.stop()
        eng = nil
        isListening = false
    }

    private func startAudio() {
        do {
            let s = AVAudioSession.sharedInstance()
            try s.setCategory(.playAndRecord, mode: .measurement, options: [.mixWithOthers])
            try s.setActive(true)
            let engine = AVAudioEngine()
            let inp = engine.inputNode
            let fmt = inp.outputFormat(forBus: 0)
            guard fmt.channelCount > 0 else {
                echoHint = "Microphone input is unavailable on this simulator."
                return
            }
            inp.installTap(onBus: 0, bufferSize: 1024, format: fmt) { [weak self] buf, _ in
                guard let ch = buf.floatChannelData else { return }
                var rms: Float = 0
                vDSP_rmsqv(ch[0], 1, &rms, vDSP_Length(buf.frameLength))
                let db = 20.0 * log10(max(rms, 1e-6))
                Task { @MainActor [weak self] in self?.levelDb = max(-60, min(0, db)) }
            }
            try engine.start()
            eng = engine
            isListening = true
            echoHint = "Clap once to observe room liveliness and damping need."
        } catch {
            echoHint = "Room meter unavailable: \(error.localizedDescription)"
        }
    }
}

private struct ZNCameraSightView: UIViewRepresentable {
    let session: AVCaptureSession

    final class Box: UIView {
        override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }
        var preview: AVCaptureVideoPreviewLayer { layer as! AVCaptureVideoPreviewLayer }
    }

    func makeUIView(context: Context) -> Box {
        let v = Box()
        v.preview.session = session
        v.preview.videoGravity = .resizeAspectFill
        return v
    }

    func updateUIView(_ uiView: Box, context: Context) {
        uiView.preview.session = session
    }
}

struct ZNSightlineSection: View {
    @StateObject private var cam = ZNSightlineCameraModel()
    @StateObject private var echo = ZNAcousticEchoMeter()

    var body: some View {
        ZNFormSection("Sightline & Room Acoustics") {
            ZStack {
                ZNCameraSightView(session: cam.session)
                    .frame(height: 160)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                Rectangle()
                    .fill(ZNPalette.amberDeep.opacity(0.75))
                    .frame(height: 2)
                    .padding(.horizontal, 20)
            }
            Text("Daylight luminance: \(cam.roomLuminancePct)% · \(cam.note)")
                .font(.caption)
                .foregroundColor(ZNPalette.inkMuted)
            Button(cam.isActive ? "Stop Sightline Guide" : "Start Sightline Guide") {
                cam.toggle()
            }
            .buttonStyle(.bordered)
            .tint(ZNPalette.amberDeep)

            Divider()

            Text(String(format: "Ambient room level: %.1f dBFS", echo.levelDb))
                .font(.subheadline.weight(.semibold))
                .foregroundColor(ZNPalette.ink)
            Text(echo.echoHint)
                .font(.caption)
                .foregroundColor(ZNPalette.inkMuted)
            Button(echo.isListening ? "Stop Room Acoustics" : "Start Room Acoustics") {
                echo.toggle()
            }
            .buttonStyle(.bordered)
            .tint(ZNPalette.amberDeep)
        }
        .onDisappear {
            cam.stop()
            echo.stop()
        }
    }
}
