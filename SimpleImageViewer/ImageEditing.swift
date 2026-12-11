import AppKit
import CoreImage
import ImageIO
import UniformTypeIdentifiers
import Vision

/// Geometric / color ops. Replay on a full-resolution decode when saving
/// so the on-screen display-sized bitmap is never written back to disk.
enum ImageOp: Equatable {
    case rotateLeft
    case rotateRight
    case flipHorizontal
    case flipVertical
    /// Normalized crop in image space, origin bottom-left, 0…1.
    case crop(CGRect)
    case color(ColorAdjust)
    case resize(width: Int, height: Int)
    case removeBackground

    var swapsDimensions: Bool {
        switch self {
        case .rotateLeft, .rotateRight, .crop, .resize: return true
        case .flipHorizontal, .flipVertical, .color, .removeBackground: return false
        }
    }
}

/// Preview-style Adjust Color. Identity values leave the image unchanged.
struct ColorAdjust: Equatable {
    var exposure: Double = 0
    var contrast: Double = 1
    var brightness: Double = 0
    var saturation: Double = 1
    var highlights: Double = 1
    var shadows: Double = 0
    var temperature: Double = 0
    var tint: Double = 0
    var sepia: Double = 0
    var sharpness: Double = 0
    var autoLevels: Bool = false

    var isIdentity: Bool { self == ColorAdjust() }
}

enum ImageEditError: Error {
    case noCGImage
    case loadFailed
    case writeFailed
}

enum ImageEditing {
    /// Highest ImageIO quality. Used only for JPEG and HEIC, which cannot be lossless.
    static let maximumLossyQuality: CGFloat = 1.0
    /// Long enough for a letter-size page at ~300 dpi without decoding 50MP RAW-ish stills.
    static let printMaxPixelSize = 4096

    static let exportTypes: [UTType] = convertFormats.map(\.utType)

    enum ConvertFormat: CaseIterable {
        case png
        case tiff
        case bmp
        case webp
        case jpeg
        case heic

        /// Pixel values are stored without a second lossy compression.
        var isLossless: Bool {
            switch self {
            case .png, .tiff, .bmp, .webp: return true
            case .jpeg, .heic: return false
            }
        }

        var fileExtension: String {
            switch self {
            case .png: return "png"
            case .tiff: return "tiff"
            case .bmp: return "bmp"
            case .webp: return "webp"
            case .jpeg: return "jpg"
            case .heic: return "heic"
            }
        }

        var utType: UTType {
            switch self {
            case .png: return .png
            case .tiff: return .tiff
            case .bmp: return UTType("com.microsoft.bmp") ?? .bmp
            case .webp: return .webP
            case .jpeg: return .jpeg
            case .heic: return UTType.heic
            }
        }

        func menuTitle(chinese: Bool) -> String {
            switch self {
            case .png: return chinese ? "PNG（无损）" : "PNG (lossless)"
            case .tiff: return chinese ? "TIFF（无损）" : "TIFF (lossless)"
            case .bmp: return chinese ? "BMP（无损）" : "BMP (lossless)"
            case .webp: return chinese ? "WebP（无损）" : "WebP (lossless)"
            case .jpeg: return chinese ? "JPEG（最高质量）" : "JPEG (maximum quality)"
            case .heic: return chinese ? "HEIC（最高质量）" : "HEIC (maximum quality)"
            }
        }
    }

    static let convertFormats: [ConvertFormat] = ConvertFormat.allCases

    static func apply(_ ops: [ImageOp], to image: NSImage) -> NSImage {
        guard !ops.isEmpty, var cg = ImageLoader.cgImage(from: image) else { return image }
        for op in ops {
            guard let next = apply(op, to: cg) else { break }
            cg = next
        }
        return ImageLoader.image(from: cg)
    }

