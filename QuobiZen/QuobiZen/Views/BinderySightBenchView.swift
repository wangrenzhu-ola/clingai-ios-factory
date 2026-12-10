import Accelerate
@preconcurrency import AVFoundation
import CoreMedia
import CoreVideo
import SwiftUI
import UIKit

@MainActor
final class BinderySquareCameraProbe: NSObject, ObservableObject, AVCaptureVideoDataOutputSampleBufferDelegate {
    @Published var isRunning = false
    @Published var sheetBrightnessPct: Int = 0
    @Published var benchNote: String = "Tap Start Board Reticle to align millboard corners."

    private let capturePipeline = AVCaptureSession()
    var session: AVCaptureSession { capturePipeline }
    private let lumaOutput = AVCaptureVideoDataOutput()
    private let opticsQueue = DispatchQueue(label: "quobizen.bindery.square.camera")
    private var pipelineConfigured = false

    func toggle() {
        guard !isRunning else {
            stop()
            return
        }
        let auth = AVCaptureDevice.authorizationStatus(for: .video)
        if auth == .authorized {
            startReticleCapture()
        } else if auth == .notDetermined {
            AVCaptureDevice.requestAccess(for: .video) { granted in
                Task { @MainActor in
                    self.handlePermissionDecision(granted)
                }
            }
        } else {
            benchNote = "Enable camera access in iOS Settings for live folio framing."
        }
    }

    private func handlePermissionDecision(_ granted: Bool) {
        if granted {
            startReticleCapture()
        } else {
            benchNote = "Camera permission is off; board reticle stays paused."
        }
    }

    func stop() {
        let activePipeline = capturePipeline
        opticsQueue.async { activePipeline.stopRunning() }
        isRunning = false
    }

    private func startReticleCapture() {
        guard let rearLens = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back) else {
            benchNote = "Live camera sensor is unavailable on this simulator."
            return
        }
        if !pipelineConfigured {
            assembleCaptureGraph(lens: rearLens)
        }
        let activePipeline = capturePipeline
        opticsQueue.async { activePipeline.startRunning() }
        isRunning = true
        benchNote = "Align spine headcap and board square inside the grid."
    }

    private func assembleCaptureGraph(lens: AVCaptureDevice) {
        capturePipeline.beginConfiguration()
        defer {
            capturePipeline.commitConfiguration()
            pipelineConfigured = true
        }
        capturePipeline.sessionPreset = .medium
        if let lensInput = try? AVCaptureDeviceInput(device: lens), capturePipeline.canAddInput(lensInput) {
            capturePipeline.addInput(lensInput)
        }
        let formatKey = String(kCVPixelBufferPixelFormatTypeKey)
        lumaOutput.videoSettings = [formatKey: kCVPixelFormatType_420YpCbCr8BiPlanarFullRange]
        Self.bindSampleDelegate(lumaOutput, target: self, queue: opticsQueue)
        if capturePipeline.canAddOutput(lumaOutput) {
            capturePipeline.addOutput(lumaOutput)
        }
    }

    nonisolated func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) {
        guard let imgBuf = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        let brightness = Self.estimateSurfaceLumaPercent(from: imgBuf)
        Task { @MainActor [weak self] in
            self?.sheetBrightnessPct = brightness
        }
    }

    nonisolated private static func estimateSurfaceLumaPercent(from buffer: CVPixelBuffer) -> Int {
        CVPixelBufferLockBaseAddress(buffer, .readOnly)
        defer { CVPixelBufferUnlockBaseAddress(buffer, .readOnly) }
        guard let planeBase = CVPixelBufferGetBaseAddressOfPlane(buffer, 0)?
            .assumingMemoryBound(to: UInt8.self) else {
            return 0
        }
        let cols = CVPixelBufferGetWidthOfPlane(buffer, 0)
        let rows = CVPixelBufferGetHeightOfPlane(buffer, 0)
        let bytesPerRow = CVPixelBufferGetBytesPerRowOfPlane(buffer, 0)
        let stepY = max(1, rows / 14)
        let stepX = max(1, cols / 14)
        var totalLuma = 0
        var samples = 0
        var r = 0
        while r < rows {
            let rowOffset = r * bytesPerRow
            var c = 0
            while c < cols {
                totalLuma += Int(planeBase[rowOffset + c])
                samples += 1
                c += stepX
            }
            r += stepY
        }
        guard samples > 0 else { return 0 }
        let normalized = Double(totalLuma) / Double(samples) / 255.0
        return min(100, max(0, Int(normalized * 100.0)))
    }

    nonisolated private static func bindSampleDelegate(
        _ dataOutput: AVCaptureVideoDataOutput,
        target: AVCaptureVideoDataOutputSampleBufferDelegate,
        queue: DispatchQueue
    ) {
        dataOutput.setSampleBufferDelegate(target, queue: queue)
    }
}

