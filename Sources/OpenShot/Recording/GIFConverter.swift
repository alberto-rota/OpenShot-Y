import AVFoundation
import ImageIO
import UniformTypeIdentifiers

enum GIFConverter {
    enum GIFError: Error { case cannotCreate, cannotFinalize }

    /// Converts a video into a looping GIF by sampling frames at `fps`, scaled to at most `maxWidth` pixels.
    static func convert(video: URL, to output: URL, fps: Int, maxWidth: CGFloat) async throws {
        let asset = AVURLAsset(url: video)
        let duration = try await asset.load(.duration).seconds
        let count = max(1, Int(duration * Double(fps)))

        let generator = AVAssetImageGenerator(asset: asset)
        generator.appliesPreferredTrackTransform = true
        let tolerance = CMTime(value: 1, timescale: CMTimeScale(fps * 2))
        generator.requestedTimeToleranceBefore = tolerance
        generator.requestedTimeToleranceAfter = tolerance
        generator.maximumSize = CGSize(width: maxWidth, height: maxWidth * 4)

        guard let dest = CGImageDestinationCreateWithURL(output as CFURL, UTType.gif.identifier as CFString, count, nil) else {
            throw GIFError.cannotCreate
        }
        let fileProps: [CFString: Any] = [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFLoopCount: 0]]
        CGImageDestinationSetProperties(dest, fileProps as CFDictionary)
        let delay = 1.0 / Double(fps)
        let frameProps: [CFString: Any] = [
            kCGImagePropertyGIFDictionary: [
                kCGImagePropertyGIFDelayTime: delay,
                kCGImagePropertyGIFUnclampedDelayTime: delay,
            ],
        ]

        let times = (0..<count).map { CMTime(seconds: Double($0) / Double(fps), preferredTimescale: 600) }
        var last: CGImage?
        for await result in generator.images(for: times) {
            if let img = try? result.image { last = img }
            if let frame = last { CGImageDestinationAddImage(dest, frame, frameProps as CFDictionary) }
        }
        guard CGImageDestinationFinalize(dest) else { throw GIFError.cannotFinalize }
    }

    /// First frame of a video or GIF, used as the Quick Access thumbnail.
    static func posterFrame(_ url: URL) async -> CGImage? {
        if url.pathExtension.lowercased() == "gif" {
            guard let src = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
            return CGImageSourceCreateImageAtIndex(src, 0, nil)
        }
        let generator = AVAssetImageGenerator(asset: AVURLAsset(url: url))
        generator.appliesPreferredTrackTransform = true
        return try? await generator.image(at: .zero).image
    }

    static func blankImage() -> CGImage {
        let ctx = CGContext(data: nil, width: 16, height: 9, bitsPerComponent: 8, bytesPerRow: 0,
                            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        ctx.setFillColor(CGColor(gray: 0.2, alpha: 1))
        ctx.fill(CGRect(x: 0, y: 0, width: 16, height: 9))
        return ctx.makeImage()!
    }
}