    static func apply(_ op: ImageOp, to image: CGImage) -> CGImage? {
        switch op {
        case .color(let adjust):
            return applyColor(adjust, to: image)
        case .crop(let frac):
            return applyCrop(frac, to: image)
        case .resize(let width, let height):
            return applyResize(to: image, width: width, height: height)
        case .removeBackground:
            return applyRemoveBackground(to: image) ?? image
        case .rotateLeft, .rotateRight, .flipHorizontal, .flipVertical:
            break
        }

        let width = image.width
        let height = image.height
        let canvas: (width: Int, height: Int)
        switch op {
        case .rotateLeft, .rotateRight:
            canvas = (height, width)
        default:
            canvas = (width, height)
        }

        guard let ctx = makeContext(width: canvas.width, height: canvas.height, matching: image) else {
            return nil
        }

        switch op {
        case .rotateRight:
            // Clockwise on screen (AppKit y-up): top of the photo moves to the right.
            ctx.translateBy(x: 0, y: CGFloat(width))
            ctx.rotate(by: -.pi / 2)
        case .rotateLeft:
            ctx.translateBy(x: CGFloat(height), y: 0)
            ctx.rotate(by: .pi / 2)
        case .flipHorizontal:
            ctx.translateBy(x: CGFloat(width), y: 0)
            ctx.scaleBy(x: -1, y: 1)
        case .flipVertical:
            ctx.translateBy(x: 0, y: CGFloat(height))
            ctx.scaleBy(x: 1, y: -1)
        case .crop, .color, .resize, .removeBackground:
            break
        }

        ctx.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
        return ctx.makeImage()
    }

    /// ImageIO thumbnail with transform so EXIF orientation is already baked into pixels.
    static func loadOriented(from url: URL, maxPixelSize: Int) -> NSImage? {
        ImageLoader.load(from: url, maxPixelSize: maxPixelSize)
    }

    static func loadOrientedFullResolution(from url: URL) -> NSImage? {
        ImageLoader.load(from: url, maxPixelSize: 1_000_000)
    }

    static func writableType(for url: URL) -> UTType? {
        switch url.pathExtension.lowercased() {
        case "jpg", "jpeg", "jpe", "jfif":
            return .jpeg
        case "png":
            return .png
        case "tif", "tiff":
            return .tiff
        case "heic", "heif":
            return UTType("public.heic") ?? UTType("public.heif")
        case "bmp", "dib":
            return UTType("com.microsoft.bmp") ?? .bmp
        case "webp":
            return .webP
        default:
            return nil
        }
    }

    static func normalizedWriteType(_ type: UTType) -> UTType {
        if type.conforms(to: .jpeg) { return .jpeg }
        if type.conforms(to: .png) { return .png }
        if type.conforms(to: .tiff) { return .tiff }
        if type.conforms(to: .webP) { return .webP }
        if type.identifier == "public.heic" || type.identifier == "public.heif" {
            return .heic
        }
        if type.identifier == "com.microsoft.bmp" { return UTType("com.microsoft.bmp") ?? .bmp }
        return .png
    }

    /// PNG, TIFF (LZW), BMP, and WebP are lossless. JPEG and HEIC stay at quality 1.0.
    static func destinationProperties(for type: UTType) -> [CFString: Any] {
        if type.conforms(to: .tiff) {
            return [
                kCGImagePropertyTIFFDictionary: [
                    kCGImagePropertyTIFFCompression: 5
                ]
            ]
        }
        if type.conforms(to: .webP) {
            return [
                "{WebP}" as CFString: [
                    "Lossless": true
                ]
            ]
        }
        if type.conforms(to: .jpeg) || type.identifier == "public.heic" || type.identifier == "public.heif" {
            return [kCGImageDestinationLossyCompressionQuality: NSNumber(value: 1.0)]
        }
        return [:]
    }

