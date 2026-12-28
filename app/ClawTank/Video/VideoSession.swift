// One client's video stream: ScreenCapture → (optional StatsOverlay) → H264Encoder → core.
//
// Backpressure is applied *before* encoding: if the core says a frame would not be sent, the
// captured frame is skipped (nothing was encoded, so the reference chain is intact). If the
// core ever refuses an encoded frame, the next frame is forced to be an IDR.

import CoreMedia
import Foundation
import os
import ScreenCaptureKit

final class VideoSession: @unchecked Sendable {
    /// Monotonic counters; the controller turns deltas into per-second rates.
    struct Counters: Equatable {
        var capturedFrames = 0
        var skippedFrames = 0
        var encodedFrames = 0
        var keyframes = 0
        /// Frames the core refused since the last one it sent.
        var refusedFrames = 0
        var sentBytes = 0
        var encodeSeconds = 0.0
    }

    let contentWidth: Int
    let contentHeight: Int
    private let server: RdpServer
    private let overlayEnabled: @Sendable () -> Bool
    private let lock = NSLock()
    private var counters = Counters()
    private var needKeyframe = true
    private var overlayText = ""
    private var encoder: H264Encoder?
    private var capture: ScreenCapture?
    private let overlay = StatsOverlay()
    private var adaptive: AdaptiveBitrate?
    /// Serialises encoding (capture queue and resend timer) and guards the four values below.
    private let encodeLock = NSLock()
    private var latestFrame: CVPixelBuffer?
    private var stopped = false
    private var resendTimer: DispatchSourceTimer?
    private var restartTask: Task<Void, Never>?
    /// The latest frame didn't reach the client. Guarded by `lock`.
    private var needsResend = false
    private let log = Logger(subsystem: "dev.clawtank.ClawTank", category: "video")

    let target: DisplayTarget

    let frameRate: Int
    let bitRateFactor: Double

    init(server: RdpServer, width: Int, height: Int, target: DisplayTarget, frameRate: Int = 60,
         bitRateFactor: Double = 1, overlayEnabled: @escaping @Sendable () -> Bool) {
        self.server = server
        self.target = target
        self.frameRate = frameRate
        self.bitRateFactor = bitRateFactor
        self.contentWidth = width
        self.contentHeight = height
        self.overlayEnabled = overlayEnabled
    }

    var codedWidth: Int { H264Encoder.Settings.aligned(contentWidth) }
    var codedHeight: Int { H264Encoder.Settings.aligned(contentHeight) }

    var isHardwareAccelerated: Bool { encoder?.isHardwareAccelerated ?? false }

    func snapshot() -> Counters {
        lock.withLock { counters }
    }

    /// Text drawn by the overlay (set by the controller once per second).
    func setOverlayText(_ text: String) {
        lock.withLock { overlayText = text }
    }

    /// Feeds one second of network measurements; returns the bit rate in use and whether the
    /// link looked congested.
    func adapt(_ sample: AdaptiveBitrate.Sample) -> (bitRate: Int, congested: Bool)? {
        let (changed, state) = lock.withLock { () -> (Int?, AdaptiveBitrate?) in
            let changed = adaptive?.update(sample)
            return (changed, adaptive)
        }
        if let changed { encoder?.setBitRate(changed) }
        return state.map { ($0.current, $0.congested) }
    }

    func start() async throws {
        let baseRate = H264Encoder.Settings.defaultBitRate(width: codedWidth, height: codedHeight, frameRate: frameRate)
        let settings = H264Encoder.Settings(
            width: codedWidth, height: codedHeight, frameRate: frameRate,
            averageBitRate: max(1_000_000, Int(Double(baseRate) * bitRateFactor)),
            lowLatencyRateControl: true)  // ADR-016: tighter p95 encode latency
        lock.withLock { adaptive = AdaptiveBitrate(target: settings.averageBitRate) }
        let encoder = try H264Encoder(settings: settings) { [weak self] frame in
            self?.deliver(frame)
        }
        self.encoder = encoder
        log.info("Encoder \(settings.width)x\(settings.height) \(encoder.encoderID, privacy: .public)")

        try await startCapture()

        // ScreenCaptureKit only sends frames when the screen changes, so a frame that was
        // skipped or refused would otherwise never reach the client on a still screen.
        let timer = DispatchSource.makeTimerSource(queue: DispatchQueue(label: "dev.clawtank.resend"))
        timer.schedule(deadline: .now() + 0.1, repeating: 0.1)
        timer.setEventHandler { [weak self] in self?.resendIfNeeded() }
        encodeLock.withLock { resendTimer = timer }
        timer.resume()
    }

