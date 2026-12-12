import CoreGraphics
import CoreMedia
import CoreVideo
import Darwin
import Foundation
import IOKit.hid
import ScreenCaptureKit

struct Failure: LocalizedError {
    let errorDescription: String?
    init(_ message: String) { errorDescription = message }
}

let help = """
f75-rgb — AULA F75 standard, macOS, câble USB en position filaire

  f75-rgb status
  f75-rgb ice [--seconds N]
  f75-rgb firewatch [--seconds N]  # Coucher de soleil orange et rouge
  f75-rgb demo [--seconds N]    # Aurore, vague rouge et comètes
  f75-rgb screen [--seconds N]  # Couleurs de tout l’écran principal
  f75-rgb solid RRGGBB [--seconds N]
  f75-rgb off [--seconds N]

Les effets sont actifs pendant l’exécution. Ctrl+C arrête le mode direct.
Sans --seconds, la commande continue jusqu’à Ctrl+C.
"""

func check(_ result: IOReturn, _ action: String) throws {
    guard result == kIOReturnSuccess else {
        throw Failure("\(action) : erreur IOKit \(String(format: "0x%08X", UInt32(bitPattern: result))).")
    }
}

func send(_ device: IOHIDDevice, _ bytes: [UInt8]) throws {
    let result = bytes.withUnsafeBufferPointer {
        IOHIDDeviceSetReport(device, kIOHIDReportTypeFeature, CFIndex(bytes[0]), $0.baseAddress!, $0.count)
    }
    try check(result, "Envoi du rapport RGB")
}

func control(_ device: IOHIDDevice, _ id: UInt8, _ payload: [UInt8]) throws {
    var report = [UInt8](repeating: 0, count: 520)
    report.replaceSubrange(0...payload.count, with: [id] + payload)
    try send(device, report)
}

func readConfiguration(_ device: IOHIDDevice) throws -> [UInt8] {
    let header: [UInt8] = [0x06, 0x84, 0, 0, 1, 0, 0x80, 0]
    try control(device, header[0], Array(header.dropFirst()))
    for _ in 0..<8 {
        var response = [UInt8](repeating: 0, count: 520)
        response[0] = header[0]
        var length = response.count
        let result = response.withUnsafeMutableBufferPointer {
            IOHIDDeviceGetReport(device, kIOHIDReportTypeFeature, CFIndex(header[0]), $0.baseAddress!, &length)
        }
        try check(result, "Lecture du F75")
        if length >= 136 && response.prefix(8).elementsEqual(header) {
            return Array(response[8..<136])
        }
        Thread.sleep(forTimeInterval: 0.02)
    }
    throw Failure("Le clavier n’a pas répondu avec la configuration attendue du F75.")
}

struct RGB {
    let bytes: [UInt8]

    init(_ value: UInt32) {
        bytes = [UInt8(truncatingIfNeeded: value >> 16), UInt8(truncatingIfNeeded: value >> 8),
                 UInt8(truncatingIfNeeded: value)]
    }

    init(hex: String) throws {
        let code = hex.hasPrefix("#") ? String(hex.dropFirst()) : hex
        guard code.utf8.count == 6, code.utf8.allSatisfy({
            (48...57).contains($0) || (65...70).contains($0) || (97...102).contains($0)
        }), let value = UInt32(code, radix: 16) else {
            throw Failure("Utilise six chiffres hexadécimaux, par exemple 3285FF.")
        }
        self.init(value)
    }
}

// AULA's LED indices, grouped by physical key row.
let rows = [
        [0, 12, 18, 24, 30, 36, 42, 48, 54, 60, 66, 72, 78],
        [1, 7, 13, 19, 25, 31, 37, 43, 49, 55, 61, 67, 73, 79, 85],
        [2, 8, 14, 20, 26, 32, 38, 44, 50, 56, 62, 68, 74, 80, 86],
        [3, 9, 15, 21, 27, 33, 39, 45, 51, 57, 63, 69, 81, 87],
        [4, 10, 16, 22, 28, 34, 40, 46, 52, 58, 64, 70, 82, 88],
        [5, 11, 17, 35, 53, 59, 77, 83, 89],
]