    /// JPEG and HEIC encoders reject alpha, float, and wide bit depths. Draw 1:1 into 8-bit RGB.
    static func imageReadyToEncode(_ image: CGImage, type: UTType) -> CGImage {
        let lossy = type.conforms(to: .jpeg) || type.identifier == "public.heic" || type.identifier == "public.heif"
        guard lossy else { return image }
        let width = image.width
        let height = image.height
        guard width > 0, height > 0 else { return image }
        let space = image.colorSpace.flatMap { $0.model == .rgb ? $0 : nil } ?? CGColorSpaceCreateDeviceRGB()
        guard let ctx = CGContext(
            data: nil,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: space,
            bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
        ) else { return image }
        ctx.interpolationQuality = .none
        ctx.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1))
        ctx.fill(CGRect(x: 0, y: 0, width: width, height: height))
        ctx.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
        return ctx.makeImage() ?? image
    }

    /// Reload the original file at full resolution, replay `ops` and markup, write atomically.
    static func saveFullResolution(
        from source: URL,
        ops: [ImageOp],
        markup: [MarkupItem] = [],
        to destination: URL,
        type: UTType
    ) throws {
        if ops.isEmpty && markup.isEmpty && sameContainer(source, type: type) {
            if source.standardizedFileURL.path != destination.standardizedFileURL.path {
                try copyOriginalFile(from: source, to: destination)
            }
            return
        }
        guard var cg = loadFullCGImage(from: source) else {
            throw ImageEditError.loadFailed
        }
        for op in ops {
            guard let next = apply(op, to: cg) else { throw ImageEditError.noCGImage }
            cg = next
        }
        if !markup.isEmpty, let baked = ImageMarkup.bake(markup, onto: cg) {
            cg = baked
        }
        try write(cg, to: destination, type: type)
    }

    /// Full pixels, EXIF orientation applied, no screen-sized downsample.
    static func loadFullCGImage(from url: URL) -> CGImage? {
        let sourceOptions: [CFString: Any] = [
            kCGImageSourceShouldCache: false,
            kCGImageSourceShouldAllowFloat: true
        ]
        guard let source = CGImageSourceCreateWithURL(url as CFURL, sourceOptions as CFDictionary) else {
            return nil
        }
        let props = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any]
        let width = (props?[kCGImagePropertyPixelWidth] as? NSNumber)?.intValue ?? 0
        let height = (props?[kCGImagePropertyPixelHeight] as? NSNumber)?.intValue ?? 0
        let longest = max(width, height, 1)
        let oriented: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceShouldAllowFloat: true,
            kCGImageSourceThumbnailMaxPixelSize: longest
        ]
        if let image = CGImageSourceCreateThumbnailAtIndex(source, 0, oriented as CFDictionary),
           max(image.width, image.height) >= longest {
            return image
        }
        return CGImageSourceCreateImageAtIndex(source, 0, [
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceShouldAllowFloat: true
        ] as CFDictionary)
    }

    static func sameContainer(_ source: URL, type: UTType) -> Bool {
        guard let existing = writableType(for: source) else { return false }
        return normalizedWriteType(existing).identifier == normalizedWriteType(type).identifier
    }

    static func copyOriginalFile(from source: URL, to destination: URL) throws {
        if source.standardizedFileURL.path == destination.standardizedFileURL.path { return }
        let tmp = destination.deletingLastPathComponent()
            .appendingPathComponent(".\(destination.lastPathComponent).flip-tmp-\(UUID().uuidString)")
        try FileManager.default.copyItem(at: source, to: tmp)
        if FileManager.default.fileExists(atPath: destination.path) {
            _ = try FileManager.default.replaceItemAt(destination, withItemAt: tmp)
        } else {
            try FileManager.default.moveItem(at: tmp, to: destination)
        }
    }

    static func write(_ image: CGImage, to url: URL, type: UTType) throws {
        let directory = url.deletingLastPathComponent()
        let ext = url.pathExtension.isEmpty ? "img" : url.pathExtension
        let tmp = directory.appendingPathComponent(".flip-\(UUID().uuidString).\(ext)")
        let encoded = imageReadyToEncode(image, type: type)
        guard finalize(encoded, to: tmp, type: type, properties: destinationProperties(for: type))
                || finalize(encoded, to: tmp, type: type, properties: [:]) else {
            try? FileManager.default.removeItem(at: tmp)
            throw ImageEditError.writeFailed
        }

        let fm = FileManager.default
        do {
            if fm.fileExists(atPath: url.path) {
                _ = try fm.replaceItemAt(url, withItemAt: tmp)
            } else {
                try fm.moveItem(at: tmp, to: url)
            }
        } catch {
            try? fm.removeItem(at: tmp)
            throw error
        }
    }

    private static func finalize(_ image: CGImage, to url: URL, type: UTType, properties: [CFString: Any]) -> Bool {
        guard let dest = CGImageDestinationCreateWithURL(url as CFURL, type.identifier as CFString, 1, nil) else {
            return false
        }
        CGImageDestinationAddImage(dest, image, properties as CFDictionary)
        if CGImageDestinationFinalize(dest) { return true }
        try? FileManager.default.removeItem(at: url)
        return false
    }

    /// Print sheet matches Preview: system panel plus the Preview section
    /// (auto rotate, scale to fit / fill paper, copies per page). One image has
    /// no thumbnail sidebar, so the “Select pages from the sidebar” row is omitted.
    @MainActor
    static func printImage(_ image: NSImage, jobTitle: String) {
        let accessory = PreviewStylePrintAccessory()
        let view = PreviewStylePrintView(image: image, accessory: accessory)
        let info = NSPrintInfo.shared.copy() as! NSPrintInfo
        info.horizontalPagination = .clip
        info.verticalPagination = .clip
        info.isHorizontallyCentered = true
        info.isVerticallyCentered = true
        info.leftMargin = 0
        info.rightMargin = 0
        info.topMargin = 0
        info.bottomMargin = 0
        let pixels = ImageLoader.pixelSize(of: image)
        info.orientation = pixels.width >= pixels.height ? .landscape : .portrait
        view.frame = NSRect(origin: .zero, size: info.paperSize)

        let operation = NSPrintOperation(view: view, printInfo: info)
        operation.jobTitle = jobTitle
        operation.showsPrintPanel = true
        operation.showsProgressPanel = true
        var options = operation.printPanel.options
        options.remove(.showsPrintSelection)
        operation.printPanel.options = options
        operation.printPanel.addAccessoryController(accessory)
        operation.run()
    }

    private static let ciContext = CIContext(options: [.useSoftwareRenderer: false])

    static func sourceProperties(for url: URL) -> [CFString: Any]? {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        guard let src = CGImageSourceCreateWithURL(url as CFURL, [kCGImageSourceShouldCache: false] as CFDictionary) else {
            return nil
        }
        return CGImageSourceCopyPropertiesAtIndex(src, 0, nil) as? [CFString: Any]
    }

    /// EXIF / TIFF / DPI pulled from the original file (not the display bitmap).
    struct SourceDetails {
        var dpiX: Double?
        var dpiY: Double?
        var profile: String?
        var make: String?
        var model: String?
        var lens: String?
        var fNumber: Double?
        var exposureTime: Double?
        var iso: Int?
        var focalLength: Double?
        var captured: Date?
    }

    static func sourceDetails(for url: URL) -> SourceDetails? {
        guard let props = sourceProperties(for: url) else { return nil }
        var info = SourceDetails()
        info.dpiX = doubleValue(props[kCGImagePropertyDPIWidth])
        info.dpiY = doubleValue(props[kCGImagePropertyDPIHeight])
        info.profile = props[kCGImagePropertyProfileName] as? String
        if let tiff = props[kCGImagePropertyTIFFDictionary] as? [CFString: Any] {
            info.make = tiff[kCGImagePropertyTIFFMake] as? String
            info.model = tiff[kCGImagePropertyTIFFModel] as? String
        }
        if let exif = props[kCGImagePropertyExifDictionary] as? [CFString: Any] {
            info.lens = exif["LensModel" as CFString] as? String
            info.fNumber = doubleValue(exif[kCGImagePropertyExifFNumber])
            info.exposureTime = doubleValue(exif[kCGImagePropertyExifExposureTime])
            info.focalLength = doubleValue(exif[kCGImagePropertyExifFocalLength])
            if let isoList = exif[kCGImagePropertyExifISOSpeedRatings] as? [Any], let first = isoList.first {
                info.iso = intValue(first)
            }
            if let raw = exif[kCGImagePropertyExifDateTimeOriginal] as? String {
                info.captured = parseEXIFDate(raw)
            }
        }
        if info.captured == nil, let tiff = props[kCGImagePropertyTIFFDictionary] as? [CFString: Any],
           let raw = tiff[kCGImagePropertyTIFFDateTime] as? String {
            info.captured = parseEXIFDate(raw)
        }
        return info
    }

    private static func doubleValue(_ raw: Any?) -> Double? {
        if let n = raw as? NSNumber { return n.doubleValue }
        if let s = raw as? String { return Double(s) }
        return nil
    }

    private static func intValue(_ raw: Any?) -> Int? {
        if let n = raw as? NSNumber { return n.intValue }
        if let s = raw as? String { return Int(s) }
        return nil
    }

    private static func parseEXIFDate(_ raw: String) -> Date? {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone.current
        formatter.dateFormat = "yyyy:MM:dd HH:mm:ss"
        return formatter.date(from: raw)
    }

    private static func applyRemoveBackground(to image: CGImage) -> CGImage? {
        let handler = VNImageRequestHandler(cgImage: image, options: [:])
        let request = VNGenerateForegroundInstanceMaskRequest()
        do {
            try handler.perform([request])
            guard let observation = request.results?.first, !observation.allInstances.isEmpty else { return nil }
            let buffer = try observation.generateScaledMaskForImage(forInstances: observation.allInstances, from: handler)
            let mask = CIImage(cvPixelBuffer: buffer)
            let color = CIImage(cgImage: image)
            let cutout = color.applyingFilter("CIBlendWithMask", parameters: [kCIInputMaskImageKey: mask])
            return ciContext.createCGImage(cutout, from: color.extent)
        } catch {
            return nil
        }
    }

    private static func applyCrop(_ frac: CGRect, to image: CGImage) -> CGImage? {
        let normalized = frac.standardized
        guard normalized.width > 0.002, normalized.height > 0.002 else { return image }
        let w = CGFloat(image.width)
        let h = CGFloat(image.height)
        let pixel = CGRect(
            x: normalized.minX * w,
            y: (1 - normalized.maxY) * h,
            width: normalized.width * w,
            height: normalized.height * h
        ).integral
        guard pixel.width >= 1, pixel.height >= 1 else { return image }
        return image.cropping(to: pixel) ?? image
    }

    private static func applyResize(to image: CGImage, width: Int, height: Int) -> CGImage? {
        let w = max(1, width)
        let h = max(1, height)
        guard let ctx = makeContext(width: w, height: h, matching: image) else { return nil }
        ctx.interpolationQuality = .high
        ctx.draw(image, in: CGRect(x: 0, y: 0, width: w, height: h))
        return ctx.makeImage()
    }

    private static func applyColor(_ adjust: ColorAdjust, to image: CGImage) -> CGImage? {
        guard !adjust.isIdentity else { return image }
        var current = CIImage(cgImage: image)
        if adjust.autoLevels {
            for filter in current.autoAdjustmentFilters(options: [.enhance: true]) {
                filter.setValue(current, forKey: kCIInputImageKey)
                if let out = filter.outputImage { current = out }
            }
        }
        if abs(adjust.exposure) > 0.0001, let filter = CIFilter(name: "CIExposureAdjust") {
            filter.setValue(current, forKey: kCIInputImageKey)
            filter.setValue(adjust.exposure, forKey: kCIInputEVKey)
            if let out = filter.outputImage { current = out }
        }
        if abs(adjust.contrast - 1) > 0.0001 || abs(adjust.saturation - 1) > 0.0001 || abs(adjust.brightness) > 0.0001,
           let filter = CIFilter(name: "CIColorControls") {
            filter.setValue(current, forKey: kCIInputImageKey)
            filter.setValue(adjust.contrast, forKey: kCIInputContrastKey)
            filter.setValue(adjust.saturation, forKey: kCIInputSaturationKey)
            filter.setValue(adjust.brightness, forKey: kCIInputBrightnessKey)
            if let out = filter.outputImage { current = out }
        }
        if abs(adjust.highlights - 1) > 0.0001 || abs(adjust.shadows) > 0.0001,
           let filter = CIFilter(name: "CIHighlightShadowAdjust") {
            filter.setValue(current, forKey: kCIInputImageKey)
            filter.setValue(adjust.highlights, forKey: "inputHighlightAmount")
            filter.setValue(adjust.shadows, forKey: "inputShadowAmount")
            if let out = filter.outputImage { current = out }
        }
        if abs(adjust.temperature) > 0.0001 || abs(adjust.tint) > 0.0001,
           let filter = CIFilter(name: "CITemperatureAndTint") {
            filter.setValue(current, forKey: kCIInputImageKey)
            filter.setValue(CIVector(x: 6500, y: 0), forKey: "inputNeutral")
            filter.setValue(
                CIVector(x: 6500 - adjust.temperature * 1800, y: adjust.tint * 80),
                forKey: "inputTargetNeutral"
            )
            if let out = filter.outputImage { current = out }
        }
        if adjust.sepia > 0.0001, let filter = CIFilter(name: "CISepiaTone") {
            filter.setValue(current, forKey: kCIInputImageKey)
            filter.setValue(adjust.sepia, forKey: kCIInputIntensityKey)
            if let out = filter.outputImage { current = out }
        }
        if adjust.sharpness > 0.0001, let filter = CIFilter(name: "CISharpenLuminance") {
            filter.setValue(current, forKey: kCIInputImageKey)
            filter.setValue(adjust.sharpness, forKey: kCIInputSharpnessKey)
            if let out = filter.outputImage { current = out }
        }
        let extent = current.extent.integral
        return ciContext.createCGImage(current, from: extent) ?? image
    }

    private static func makeContext(width: Int, height: Int, matching image: CGImage) -> CGContext? {
        let bitmapInfo = CGImageAlphaInfo.premultipliedLast.rawValue
        let spaces: [CGColorSpace] = [image.colorSpace, CGColorSpaceCreateDeviceRGB()].compactMap { $0 }
        for space in spaces {
            if let ctx = CGContext(
                data: nil,
                width: width,
                height: height,
                bitsPerComponent: 8,
                bytesPerRow: 0,
                space: space,
                bitmapInfo: bitmapInfo
            ) {
                ctx.interpolationQuality = .none
                return ctx
            }
        }
        return nil
    }
}