@MainActor
final class BinderyFoldSoundProbe: ObservableObject {
    @Published var isListening = false
    @Published var crispnessDb: Float = -60
    @Published var foldNote: String = "Tap Start Acoustic Check while bone-folding signatures."

    private var audioGraph: AVAudioEngine?

    func toggle() {
        guard !isListening else {
            stop()
            return
        }
        AVAudioSession.sharedInstance().requestRecordPermission { permitted in
            Task { @MainActor in
                if permitted {
                    self.launchAcousticTap()
                } else {
                    self.foldNote = "Microphone permission is off; fold meter stays paused."
                }
            }
        }
    }

    func stop() {
        if let graph = audioGraph {
            graph.inputNode.removeTap(onBus: 0)
            graph.stop()
        }
        audioGraph = nil
        isListening = false
    }

    private func launchAcousticTap() {
        do {
            let audioEnv = AVAudioSession.sharedInstance()
            try audioEnv.setCategory(.playAndRecord, mode: .measurement, options: [.mixWithOthers])
            try audioEnv.setActive(true)
            let graph = AVAudioEngine()
            let micNode = graph.inputNode
            let streamFormat = micNode.outputFormat(forBus: 0)
            guard streamFormat.channelCount > 0 else {
                foldNote = "Microphone input is unavailable on this simulator."
                return
            }
            Self.wireDecibelTap(node: micNode, streamFormat: streamFormat) { [weak self] level in
                Task { @MainActor [weak self] in
                    self?.crispnessDb = level
                }
            }
            try graph.start()
            audioGraph = graph
            isListening = true
            foldNote = "Listening for signature bone-fold and press snap levels."
        } catch {
            foldNote = "Audio check unavailable: \(error.localizedDescription)"
        }
    }

    nonisolated private static func wireDecibelTap(
        node: AVAudioInputNode,
        streamFormat: AVAudioFormat,
        deliver: @escaping @Sendable (Float) -> Void
    ) {
        node.installTap(onBus: 0, bufferSize: 1024, format: streamFormat) { pcm, _ in
            guard let channels = pcm.floatChannelData else { return }
            var rootMeanSquare: Float = 0
            vDSP_rmsqv(channels[0], 1, &rootMeanSquare, vDSP_Length(pcm.frameLength))
            let floorValue = max(rootMeanSquare, 1e-6)
            let decibels = 20.0 * log10(floorValue)
            deliver(min(0, max(-60, decibels)))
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

    private var normalizedAcousticLevel: CGFloat {
        let clamped = max(-60.0, min(0.0, Double(soundProbe.crispnessDb)))
        return CGFloat((clamped + 60.0) / 60.0)
    }

    var body: some View {
        FolioPageCanvas(title: "Sight & Fold Bench", showsBack: true) {
            IndustrialCard(cornerRadius: 20, padding: 15) {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(alignment: .center) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("OPTICAL CALIBRATION")
                                .kerning(0.6)
                                .font(.caption2.weight(.semibold))
                                .foregroundColor(AppTheme.cobalt)
                            Text("Board Square Reticle")
                                .font(.headline.weight(.bold))
                                .foregroundColor(AppTheme.ink)
                        }
                        Spacer()
                        statusBadge(
                            text: camProbe.isRunning ? "LIVE" : "STANDBY",
                            tint: camProbe.isRunning ? AppTheme.signalGreen : AppTheme.inkTertiary
                        )
                    }

                    ZStack {
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(AppTheme.well)

                        BinderyCameraPreview(session: camProbe.session)
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

                        VStack {
                            Spacer()
                            Rectangle()
                                .fill(AppTheme.cobalt.opacity(0.35))
                                .frame(height: 1)
                            Spacer()
                        }
                        .padding(.horizontal, 16)
                        .allowsHitTesting(false)

                        HStack {
                            Spacer()
                            Rectangle()
                                .fill(AppTheme.cobalt.opacity(0.35))
                                .frame(width: 1)
                            Spacer()
                        }
                        .padding(.vertical, 16)
                        .allowsHitTesting(false)

                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .stroke(camProbe.isRunning ? AppTheme.orange : AppTheme.orange.opacity(0.65), lineWidth: 2)
                            .frame(width: 156, height: 108)
                            .allowsHitTesting(false)

                        Circle()
                            .fill(AppTheme.cobalt)
                            .frame(width: 6, height: 6)
                            .allowsHitTesting(false)

                        VStack {
                            Spacer()
                            HStack {
                                Text("LUMA \(camProbe.sheetBrightnessPct)%")
                                    .kerning(0.4)
                                    .font(.caption2.weight(.bold).monospacedDigit())
                                    .foregroundColor(AppTheme.ink)
                                    .padding(.horizontal, 9)
                                    .padding(.vertical, 4)
                                    .background(AppTheme.canvas.opacity(0.84))
                                    .clipShape(Capsule())
                                    .overlay(Capsule().stroke(AppTheme.rim, lineWidth: 1))
                                Spacer()
                                Text("90.0° GRID")
                                    .kerning(0.4)
                                    .font(.caption2.weight(.bold).monospacedDigit())
                                    .foregroundColor(AppTheme.cobalt)
                                    .padding(.horizontal, 9)
                                    .padding(.vertical, 4)
                                    .background(AppTheme.canvas.opacity(0.84))
                                    .clipShape(Capsule())
                                    .overlay(Capsule().stroke(AppTheme.rim, lineWidth: 1))
                            }
                            .padding(10)
                        }
                    }
                    .frame(height: 204)
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .stroke(AppTheme.rim, lineWidth: 1)
                    )

                    Text("Paper luminance: \(camProbe.sheetBrightnessPct)% · \(camProbe.benchNote)")
                        .font(.footnote.monospacedDigit())
                        .foregroundColor(AppTheme.inkSecondary)
                        .fixedSize(horizontal: false, vertical: true)

                    FolioActionButton(title: camProbe.isRunning ? "Stop Board Reticle" : "Start Board Reticle") {
                        camProbe.toggle()
                    }
                }
            }