func makeFrame(solid: RGB?) -> [UInt8] {
    let blue: Set<Int> = [0, 14, 9, 15, 21, 82, 77, 83, 89]
    let cyan: Set<Int> = [2, 3, 35, 59, 79, 81, 85, 86, 87, 88]
    let white = RGB(0xEAF5FF)
    let electric = RGB(0x265EFF)
    let glacier = RGB(0x52D8FF)
    var report = [UInt8](repeating: 0, count: 520)
    report.replaceSubrange(0..<8, with: [0x06, 0x08, 0, 0, 1, 0, 122, 1])
    for led in rows.joined() {
        let color = solid ?? (blue.contains(led) ? electric : cyan.contains(led) ? glacier : white)
        let offset = 8 + 3 * led
        report.replaceSubrange(offset..<(offset + 3), with: color.bytes)
    }
    return report
}

func firewatchFrame() -> [UInt8] {
    let left: [UInt32] = [0xFF9A00, 0xF56C00, 0xD94500, 0xAB2100, 0x741009, 0x390600]
    let right: [UInt32] = [0xFFC018, 0xFF8500, 0xF05A00, 0xC63800, 0x881A05, 0x4D0B02]
    var frame = makeFrame(solid: RGB(0))
    for (rowIndex, row) in rows.enumerated() {
        let first = RGB(left[rowIndex]).bytes
        let last = RGB(right[rowIndex]).bytes
        for (column, led) in row.enumerated() {
            let offset = 8 + led * 3
            let fraction = Double(column) / Double(row.count - 1)
            for channel in 0..<3 {
                let a = Double(first[channel])
                let b = Double(last[channel])
                frame[offset + channel] = UInt8((a + (b - a) * fraction).rounded())
            }
        }
    }
    return frame
}

func demoFrame(elapsed: Double) -> [UInt8] {
    let phase = elapsed.truncatingRemainder(dividingBy: 15)
    var frame = makeFrame(solid: RGB(0))
    for (rowIndex, row) in rows.enumerated() {
        let y = Double(rowIndex) / Double(rows.count - 1)
        for (column, led) in row.enumerated() {
            let x = Double(column) / Double(row.count - 1)
            let color: (Double, Double, Double)
            switch phase {
            case ..<5:
                let glow = 0.5 + 0.5 * sin(phase * 2.2 - x * 7 + y * 3)
                color = (135 * glow, 190 * (1 - glow), 100 + 155 * glow)
            case ..<10:
                let wave = 0.5 + 0.5 * sin((phase - 5) * 4 - x * 9 - y * 3)
                let glow = wave * wave
                color = (18 + 237 * glow, 45 * glow * glow, 4 + 20 * glow)
            default:
                let position = ((phase - 10) * 0.9 + y * 0.35)
                    .truncatingRemainder(dividingBy: 1.45)
                let tail = position - x
                let glow = tail >= 0 ? exp(-tail * 10) : exp(tail * 45)
                color = (170 * glow * glow, 14 + 241 * glow, 34 + 221 * glow)
            }
            let offset = 8 + led * 3
            frame[offset] = UInt8(color.0)
            frame[offset + 1] = UInt8(color.1)
            frame[offset + 2] = UInt8(color.2)
        }
    }
    return frame
}

// Pixel row zero is the top of the display in the BGRA capture buffer.
func screenFrame(_ pixels: UnsafePointer<UInt8>, width: Int, height: Int, stride: Int) -> [UInt8] {
    var report = makeFrame(solid: RGB(0))
    for (rowIndex, row) in rows.enumerated() {
        let y0 = rowIndex * height / rows.count
        let y1 = (rowIndex + 1) * height / rows.count
        for (column, led) in row.enumerated() {
            let x0 = column * width / row.count
            let x1 = (column + 1) * width / row.count
            var red = 0, green = 0, blue = 0
            for y in y0..<y1 {
                for x in x0..<x1 {
                    let index = y * stride + x * 4
                    blue += Int(pixels[index])
                    green += Int(pixels[index + 1])
                    red += Int(pixels[index + 2])
                }
            }
            let count = (x1 - x0) * (y1 - y0)
            let offset = 8 + led * 3
            report[offset] = UInt8(red / count)
            report[offset + 1] = UInt8(green / count)
            report[offset + 2] = UInt8(blue / count)
        }
    }
    return report
}