/// Preview’s print-panel section: Auto Rotate, Scale to Fit, copies per page.
final class PreviewStylePrintAccessory: NSViewController, NSPrintPanelAccessorizing {
    @objc dynamic var autoRotate = true
    @objc dynamic var scaleToFit = true
    @objc dynamic var fillPaper = false
    @objc dynamic var scalePercent = 100.0
    @objc dynamic var copiesPerPage = 1

    private let entireButton = NSButton()
    private let fillButton = NSButton()
    private let percentField = NSTextField()
    private let percentLabel = NSTextField(labelWithString: "%")
    private let scaleCaption = NSTextField(labelWithString: "")

    private var chinese: Bool { LanguageManager.shared.resolved == .chineseSimplified }

    init() {
        super.init(nibName: nil, bundle: nil)
        title = chinese ? "预览" : "Preview"
    }

    required init?(coder: NSCoder) { nil }

    override func loadView() {
        // The print panel sizes this section from the view's frame, not Auto Layout.
        // A zero frame piles every control on the same line.
        let width: CGFloat = 360
        let rowHeight: CGFloat = 24
        let gap: CGFloat = 8
        let rows = 6
        let height = gap + CGFloat(rows) * (rowHeight + gap)
        let container = NSView(frame: NSRect(x: 0, y: 0, width: width, height: height))

        let rotate = NSButton(checkboxWithTitle: chinese ? "自动旋转" : "Auto Rotate", target: self, action: #selector(toggleRotate(_:)))
        rotate.state = .on
        let fit = NSButton(checkboxWithTitle: chinese ? "缩放以适合" : "Scale to Fit", target: self, action: #selector(toggleFit(_:)))
        fit.state = .on

        entireButton.setButtonType(.radio)
        entireButton.title = chinese ? "打印整个图像" : "Print Entire Image"
        entireButton.state = .on
        entireButton.target = self
        entireButton.action = #selector(chooseMode(_:))
        entireButton.tag = 0

        fillButton.setButtonType(.radio)
        fillButton.title = chinese ? "充满整页" : "Fill Entire Paper"
        fillButton.target = self
        fillButton.action = #selector(chooseMode(_:))
        fillButton.tag = 1

        scaleCaption.stringValue = chinese ? "缩放" : "Scale"
        scaleCaption.isBezeled = false
        scaleCaption.drawsBackground = false
        scaleCaption.isEditable = false
        percentField.stringValue = "100"
        percentField.target = self
        percentField.action = #selector(percentChanged(_:))
        percentField.isEditable = true
        percentField.alignment = .right
        let formatter = NumberFormatter()
        formatter.minimum = 1
        formatter.maximum = 1000
        formatter.allowsFloats = false
        percentField.formatter = formatter

        let copiesPopup = NSPopUpButton()
        for count in [1, 2, 4, 6, 9, 16] {
            copiesPopup.addItem(withTitle: "\(count)")
        }
        copiesPopup.target = self
        copiesPopup.action = #selector(copiesChanged(_:))
        let copiesCaption = NSTextField(labelWithString: chinese ? "每页份数" : "Copies per Page")

        var y = height - gap - rowHeight
        func row(_ item: NSView, x: CGFloat, itemWidth: CGFloat) {
            item.frame = NSRect(x: x, y: y, width: itemWidth, height: rowHeight)
            item.autoresizingMask = [.maxXMargin, .minYMargin]
            container.addSubview(item)
        }
        func nextRow() { y -= rowHeight + gap }

        row(rotate, x: 8, itemWidth: width - 16)
        nextRow()
        row(fit, x: 8, itemWidth: width - 16)
        nextRow()
        row(entireButton, x: 28, itemWidth: width - 36)
        nextRow()
        row(fillButton, x: 28, itemWidth: width - 36)
        nextRow()
        row(scaleCaption, x: 8, itemWidth: 48)
        percentField.frame = NSRect(x: 64, y: y, width: 64, height: rowHeight)
        percentField.autoresizingMask = [.maxXMargin, .minYMargin]
        container.addSubview(percentField)
        percentLabel.frame = NSRect(x: 132, y: y, width: 24, height: rowHeight)
        percentLabel.autoresizingMask = [.maxXMargin, .minYMargin]
        container.addSubview(percentLabel)
        nextRow()
        row(copiesCaption, x: 8, itemWidth: 88)
        copiesPopup.frame = NSRect(x: 100, y: y, width: 72, height: rowHeight)
        copiesPopup.autoresizingMask = [.maxXMargin, .minYMargin]
        container.addSubview(copiesPopup)

        view = container
        preferredContentSize = container.frame.size
        updateEnabledState()
    }

    func keyPathsForValuesAffectingPreview() -> Set<String> {
        ["autoRotate", "scaleToFit", "fillPaper", "scalePercent", "copiesPerPage"]
    }

    func localizedSummaryItems() -> [[NSPrintPanel.AccessorySummaryKey: String]] {
        let description: String
        if scaleToFit {
            description = fillPaper
                ? (chinese ? "充满整页" : "Fill Entire Paper")
                : (chinese ? "打印整个图像" : "Print Entire Image")
        } else {
            description = "\(Int(scalePercent))%"
        }
        return [[
            .itemName: chinese ? "缩放" : "Scale",
            .itemDescription: description,
        ]]
    }

    @objc private func toggleRotate(_ sender: NSButton) {
        autoRotate = sender.state == .on
    }

    @objc private func toggleFit(_ sender: NSButton) {
        scaleToFit = sender.state == .on
        updateEnabledState()
    }

    @objc private func chooseMode(_ sender: NSButton) {
        fillPaper = sender.tag == 1
        entireButton.state = fillPaper ? .off : .on
        fillButton.state = fillPaper ? .on : .off
    }

    @objc private func percentChanged(_ sender: NSTextField) {
        scalePercent = sender.doubleValue > 0 ? sender.doubleValue : 100
    }

    @objc private func copiesChanged(_ sender: NSPopUpButton) {
        copiesPerPage = Int(sender.titleOfSelectedItem ?? "1") ?? 1
    }

    private func updateEnabledState() {
        entireButton.isEnabled = scaleToFit
        fillButton.isEnabled = scaleToFit
        percentField.isEnabled = !scaleToFit
        scaleCaption.textColor = scaleToFit ? .disabledControlTextColor : .labelColor
    }
}

/// One sheet. Scaling follows the Preview accessory so the left preview updates with it.
final class PreviewStylePrintView: NSView {
    let image: NSImage
    let accessory: PreviewStylePrintAccessory

    init(image: NSImage, accessory: PreviewStylePrintAccessory) {
        self.image = image
        self.accessory = accessory
        super.init(frame: .zero)
    }

    required init?(coder: NSCoder) { nil }

    override var isOpaque: Bool { true }

    override func knowsPageRange(_ range: NSRangePointer) -> Bool {
        range.pointee = NSRange(location: 1, length: 1)
        return true
    }

    override func rectForPage(_ page: Int) -> NSRect { bounds }

    override func draw(_ dirtyRect: NSRect) {
        NSColor.white.setFill()
        bounds.fill()
        let count = max(1, accessory.copiesPerPage)
        for cell in Self.cells(in: bounds, count: count) {
            drawImage(in: cell)
        }
    }

    private func drawImage(in cell: NSRect) {
        let pixels = ImageLoader.pixelSize(of: image)
        let pixelSize = NSSize(width: max(pixels.width, 1), height: max(pixels.height, 1))
        let imageLandscape = pixelSize.width >= pixelSize.height
        let cellLandscape = cell.width >= cell.height
        let rotate = accessory.autoRotate && imageLandscape != cellLandscape
        let fitting = rotate
            ? NSSize(width: pixelSize.height, height: pixelSize.width)
            : pixelSize

        let dest: NSRect
        if accessory.scaleToFit {
            let scale = accessory.fillPaper
                ? max(cell.width / fitting.width, cell.height / fitting.height)
                : min(cell.width / fitting.width, cell.height / fitting.height)
            let size = NSSize(width: fitting.width * scale, height: fitting.height * scale)
            dest = NSRect(
                x: cell.midX - size.width / 2,
                y: cell.midY - size.height / 2,
                width: size.width,
                height: size.height
            )
        } else {
            let factor = max(accessory.scalePercent, 1) / 100
            let drawn = NSSize(width: pixelSize.width * factor, height: pixelSize.height * factor)
            let size = rotate ? NSSize(width: drawn.height, height: drawn.width) : drawn
            dest = NSRect(
                x: cell.midX - size.width / 2,
                y: cell.midY - size.height / 2,
                width: size.width,
                height: size.height
            )
        }

        NSGraphicsContext.current?.saveGraphicsState()
        NSBezierPath(rect: cell).addClip()
        if rotate {
            let transform = NSAffineTransform()
            transform.translateX(by: dest.midX, yBy: dest.midY)
            transform.rotate(byDegrees: 90)
            transform.concat()
            let rotated = NSRect(x: -dest.height / 2, y: -dest.width / 2, width: dest.height, height: dest.width)
            image.draw(in: rotated, from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: true, hints: [.interpolation: NSImageInterpolation.high])
        } else {
            image.draw(in: dest, from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: true, hints: [.interpolation: NSImageInterpolation.high])
        }
        NSGraphicsContext.current?.restoreGraphicsState()
    }

    private static func cells(in paper: NSRect, count: Int) -> [NSRect] {
        let (columns, rows): (Int, Int) = switch count {
        case 2: (2, 1)
        case 4: (2, 2)
        case 6: (3, 2)
        case 9: (3, 3)
        case 16: (4, 4)
        default: (1, 1)
        }
        let cellWidth = paper.width / CGFloat(columns)
        let cellHeight = paper.height / CGFloat(rows)
        var rects: [NSRect] = []
        for index in 0..<min(count, columns * rows) {
            let column = index % columns
            let row = index / columns
            let cell = NSRect(
                x: paper.minX + CGFloat(column) * cellWidth,
                y: paper.maxY - CGFloat(row + 1) * cellHeight,
                width: cellWidth,
                height: cellHeight
            )
            rects.append(cell.insetBy(dx: min(6, cellWidth / 20), dy: min(6, cellHeight / 20)))
        }
        return rects
    }
}

