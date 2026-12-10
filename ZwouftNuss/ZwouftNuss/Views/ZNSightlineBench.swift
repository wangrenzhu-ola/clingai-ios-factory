import Accelerate
import AVFoundation
import CoreMedia
import CoreVideo
import SwiftUI
import UIKit

@MainActor
final class ZNSightlineCameraModel: NSObject, ObservableObject {
    @Published var running = false
    @Published var luminancePercent: Int = 0
    @Published var statusNote = "Tap Start Sightline Guide to frame sofa or rug placement."

    let captureGraph = AVCaptureSession()
    private let frameSink = AVCaptureVideoDataOutput()
    private let workerQueue = DispatchQueue(label: "zwouftnuss.sightline.cam")
    private var graphConfigured = false

    func toggleCapture() {
        if running {
            haltCapture()
            return
        }
        let permission = AVCaptureDevice.authorizationStatus(for: .video)
        if permission == .authorized {
            launchCaptureGraph()
        } else if permission == .notDetermined {
            AVCaptureDevice.requestAccess(for: .video) { [weak self] granted in
                Task { @MainActor in
                    guard let self else { return }
                    if granted {
                        self.launchCaptureGraph()
                    } else {
                        self.statusNote = "Camera access declined; room sightline remains off."
                    }
                }
            }
        } else {
            statusNote = "Enable camera permission in Settings to preview room horizon."
        }
    }

    func haltCapture() {
        let graph = captureGraph
        workerQueue.async {
            if graph.isRunning {
                graph.stopRunning()
            }
        }
        running = false
    }

    private func launchCaptureGraph() {
        guard let backLens = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back) else {
            statusNote = "Camera sensor is unavailable on this simulator."
            return
        }
        if !graphConfigured {
            configureVideoGraph(using: backLens)
        }
        let graph = captureGraph
        workerQueue.async {
            graph.startRunning()
        }
        running = true
        statusNote = "Align baseboard or rug edge along the horizontal guide."
    }

    private func configureVideoGraph(using device: AVCaptureDevice) {
        captureGraph.beginConfiguration()
        defer {
            captureGraph.commitConfiguration()
            graphConfigured = true
        }
        captureGraph.sessionPreset = .medium
        if let cameraInput = try? AVCaptureDeviceInput(device: device),
           captureGraph.canAddInput(cameraInput) {
            captureGraph.addInput(cameraInput)
        }
        let formatKey = kCVPixelBufferPixelFormatTypeKey as String
        frameSink.videoSettings = [formatKey: kCVPixelFormatType_420YpCbCr8BiPlanarFullRange]
        frameSink.setSampleBufferDelegate(self, queue: workerQueue)
        if captureGraph.canAddOutput(frameSink) {
            captureGraph.addOutput(frameSink)
        }
    }
}

extension ZNSightlineCameraModel: AVCaptureVideoDataOutputSampleBufferDelegate {
    nonisolated func captureOutput(
        _ output: AVCaptureOutput,
        didOutput sampleBuffer: CMSampleBuffer,
        from connection: AVCaptureConnection
    ) {
        guard let pixelBuf = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        let brightness = Self.measureAverageBrightness(in: pixelBuf)
        Task { @MainActor [weak self] in
            self?.luminancePercent = brightness
        }
    }

    private nonisolated static func measureAverageBrightness(in buffer: CVImageBuffer) -> Int {
        CVPixelBufferLockBaseAddress(buffer, .readOnly)
        defer { CVPixelBufferUnlockBaseAddress(buffer, .readOnly) }
        guard let basePtr = CVPixelBufferGetBaseAddressOfPlane(buffer, 0) else { return 0 }
        let lumaBytes = basePtr.assumingMemoryBound(to: UInt8.self)
        let planeW = CVPixelBufferGetWidthOfPlane(buffer, 0)
        let planeH = CVPixelBufferGetHeightOfPlane(buffer, 0)
        let rowStride = CVPixelBufferGetBytesPerRowOfPlane(buffer, 0)
        let stepY = max(1, planeH / 12)
        let stepX = max(1, planeW / 12)

        var sum = 0
        var samples = 0
        var row = 0
        while row < planeH {
            let rowOffset = row * rowStride
            var col = 0
            while col < planeW {
                sum += Int(lumaBytes[rowOffset + col])
                samples += 1
                col += stepX
            }
            row += stepY
        }
        guard samples > 0 else { return 0 }
        let normalized = (Double(sum) / Double(samples)) / 255.0
        return min(100, max(0, Int(normalized * 100.0)))
    }
}

@MainActor
final class ZNAcousticEchoMeter: ObservableObject {
    @Published var measuring = false
    @Published var decibelReading: Float = -60
    @Published var meterNote = "Tap Start Room Acoustics to check ambient noise floor."