final class ScreenFrames: NSObject, SCStreamOutput, SCStreamDelegate {
    private let lock = NSLock()
    private var frame: [UInt8]?
    private var failure: Error?

    func latest() throws -> [UInt8]? {
        try lock.withLock {
            if let failure { throw failure }
            return frame
        }
    }

    func stream(_ stream: SCStream, didStopWithError error: Error) {
        lock.withLock { failure = error }
    }

    func stream(_ stream: SCStream, didOutputSampleBuffer sampleBuffer: CMSampleBuffer,
                of type: SCStreamOutputType) {
        guard type == .screen, let buffer = sampleBuffer.imageBuffer,
              CVPixelBufferGetPixelFormatType(buffer) == kCVPixelFormatType_32BGRA,
              CVPixelBufferLockBaseAddress(buffer, .readOnly) == kCVReturnSuccess else { return }
        defer { CVPixelBufferUnlockBaseAddress(buffer, .readOnly) }
        let width = CVPixelBufferGetWidth(buffer)
        let height = CVPixelBufferGetHeight(buffer)
        guard width >= 15, height >= rows.count,
              let pixels = CVPixelBufferGetBaseAddress(buffer)?.assumingMemoryBound(to: UInt8.self) else { return }
        let next = screenFrame(pixels, width: width, height: height,
                               stride: CVPixelBufferGetBytesPerRow(buffer))
        lock.withLock { frame = next }
    }
}

func startScreenCapture(output: ScreenFrames) async throws -> SCStream {
    guard CGPreflightScreenCaptureAccess() || CGRequestScreenCaptureAccess() else {
        throw Failure("Autorise Terminal dans Réglages système → Confidentialité et sécurité → Enregistrement de l’écran et de l’audio du système, puis relance Terminal.")
    }
    let content = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: true)
    guard let display = content.displays.first(where: { $0.displayID == CGMainDisplayID() }) else {
        throw Failure("L’écran principal est introuvable.")
    }
    let config = SCStreamConfiguration()
    config.width = 160
    config.height = max(24, Int((160.0 * Double(display.height) / Double(display.width)).rounded()))
    config.pixelFormat = kCVPixelFormatType_32BGRA
    config.minimumFrameInterval = CMTime(value: 1, timescale: 20)
    config.showsCursor = false
    config.capturesAudio = false
    let stream = SCStream(filter: SCContentFilter(display: display, excludingWindows: []),
                          configuration: config, delegate: output)
    try stream.addStreamOutput(output, type: .screen,
                               sampleHandlerQueue: DispatchQueue(label: "f75-rgb.screen"))
    try await stream.startCapture()
    return stream
}

