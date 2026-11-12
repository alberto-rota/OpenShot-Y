import AppKit
import CoreImage
import CoreImage.CIFilterBuiltins
import Vision

/// Finds sensitive text (emails, keys, card numbers…) with on-device OCR and hides it.
/// Nothing leaves the Mac: Vision runs locally.
enum Redactor {
    enum Category: String, CaseIterable, Identifiable {
        case email, phone, card, iban, ip, secret, token

        var id: String { rawValue }

        var label: String {
            switch self {
            case .email: return "Email addresses"
            case .phone: return "Phone numbers"
            case .card: return "Credit card numbers"
            case .iban: return "IBANs"
            case .ip: return "IP addresses"
            case .secret: return "API keys, tokens & passwords"
            case .token: return "Other long random strings"
            }
        }

        var short: String {
            switch self {
            case .email: return "email"
            case .phone: return "phone number"
            case .card: return "card number"
            case .iban: return "IBAN"
            case .ip: return "IP address"
            case .secret: return "secret"
            case .token: return "token"
            }
        }

        var prefKey: String { "redact.\(rawValue)" }
    }

    enum Style: String, CaseIterable, Identifiable {
        case box, pixelate, blur   // box first: the only style that can't be reversed
        var id: String { rawValue }
        var label: String {
            switch self {
            case .box: return "Black box"
            case .pixelate: return "Pixelate"
            case .blur: return "Blur"
            }
        }
    }

    struct Finding {
        let category: Category
        let text: String
        /// Image pixel coordinates, top-left origin.
        let rect: CGRect
    }

    // MARK: Patterns

    private struct Pattern {
        let category: Category
        let regex: NSRegularExpression
        /// Capture group to redact (0 = whole match).
        let group: Int
        let validate: ((String) -> Bool)?
    }

    private static func re(_ p: String, _ opts: NSRegularExpression.Options = []) -> NSRegularExpression {
        try! NSRegularExpression(pattern: p, options: opts)
    }