    private var audioPipeline: AVAudioEngine?

    func toggleMeter() {
        if measuring {
            haltMeter()
            return
        }
        AVAudioSession.sharedInstance().requestRecordPermission { [weak self] allowed in
            Task { @MainActor in
                guard let self else { return }
                if allowed {
                    self.activateAudioTap()
                } else {
                    self.meterNote = "Microphone permission declined; room acoustic check is off."
                }
            }
        }
    }

    func haltMeter() {
        if let activeEngine = audioPipeline {
            activeEngine.inputNode.removeTap(onBus: 0)
            activeEngine.stop()
        }
        audioPipeline = nil
        measuring = false
    }

    private func activateAudioTap() {
        do {
            let audioSession = AVAudioSession.sharedInstance()
            try audioSession.setCategory(.playAndRecord, mode: .measurement, options: [.mixWithOthers])
            try audioSession.setActive(true)

            let pipeline = AVAudioEngine()
            let micNode = pipeline.inputNode
            let streamFormat = micNode.outputFormat(forBus: 0)
            guard streamFormat.channelCount > 0 else {
                meterNote = "Microphone input is unavailable on this simulator."
                return
            }
            micNode.installTap(onBus: 0, bufferSize: 1024, format: streamFormat) { [weak self] pcmBuffer, _ in
                let clamped = Self.computeClampedDecibels(from: pcmBuffer)
                Task { @MainActor [weak self] in
                    self?.decibelReading = clamped
                }
            }
            try pipeline.start()
            audioPipeline = pipeline
            measuring = true
            meterNote = "Clap once to observe room liveliness and damping need."
        } catch {
            meterNote = "Room meter unavailable: \(error.localizedDescription)"
        }
    }

    private nonisolated static func computeClampedDecibels(from buffer: AVAudioPCMBuffer) -> Float {
        guard let channels = buffer.floatChannelData else { return -60 }
        var rootMeanSquare: Float = 0
        vDSP_rmsqv(channels[0], 1, &rootMeanSquare, vDSP_Length(buffer.frameLength))
        let floorLimited = max(rootMeanSquare, 1e-6)
        let dbValue = 20.0 * log10f(floorLimited)
        return max(-60, min(0, dbValue))
    }
}

private struct ZNSightlinePreviewHost: UIViewRepresentable {
    let captureGraph: AVCaptureSession

    final class VideoSurfaceView: UIView {
        override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }
        var videoLayer: AVCaptureVideoPreviewLayer { layer as! AVCaptureVideoPreviewLayer }
    }

    func makeUIView(context: Context) -> VideoSurfaceView {
        let host = VideoSurfaceView()
        host.videoLayer.videoGravity = .resizeAspectFill
        host.videoLayer.session = captureGraph
        return host
    }

    func updateUIView(_ uiView: VideoSurfaceView, context: Context) {
        if uiView.videoLayer.session !== captureGraph {
            uiView.videoLayer.session = captureGraph
        }
    }
}

struct ZNSightlineSection: View {
    @StateObject private var sightlineModel = ZNSightlineCameraModel()
    @StateObject private var acousticMeter = ZNAcousticEchoMeter()

    var body: some View {
        ZNFormSection("Sightline & Room Acoustics") {
            ZStack {
                ZNSightlinePreviewHost(captureGraph: sightlineModel.captureGraph)
                    .frame(height: 160)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                Rectangle()
                    .fill(ZNPalette.amberDeep.opacity(0.75))
                    .frame(height: 2)
                    .padding(.horizontal, 20)
            }
            Text("Daylight luminance: \(sightlineModel.luminancePercent)% · \(sightlineModel.statusNote)")
                .font(.caption)
                .foregroundColor(ZNPalette.inkMuted)
            Button(sightlineModel.running ? "Stop Sightline Guide" : "Start Sightline Guide") {
                sightlineModel.toggleCapture()
            }
            .buttonStyle(.bordered)
            .tint(ZNPalette.amberDeep)

            Divider()

            Text(String(format: "Ambient room level: %.1f dBFS", acousticMeter.decibelReading))
                .font(.subheadline.weight(.semibold))
                .foregroundColor(ZNPalette.ink)
            Text(acousticMeter.meterNote)
                .font(.caption)
                .foregroundColor(ZNPalette.inkMuted)
            Button(acousticMeter.measuring ? "Stop Room Acoustics" : "Start Room Acoustics") {
                acousticMeter.toggleMeter()
            }
            .buttonStyle(.bordered)
            .tint(ZNPalette.amberDeep)
        }
        .onDisappear {
            sightlineModel.haltCapture()
            acousticMeter.haltMeter()
        }
    }
}