    private func startCapture() async throws {
        let capture = ScreenCapture(
            onFrame: { [weak self] buffer, time in self?.handle(buffer, time) },
            onStop: { [weak self] error in self?.captureStopped(error) })
        try await capture.start(.init(
            contentWidth: contentWidth, contentHeight: contentHeight,
            codedWidth: codedWidth, codedHeight: codedHeight, frameRate: frameRate,
            displaySize: target.bounds.size), displayID: target.displayID)
        let unwanted = encodeLock.withLock { () -> Bool in
            if stopped { return true }
            self.capture = capture
            return false
        }
        if unwanted { await capture.stop() }
    }

    /// macOS ended the capture (display sleep or change, internal error): try to start again.
    private func captureStopped(_ error: Error?) {
        // The person at the Mac stopped screen sharing on purpose: respect that.
        if (error as? SCStreamError)?.code == .userStopped {
            log.notice("Capture stopped by the user")
            return
        }
        encodeLock.withLock {
            guard !stopped else { return }
            restartTask?.cancel()
            restartTask = Task { [weak self] in
                var attempt: UInt64 = 0
                while !Task.isCancelled {
                    attempt += 1
                    try? await Task.sleep(nanoseconds: min(attempt, 10) * 1_000_000_000)
                    guard !Task.isCancelled, let self else { return }
                    do {
                        self.lock.withLock { self.needKeyframe = true }
                        try await self.startCapture()
                        self.log.notice("Capture restarted")
                        return
                    } catch {
                        let reason = error.localizedDescription
                        self.log.error("Capture restart \(attempt) failed: \(reason, privacy: .public)")
                    }
                }
            }
        }
    }

    func stop() async {
        let running = encodeLock.withLock { () -> ScreenCapture? in
            stopped = true
            resendTimer?.cancel()
            resendTimer = nil
            restartTask?.cancel()
            restartTask = nil
            defer { capture = nil }
            return capture
        }
        await running?.stop()
        encodeLock.withLock {
            encoder?.flush()
            encoder = nil
            latestFrame = nil
        }
    }

    private func handle(_ buffer: CVPixelBuffer, _ time: CMTime) {
        encodeLock.withLock {
            guard !stopped, encoder != nil else { return }
            latestFrame = buffer
            lock.withLock { counters.capturedFrames += 1 }
            guard server.canAcceptVideo else {
                lock.withLock {
                    counters.skippedFrames += 1
                    needsResend = true
                }
                return
            }
            encode(buffer, time)
        }
    }

    private func resendIfNeeded() {
        encodeLock.withLock {
            // After repeated refusals, wait for the screen to change instead of re-encoding.
            guard !stopped, let latestFrame, lock.withLock({ needsResend && counters.refusedFrames < 5 }),
                  server.canAcceptVideo else { return }
            encode(latestFrame, CMClockGetTime(CMClockGetHostTimeClock()))
        }
    }

    /// Caller holds `encodeLock`.
    private func encode(_ buffer: CVPixelBuffer, _ time: CMTime) {
        guard let encoder else { return }
        let (forceKeyframe, text) = lock.withLock { () -> (Bool, String) in
            let force = needKeyframe
            needKeyframe = false
            needsResend = false
            return (force, overlayText)
        }
        var frame = buffer
        if overlayEnabled(), let drawn = overlay.render(text, onto: buffer) {
            frame = drawn
        }
        encoder.encode(frame, presentationTime: time, forceKeyframe: forceKeyframe)
    }

    private func deliver(_ frame: EncodedFrame) {
        let result = server.submitH264(frame.data, keyframe: frame.isKeyframe,
                                       width: contentWidth, height: contentHeight)
        lock.withLock {
            counters.encodedFrames += 1
            counters.encodeSeconds += frame.encodeDuration
            switch result {
            case .sent:
                counters.sentBytes += frame.data.count
                counters.refusedFrames = 0
                if frame.isKeyframe { counters.keyframes += 1 }
            case .needKeyframe:
                counters.refusedFrames += 1
                needKeyframe = true
                needsResend = true
            case .notReady:
                needsResend = true
            }
        }
    }
}