    private static let patterns: [Pattern] = [
        // Labelled secrets first: "password: hunter2", "API_KEY=abc…" → redact only the value.
        Pattern(category: .secret,
                regex: re(#"\b(?:api[_\- ]?key|client[_\- ]?secret|secret(?:[_\- ]?key)?|access[_\- ]?token|auth[_\- ]?token|token|passw(?:or)?d|pwd|private[_\- ]?key)\b\s*[:=]\s*["']?([^\s"']{6,})"#, .caseInsensitive),
                group: 1, validate: nil),
        Pattern(category: .secret, regex: re(#"\bBearer\s+([A-Za-z0-9._~+/\-]{16,}=*)"#), group: 1, validate: nil),
        Pattern(category: .secret, regex: re(
            #"\b(?:sk-(?:proj-|ant-)?[A-Za-z0-9_\-]{16,}|[sr]k_(?:live|test)_[A-Za-z0-9]{16,}|pk_(?:live|test)_[A-Za-z0-9]{16,}|gh[pousr]_[A-Za-z0-9]{20,}|github_pat_[A-Za-z0-9_]{20,}|glpat-[A-Za-z0-9_\-]{20,}|xox[abprs]-[A-Za-z0-9\-]{10,}|AKIA[0-9A-Z]{16}|AIza[0-9A-Za-z_\-]{35}|SG\.[A-Za-z0-9_\-]{16,}\.[A-Za-z0-9_\-]{16,}|npm_[A-Za-z0-9]{36})"#),
            group: 0, validate: nil),
        // JWT
        Pattern(category: .secret, regex: re(#"\beyJ[A-Za-z0-9_\-]{8,}\.[A-Za-z0-9_\-]{8,}\.[A-Za-z0-9_\-]{6,}"#), group: 0, validate: nil),
        Pattern(category: .email, regex: re(#"[A-Za-z0-9._%+\-]+@[A-Za-z0-9.\-]+\.[A-Za-z]{2,}"#), group: 0, validate: nil),
        Pattern(category: .iban, regex: re(#"\b[A-Z]{2}\d{2}(?: ?[A-Z0-9]{4}){2,7}(?: ?[A-Z0-9]{1,4})?\b"#), group: 0, validate: ibanValid),
        Pattern(category: .card, regex: re(#"\b(?:\d[ \-]?){12,18}\d\b"#), group: 0, validate: luhnValid),
        Pattern(category: .ip, regex: re(#"\b(?:(?:25[0-5]|2[0-4]\d|1?\d?\d)\.){3}(?:25[0-5]|2[0-4]\d|1?\d?\d)\b"#), group: 0,
                validate: { !$0.hasPrefix("127.") && $0 != "0.0.0.0" }),
        Pattern(category: .phone, regex: re(#"(?<![\w.])(?:\+\d{1,3}[ .\-]?)?(?:\(\d{1,4}\)[ .\-]?)?\d{2,4}(?:[ .\-]?\d{2,4}){2,4}(?![\w.])"#),
                group: 0, validate: phoneValid),
        // Long random-looking strings (mixed letters + digits, 24+ chars), e.g. unprefixed keys or hashes.
        Pattern(category: .token, regex: re(#"(?<![A-Za-z0-9])[A-Za-z0-9_\-+/]{24,}={0,2}(?![A-Za-z0-9])"#), group: 0, validate: looksRandom),
    ]

    private static func digits(_ s: String) -> [Int] { s.compactMap { $0.wholeNumberValue } }

    static func luhnValid(_ s: String) -> Bool {
        let d = digits(s)
        guard (13...19).contains(d.count) else { return false }
        var sum = 0
        for (i, n) in d.reversed().enumerated() {
            if i % 2 == 1 { let x = n * 2; sum += x > 9 ? x - 9 : x } else { sum += n }
        }
        return sum % 10 == 0
    }

    static func ibanValid(_ s: String) -> Bool {
        let c = s.replacingOccurrences(of: " ", with: "").uppercased()
        guard (15...34).contains(c.count) else { return false }
        let rearranged = c.dropFirst(4) + c.prefix(4)
        var rem = 0
        for ch in rearranged {
            let v: Int
            if let n = ch.wholeNumberValue { v = n } else if let a = ch.asciiValue, (65...90).contains(a) { v = Int(a) - 55 } else { return false }
            for digit in String(v) { rem = (rem * 10 + digit.wholeNumberValue!) % 97 }
        }
        return rem == 1
    }

    static func phoneValid(_ s: String) -> Bool {
        let d = digits(s)
        guard (9...15).contains(d.count) else { return false }
        // Not a date/time or version-like string, and not a card number.
        if s.range(of: #"^\d{4}[\-.]\d{2}[\-.]\d{2}"#, options: .regularExpression) != nil { return false }
        if luhnValid(s) && d.count >= 13 { return false }
        return s.hasPrefix("+") || s.hasPrefix("(") || s.contains(" ") || s.contains("-") || d.count >= 10
    }

    static func looksRandom(_ s: String) -> Bool {
        let letters = s.filter(\.isLetter).count, nums = s.filter(\.isNumber).count
        guard letters >= 4, nums >= 4 else { return false }
        // Long words joined by dashes/underscores (file-names-like-this) aren't secrets.
        let parts = s.split(whereSeparator: { $0 == "-" || $0 == "_" || $0 == "/" })
        if parts.count > 1 && parts.allSatisfy({ $0.allSatisfy(\.isLetter) || $0.count < 6 }) { return false }
        let upper = s.filter(\.isUppercase).count, lower = s.filter(\.isLowercase).count
        return (upper > 0 && lower > 0) || s.allSatisfy(\.isHexDigit)
    }

    // MARK: Detection

    static func enabledCategories() -> Set<Category> {
        Set(Category.allCases.filter { UserDefaults.standard.object(forKey: $0.prefKey) as? Bool ?? true })
    }

    /// Runs OCR and returns every sensitive match, in image pixel coordinates (top-left origin).
    static func detect(in image: CGImage, categories: Set<Category> = enabledCategories()) async -> [Finding] {
        await Task.detached(priority: .userInitiated) { () -> [Finding] in
            let request = VNRecognizeTextRequest()
            request.recognitionLevel = .accurate
            request.usesLanguageCorrection = false      // would "fix" keys and emails into words
            request.automaticallyDetectsLanguage = true
            let handler = VNImageRequestHandler(cgImage: image, options: [:])
            do { try handler.perform([request]) } catch { return [] }

            let w = CGFloat(image.width), h = CGFloat(image.height)
            var out: [Finding] = []
            for obs in request.results ?? [] {
                guard let cand = obs.topCandidates(1).first else { continue }
                let line = cand.string
                let ns = line as NSString
                var taken: [NSRange] = []
                for p in patterns where categories.contains(p.category) {
                    for m in p.regex.matches(in: line, range: NSRange(location: 0, length: ns.length)) {
                        let r = m.range(at: p.group)
                        guard r.location != NSNotFound, r.length > 0,
                              !taken.contains(where: { NSIntersectionRange($0, r).length > 0 }) else { continue }
                        let text = ns.substring(with: r)
                        if let v = p.validate, !v(text) { continue }
                        guard let box = subBox(cand, line: ns, range: r) else { continue }
                        taken.append(r)
                        let rect = CGRect(x: box.minX * w, y: (1 - box.maxY) * h, width: box.width * w, height: box.height * h)
                        out.append(Finding(category: p.category, text: text, rect: rect))
                    }
                }
            }
            return out
        }.value
    }

    /// Normalized box for a substring. Vision measures whole words, so when the match is only part of a word
    /// (e.g. the key in "API_KEY=sk-…"), slice the word's box by character position.
    private static func subBox(_ cand: VNRecognizedText, line ns: NSString, range r: NSRange) -> CGRect? {
        // Expand to the surrounding whitespace-delimited word(s).
        var start = r.location, end = r.location + r.length
        let ws = CharacterSet.whitespaces
        func isSpace(_ i: Int) -> Bool { ns.substring(with: NSRange(location: i, length: 1)).unicodeScalars.allSatisfy(ws.contains) }
        while start > 0, !isSpace(start - 1) { start -= 1 }
        while end < ns.length, !isSpace(end) { end += 1 }
        let word = NSRange(location: start, length: end - start)
        guard let wordRange = Range(word, in: ns as String),
              let box = try? cand.boundingBox(for: wordRange)?.boundingBox else { return nil }
        guard word.length > r.length else { return box }
        // Proportional slice, widened by half a character each side to absorb proportional-font error.
        let perChar = box.width / CGFloat(word.length)
        let x0 = box.minX + perChar * (CGFloat(r.location - start) - 0.5)
        let x1 = box.minX + perChar * (CGFloat(r.location + r.length - start) + 0.5)
        return CGRect(x: max(box.minX, x0), y: box.minY, width: min(box.maxX, x1) - max(box.minX, x0), height: box.height)
    }

    /// Slightly enlarged and clamped rect, so glyph edges don't peek out.
    static func padded(_ r: CGRect, scale: CGFloat, in bounds: CGRect) -> CGRect {
        r.insetBy(dx: -3 * scale, dy: -2 * scale).integral.intersection(bounds)
    }

    /// e.g. "2 emails, 1 secret"
    static func summary(_ findings: [Finding]) -> String {
        var counts: [Category: Int] = [:]
        for f in findings { counts[f.category, default: 0] += 1 }
        return Category.allCases.compactMap { c in
            guard let n = counts[c] else { return nil }
            return "\(n) \(c.short)\(n == 1 ? "" : "s")"
        }.joined(separator: ", ")
    }

    // MARK: Burn-in (automatic mode)

    /// Permanently hides the findings in the image.
    static func burn(_ findings: [Finding], into image: CGImage, scale: CGFloat, style: Style) -> CGImage {
        guard !findings.isEmpty else { return image }
        let w = image.width, h = image.height
        let bounds = CGRect(x: 0, y: 0, width: w, height: h)
        guard let cs = CGColorSpace(name: CGColorSpace.sRGB),
              let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0, space: cs,
                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return image }
        ctx.draw(image, in: bounds)
        let ci = CIContext()
        for f in findings {
            let r = padded(f.rect, scale: scale, in: bounds)
            guard r.width >= 2, r.height >= 2 else { continue }
            let dest = CGRect(x: r.minX, y: CGFloat(h) - r.maxY, width: r.width, height: r.height)   // CG bottom-left
            switch style {
            case .box:
                ctx.setFillColor(NSColor.black.cgColor)
                ctx.fill(dest)
            case .pixelate, .blur:
                guard let crop = image.cropping(to: r) else { continue }
                let input = CIImage(cgImage: crop)
                let output: CIImage?
                if style == .pixelate {
                    let fl = CIFilter.pixellate()
                    fl.inputImage = input.clampedToExtent()
                    fl.scale = Float(max(6, min(r.height / 2, 12 * scale)))
                    fl.center = .zero
                    output = fl.outputImage?.cropped(to: input.extent)
                } else {
                    let fl = CIFilter.gaussianBlur()
                    fl.inputImage = input.clampedToExtent()
                    fl.radius = Float(max(6, r.height / 3))
                    output = fl.outputImage?.cropped(to: input.extent)
                }
                if let output, let cg = ci.createCGImage(output, from: input.extent) { ctx.draw(cg, in: dest) }
            }
        }
        return ctx.makeImage() ?? image
    }
}