func run() async throws {
    var args = Array(CommandLine.arguments.dropFirst())
    guard let command = args.first, !["--help", "-h", "help"].contains(command) else {
        print(help)
        return
    }
    args.removeFirst()
    let color: RGB?
    switch command {
    case "status", "ice", "screen", "demo", "firewatch": color = nil
    case "off": color = RGB(0)
    case "solid":
        guard !args.isEmpty else { throw Failure("Indique une couleur RRGGBB.") }
        color = try RGB(hex: args.removeFirst())
    default: throw Failure("Commande inconnue. Lance f75-rgb --help.")
    }

    var duration: Double?
    if !args.isEmpty {
        guard command != "status", args.count == 2, args[0] == "--seconds",
              let seconds = Double(args[1]), seconds.isFinite, seconds > 0 else {
            throw Failure("Utilise --seconds suivi d’une durée positive.")
        }
        duration = seconds
    }

    let manager = IOHIDManagerCreate(kCFAllocatorDefault, 0)
    IOHIDManagerSetDeviceMatching(manager, [
        "VendorID": 0x258A, "ProductID": 0x010C,
    ] as CFDictionary)
    let matches = (IOHIDManagerCopyDevices(manager) as? Set<IOHIDDevice> ?? []).filter {
        (IOHIDDeviceGetProperty($0, "MaxFeatureReportSize" as CFString) as? NSNumber)?.intValue == 520
    }
    guard matches.count == 1, let device = matches.first else {
        throw Failure(matches.isEmpty
            ? "F75 USB introuvable. Branche un câble de données et mets le sélecteur au milieu."
            : "Plusieurs interfaces F75 détectées. Branche uniquement le clavier à contrôler.")
    }
    try check(IOHIDDeviceOpen(device, 0), "Ouverture du F75")
    defer { IOHIDDeviceClose(device, 0) }

    _ = try readConfiguration(device)
    if command == "status" {
        print("F75 USB (258A:010C) détecté. Lecture HID réussie.")
        return
    }

    let frame = command == "firewatch" ? firewatchFrame() : makeFrame(solid: color)
    let screenFrames = command == "screen" ? ScreenFrames() : nil
    let signals = [SIGINT, SIGTERM]
    let queue = DispatchQueue(label: "f75-rgb.signals")
    let stop = DispatchSemaphore(value: 0)
    let sources = signals.map { number in
        signal(number, SIG_IGN)
        let source = DispatchSource.makeSignalSource(signal: number, queue: queue)
        source.setEventHandler { stop.signal() }
        source.activate()
        return source
    }
    defer { sources.forEach { $0.cancel() } }

    let stream: SCStream?
    if let screenFrames {
        stream = try await startScreenCapture(output: screenFrames)
    } else {
        stream = nil
    }

    defer { try? control(device, 0x3C, [0x20, 0x00, 0x00]) }
    // The short mode-selection reports are optional on some firmware revisions.
    try? control(device, 0x39, [0x20, 0x06, 0x00, 0x01, 0x00])
    try? control(device, 0x3C, [0x20, 0x01, 0x00])
    try? control(device, 0x39, [0x20, 0x06, 0x01, 0x01, 0x00])

    if let screenFrames, let stream {
        do {
            let startup = ProcessInfo.processInfo.systemUptime
            while try screenFrames.latest() == nil {
                try await Task.sleep(nanoseconds: 50_000_000)
                if pollStop(stop) {
                    try await stream.stopCapture()
                    return
                }
                if ProcessInfo.processInfo.systemUptime - startup > 5 {
                    throw Failure("Aucune image reçue de l’écran principal.")
                }
            }
            print("Écran principal → F75. Ctrl+C pour arrêter.")
            try sendFrames(device, duration: duration, stop: stop) {
                try screenFrames.latest() ?? frame
            }
        } catch {
            try? await stream.stopCapture()
            throw error
        }
        try await stream.stopCapture()
    } else if command == "demo" {
        print("Démo RGB : aurore → vague rouge → comètes.")
        let start = ProcessInfo.processInfo.systemUptime
        try sendFrames(device, duration: duration, stop: stop) {
            demoFrame(elapsed: ProcessInfo.processInfo.systemUptime - start)
        }
    } else {
        print("Mode RGB actif. Ctrl+C pour arrêter.")
        try sendFrames(device, duration: duration, stop: stop) { frame }
    }
}

func pollStop(_ stop: DispatchSemaphore) -> Bool {
    stop.wait(timeout: .now()) == .success
}

func sendFrames(_ device: IOHIDDevice, duration: Double?, stop: DispatchSemaphore,
                frame: () throws -> [UInt8]) throws {
    let start = ProcessInfo.processInfo.systemUptime
    repeat {
        try send(device, frame())
        if stop.wait(timeout: .now() + .milliseconds(50)) == .success { break }
        if let duration, ProcessInfo.processInfo.systemUptime - start >= duration { break }
    } while true
}

do {
    try await run()
} catch {
    FileHandle.standardError.write(Data("f75-rgb : \(error.localizedDescription)\n".utf8))
    exit(1)
}