            IndustrialCard(cornerRadius: 20, padding: 15) {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(alignment: .center) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("ACOUSTIC SENSOR")
                                .kerning(0.6)
                                .font(.caption2.weight(.semibold))
                                .foregroundColor(AppTheme.orangeHi)
                            Text("Fold & Spine Acoustic Check")
                                .font(.headline.weight(.bold))
                                .foregroundColor(AppTheme.ink)
                        }
                        Spacer()
                        statusBadge(
                            text: soundProbe.isListening ? "LISTENING" : "IDLE",
                            tint: soundProbe.isListening ? AppTheme.orangeHi : AppTheme.inkTertiary
                        )
                    }

                    VStack(alignment: .leading, spacing: 10) {
                        HStack(alignment: .firstTextBaseline) {
                            Text("AMPLITUDE")
                                .kerning(0.5)
                                .font(.caption2.weight(.semibold))
                                .foregroundColor(AppTheme.inkSecondary)
                            Spacer()
                            Text(String(format: "%.1f dBFS", soundProbe.crispnessDb))
                                .font(.title2.weight(.bold).monospacedDigit())
                                .foregroundColor(AppTheme.orangeHi)
                        }

                        GeometryReader { proxy in
                            ZStack(alignment: .leading) {
                                Capsule()
                                    .fill(AppTheme.surfaceHi)
                                Capsule()
                                    .fill(
                                        LinearGradient(
                                            colors: [AppTheme.cobalt, AppTheme.orange],
                                            startPoint: .leading,
                                            endPoint: .trailing
                                        )
                                    )
                                    .frame(width: max(8, proxy.size.width * normalizedAcousticLevel))
                            }
                        }
                        .frame(height: 8)
                    }
                    .padding(14)
                    .background(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(AppTheme.well)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .stroke(AppTheme.rim.opacity(0.75), lineWidth: 1)
                    )

                    Text(soundProbe.foldNote)
                        .font(.footnote)
                        .foregroundColor(AppTheme.inkSecondary)
                        .fixedSize(horizontal: false, vertical: true)

                    FolioActionButton(title: soundProbe.isListening ? "Stop Acoustic Check" : "Start Acoustic Check") {
                        soundProbe.toggle()
                    }
                }
            }
        }
        .onDisappear {
            camProbe.stop()
            soundProbe.stop()
        }
    }

    private func statusBadge(text: String, tint: Color) -> some View {
        HStack(spacing: 5) {
            Circle()
                .fill(tint)
                .frame(width: 6, height: 6)
            Text(text)
                .kerning(0.5)
                .font(.caption2.weight(.bold))
                .foregroundColor(tint)
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 5)
        .background(AppTheme.well)
        .clipShape(Capsule())
        .overlay(Capsule().stroke(AppTheme.rim, lineWidth: 1))
    }
}
