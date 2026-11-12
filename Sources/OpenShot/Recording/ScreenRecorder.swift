import AVFoundation
import ScreenCaptureKit

/// Thin wrapper over SCStream + SCRecordingOutput (macOS 15) that writes an MP4.
final class ScreenRecorder: NSObject, SCStreamDelegate, SCStreamOutput, SCRecordingOutputDelegate {
    let url: URL
    private var stream: SCStream?
    private var recordingOutput: SCRecordingOutput?
    private let sampleQueue = DispatchQueue(label: "app.openshot.recorder.samples")

    private let lock = NSLock()
    private var finished = false
    private var finishError: Error?
    private var finishContinuation: CheckedContinuation<Void, Error>?

    init(url: URL) {
        self.url = url
    }

    func start(filter: SCContentFilter, configuration: SCStreamConfiguration) async throws {
        let stream = SCStream(filter: filter, configuration: configuration, delegate: self)
        // A screen output keeps the stream pipeline happy; frames are dropped immediately.
        try stream.addStreamOutput(self, type: .screen, sampleHandlerQueue: sampleQueue)
        if configuration.capturesAudio {
            try stream.addStreamOutput(self, type: .audio, sampleHandlerQueue: sampleQueue)
        }
        if configuration.captureMicrophone {
            try stream.addStreamOutput(self, type: .microphone, sampleHandlerQueue: sampleQueue)
        }

        let rc = SCRecordingOutputConfiguration()
        rc.outputURL = url
        rc.outputFileType = .mp4
        rc.videoCodecType = .h264
        let output = SCRecordingOutput(configuration: rc, delegate: self)
        try stream.addRecordingOutput(output)

        self.stream = stream
        self.recordingOutput = output
        try await stream.startCapture()
    }

    /// Stops capture and waits until the file is fully written.
    func stop() async throws {
        guard let stream else { return }
        try? await stream.stopCapture()
        self.stream = nil

        // Safety net: never wait forever for the finish callback.
        Task.detached { [weak self] in
            try? await Task.sleep(for: .seconds(5))
            self?.markFinished(error: nil)
        }
        try await withCheckedThrowingContinuation { (cont: CheckedContinuation<Void, Error>) in
            lock.lock()
            if finished {
                let err = finishError
                lock.unlock()
                if let err { cont.resume(throwing: err) } else { cont.resume() }
            } else {
                finishContinuation = cont
                lock.unlock()
            }
        }
    }

    private func markFinished(error: Error?) {
        lock.lock()
        guard !finished else { lock.unlock(); return }
        finished = true
        finishError = error
        let cont = finishContinuation
        finishContinuation = nil
        lock.unlock()
        if let cont {
            if let error { cont.resume(throwing: error) } else { cont.resume() }
        }
    }

    // MARK: SCStreamOutput

    func stream(_ stream: SCStream, didOutputSampleBuffer sampleBuffer: CMSampleBuffer, of type: SCStreamOutputType) {}

    // MARK: SCStreamDelegate

    func stream(_ stream: SCStream, didStopWithError error: Error) {
        NSLog("OpenShot: stream stopped with error: \(error)")
        markFinished(error: error)
    }

    // MARK: SCRecordingOutputDelegate

    func recordingOutputDidStartRecording(_ recordingOutput: SCRecordingOutput) {}

    func recordingOutput(_ recordingOutput: SCRecordingOutput, didFailWithError error: Error) {
        NSLog("OpenShot: recording failed: \(error)")
        markFinished(error: error)
    }

    func recordingOutputDidFinishRecording(_ recordingOutput: SCRecordingOutput) {
        markFinished(error: nil)
    }
}
