import XCTest
import CoreGraphics
import CryptoKit
@testable import CueCore

/// Picture references for the original appearance and subsequent intentional rendering changes.
/// Hashes depend on Core Text and Core Graphics output, so they are pinned per macOS
/// release (see `expected`). To re-record after an OS update, run with `CUE_RECORD_BASELINE=1` and check the
/// printed values against a visual comparison before replacing them.
final class BaselineTests: XCTestCase {

    // MARK: - Fixtures

    /// A 30-second synthetic track: a swelling tone with a fade and a quiet tail.
    static func syntheticTrack(seconds: Double = 30) -> AudioTrack {
        let count = Int(seconds * 200)
        let detail: [Float] = (0..<count).map { i in
            let t = Double(i) / 200
            let envelope = t < seconds - 6 ? 0.35 + 0.6 * abs(sin(t * 0.9)) : max(0, (seconds - 2 - t) / 4) * 0.8
            let ripple = 0.08 * sin(t * 37)
            return Float(max(0, min(1, envelope + ripple)))
        }
        let pcm = PreparedAudio(url: URL(fileURLWithPath: "/nonexistent/baseline.caf"))
        return AudioTrack(url: URL(fileURLWithPath: "/tmp/Baseline Track.wav"), pcm: pcm, seconds: seconds,
                          detailPeaks: detail, peaks: AudioTrack.reducePeaks(detail[...], columns: 1600))
    }

    static func render(_ track: AudioTrack, frame: Int, label: CueLabel, appearance: CueAppearance) -> Data {
        let flags = CGImageAlphaInfo.noneSkipFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue
        let bitmap = CGContext(data: nil, width: 1920, height: 1080, bitsPerComponent: 8, bytesPerRow: 7680,
                               space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: flags)!
        let path = CuePicture.overviewPath(track, layout: appearance.layout)
        CuePicture.draw(in: bitmap, rect: CGRect(origin: .zero, size: CuePicture.size), track: track,
                        path: path, frame: frame, label: label, appearance: appearance)
        return Data(bytes: bitmap.data!, count: bitmap.bytesPerRow * bitmap.height)
    }

    static func hash(_ data: Data) -> String {
        SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
    }

    struct Case {
        let name: String
        let label: CueLabel
        let appearance: CueAppearance
    }

    static var cases: [Case] {
        var zoomOff = CueAppearance.build10
        zoomOff.zoom = .off
        var warning = CueAppearance.build10
        warning.warning = .ten
        warning.solidRedAt = .oneSecond
        warning.fadeFullTrack = true
        return [
            Case(name: "default", label: CueLabel(text: "Baseline Track"), appearance: .build10),
            Case(name: "zoomOff", label: CueLabel(text: "Baseline Track"), appearance: zoomOff),
            Case(name: "warning", label: CueLabel(text: "Baseline Track"), appearance: warning),
        ]
    }

    static let customTitle = Case(name: "customTitle",
                                  label: CueLabel(text: "A Much Longer Cue Title For Position"),
                                  appearance: .build10)

    /// First, middle, 5 s left, 1 s left, last.
    static func frames(for track: AudioTrack) -> [Int] {
        [0, track.frames / 2, track.frames - 5 * AudioTrack.fps, track.frames - AudioTrack.fps, track.frames]
    }

    /// The baseline for the running macOS release. Core Text and Core Graphics output differs
    /// between major releases, so each release keeps its own table.
    static var expected: [String: String] {
        ProcessInfo.processInfo.operatingSystemVersion.majorVersion >= 27 ? expectedMacOS27 : expectedOriginal
    }

    static func referenceHash(_ key: String) throws -> String {
        if expected.isEmpty { throw XCTSkip("Countdown caption references await recording on macOS 27 (PX3).") }
        return try XCTUnwrap(expected[key], "No baseline recorded for \(key)")
    }

    // Build 20's countdown captions need a new recording on macOS 27 (PX3).
    static let expectedMacOS27: [String: String] = [:]

    /// Build 20 picture references recorded on macOS 15.
    static let expectedOriginal: [String: String] = [
        "clocksAbove@0": "6bd8516d4519e42660b47402f1f459f6f6faa4055be0d6d43e94fc6694a3f91c",
        "clocksAbove@375": "9cdb7bb4b75c03f7d675404dd92a60875dbc390495e11449ef11a0036e5bb435",
        "clocksAbove@625": "b4019017bd90db9b3f7f446647699e489a27e8ea4e974b5bfc1c2ecaf8831f07",
        "clocksAbove@725": "fdd20c3ee56ef79e16fe339bd964d4af5c4efed83b26874f80eae4f53bb8a88e",
        "clocksAbove@750": "952513412e6d31394bd3537301a7aeba85acc824eca953982832147c5cb272b5",
        "default@0": "4bb44b6119355c089a4a412f868d3e0029e96a61b48cd0e6ea30322d3ea650bb",
        "default@375": "6cbbb4708ccb398d7ebfb4856d6c12dd96f1499f0c90cbdb006015f3ef3df771",
        "default@625": "4b2bf2aecb73a2ba3fec43c2a9ae668440ab94a90028ce576317f50536615e5f",
        "default@725": "53562d98e1d1bf600ad34cfc804432d1eb78f35fa37acf2d3787c68cbdd3c1dd",
        "default@750": "d47993b8c0d19b1fe80d320db976bb0b21ebb392ed41073e781848f14ba5ab65",
        "zoomOff@0": "10d661405b9531189bc37b6646a4ecc8141ab6b42f09ff4e8156b0b4300732b5",
        "zoomOff@375": "91e9d23aaf4615c9f4640315d858e82ba47251ca0dd72f02b7a3b7aa7116e335",
        "zoomOff@625": "3af80242aaea47c5e47f2153da66a491be37fd2732191d6b276f2eb26e813133",
        "zoomOff@725": "ba51f86a8260ddf3ebe431128c794b33dcc9bf62685bd3f30d51c8f6c19ea183",
        "zoomOff@750": "2bfc39551e661de5ff331e3134f79d682a8b04f442c1e3eef31f17160d5daaed",
        "customTitle@0": "d5b4adc3b607210ce323680be9c96e7ad06b0901dab03d8f88e3cd0d464d86e0",
        "customTitle@375": "33bdc75caef43227c247d99f3d4af41642b8d41fced2e8bf65609d0375324d28",
        "customTitle@625": "4221707ce6df463b29580383f92388d2e664c433ac9694d8b4971c910cc8b38c",
        "customTitle@725": "b024ff0e333f23f3d4417b59915cbcdd6539bd951b29b200f7eeb2669ea0528d",
        "customTitle@750": "0e0c0a3b5d519697c7037aed453d8669cfbd32253caff3d560a260a721335891",
        "warning@0": "4bb44b6119355c089a4a412f868d3e0029e96a61b48cd0e6ea30322d3ea650bb",
        "warning@375": "6cbbb4708ccb398d7ebfb4856d6c12dd96f1499f0c90cbdb006015f3ef3df771",
        "warning@625": "249c44e323aeecddd8e4afa1765149ee72fc2df42527fe0fa883a27cfc38efa4",
        "warning@725": "af7905aa02abaa59c3d508de393081debd62ffb49f7c79ee60795c95a7208655",
        "warning@750": "9a06a49c0271e13a5d45813b941156d26fa5fac7c61bf981ff464ec6fa13a6b1",
    ]

    // Fixtures added for the factory shading and the new appearance controls.
    static let appearanceHashes: [String: String] = [
        "default@0": "60eaeaf5a2c7760bc4d60c3109ed05dbb179fcc370909445799cbeb0625f2985",
        "default@375": "a02c6755ac755246bfae3f55a6ff47e56bc2b0136c898c242b69fe6a53035a4b",
        "default@625": "437ee42cc6a48b50d93876e9399250334f655022cb94c4036f414f7cfd1527bb",
        "default@725": "8af753f20cd5d44aaa801408573515432a56eaffebbc957f3e74fad82821f2fc",
        "default@750": "d47597698b4106710c4a5a9c0fb7d6cd924976031fcba8d3424aad5ecf641a9e",
        "customTitle@0": "0d70e96e0923d09d7107845b5cf00b4e4c05d0e3e6b0995278910f7a420e1c8a",
        "customTitle@375": "d02a3f0922eb15a1a6bfb53072efdaeb90297dbed62189831ca34a458128dadc",
        "customTitle@625": "e803e1fa57eada1496ed3ce4a57ce28a7028acb188662d777328ab8df63bb67f",
        "customTitle@725": "072380049e09bc3f24cd9d6482430a752aa6ea36ac42a89f8be6f6cff05e3bb0",
        "customTitle@750": "d7ad2dc606ff6df2bff4625243bffe5037bceeeebaeaf1bc44bf990db45e6dc4",
        "warning@0": "60eaeaf5a2c7760bc4d60c3109ed05dbb179fcc370909445799cbeb0625f2985",
        "warning@375": "a02c6755ac755246bfae3f55a6ff47e56bc2b0136c898c242b69fe6a53035a4b",
        "warning@625": "704cd716c61290a3971e32fe92e12d7877808ec230c8dd62c5f109c0a73ee32b",
        "warning@725": "c5c82a7a18ccff75646b2217798a37d41154e8f450c22e22d0b017f3debf9172",
        "warning@750": "2b278367e538f8af9c58a4924c0243715f81b8dbe57ffaf0ee413fe0d194070b",
        "hideTitle@375": "341b56dfaf879bb50705a30af2bd10d3a3ae8c026aeb64f7e1d856bf3ea6c21d",
        "hideElapsed@375": "a143192a0b333d2895d5caa6fd20f21c2996cfedd9b5da0cb46db46157d3a0ef",
        "hideRemaining@375": "7c02ca74b3665abeed4237c9b1e1e55550b104af0fc34d0178a25ca44cb0d632",
        "hideOverview@375": "8bdb369ab2422f0a475f191cf4c16f58ae9b54c1ce79fcd18d17a0a4c4e51204",
        "upcomingBrighter@625": "a4fca383f5af013ee5749267c5b79cdc1a3c27115017ce3050f4db6e28fe9f6e",
        "playedBrighter@625": "ae65c389fa42a67cb7ee26ecce1790f0ab1056174d2f62b9c6071414f03c6e12",
        // Build 17 rounds the half-width down to 62 frames for a five-second zoom.
        // Wave 4 also clips the centerline to the audio portion of the centered window.
        "centered@0": "663738d3a4967b3d6678dcc95544906f0af71015ddf95e54bf19bb4f601d8bcd",
        "centered@750": "60cdc81c8eaa0ea21e0debc2bb900e7e2b73d58a05a00f21dfacdd09bb93bd25",
        "centeredEndZoom@700": "d2651bed845195af74ed37eb675c8be1ccac57ef786a636f22c1f55072a31a2a",
        "endZoom@700": "200374af2a69297465d3534724a41d9712ea13373be26db93decca9c5a7c0bdf",
    ]

    func testDefaultRenderHashes() throws {
        try checkRenderHashes(Self.cases)
    }

    func testCustomTitleBandHashes() throws {
        if ProcessInfo.processInfo.environment["CUE_RECORD_BASELINE"] != "1",
           ProcessInfo.processInfo.operatingSystemVersion.majorVersion >= 27,
           Self.expected["customTitle@0"] == nil {
            throw XCTSkip("The five title-band hashes await recording on macOS 27 (PX3).")
        }
        try checkRenderHashes([Self.customTitle])
    }

    private func checkRenderHashes(_ cases: [Case]) throws {
        let track = Self.syntheticTrack()
        let record = ProcessInfo.processInfo.environment["CUE_RECORD_BASELINE"] == "1"
        var recorded: [String] = []
        for item in cases {
            for frame in Self.frames(for: track) {
                let key = "\(item.name)@\(frame)"
                let value = Self.hash(Self.render(track, frame: frame, label: item.label, appearance: item.appearance))
                recorded.append("        \"\(key)\": \"\(value)\",")
                if !record {
                    let expected = try Self.referenceHash(key)
                    XCTAssertEqual(value, expected, "Render changed for \(key)")
                }
            }
        }
        if record { print("BASELINE\n" + recorded.joined(separator: "\n")) }
    }

    /// Recorded with build 17's layout-aware overview path and the same edge-held track as the
    /// legacy cases. Keep this separate so a pending OS table only skips these five frames.
    func testClocksAboveRenderHashes() throws {
        let record = ProcessInfo.processInfo.environment["CUE_RECORD_BASELINE"] == "1"
        if !record && ProcessInfo.processInfo.operatingSystemVersion.majorVersion >= 27 && Self.expected["clocksAbove@0"] == nil {
            throw XCTSkip("Build 17 clocks-above references still need recording on macOS 27 (PX3).")
        }
        let track = Self.syntheticTrack()
        var appearance = CueAppearance.build10
        appearance.paneOrder = [.title, .clocks, .fullTrack, .closeUp]
        for frame in Self.frames(for: track) {
            let key = "clocksAbove@\(frame)"
            let pixels = Self.render(track, frame: frame, label: CueLabel(text: "Baseline Track"), appearance: appearance)
            let hash = Self.hash(pixels)
            if record { print("\(key) \(hash)") }
            else { XCTAssertEqual(hash, try XCTUnwrap(Self.expected[key], key), key) }
        }
    }

    func testWave4AppearanceHashes() throws {
        let track = Self.syntheticTrack()
        let record = ProcessInfo.processInfo.environment["CUE_RECORD_BASELINE"] == "1"
        try XCTSkipUnless(ProcessInfo.processInfo.operatingSystemVersion.majorVersion == 15, "Wave 4 fixtures were recorded on macOS 15.")
        func check(_ name: String, _ frame: Int, _ appearance: CueAppearance, _ label: CueLabel) throws {
            let key = "\(name)@\(frame)"
            let hash = Self.hash(Self.render(track, frame: frame, label: label, appearance: appearance))
            if record { print("        \"\(key)\": \"\(hash)\",") }
            else { XCTAssertEqual(hash, try XCTUnwrap(Self.appearanceHashes[key] ?? Self.expected[key], key), key) }
        }
        for item in Self.cases + [Self.customTitle] {
            var appearance = item.appearance
            appearance.dimPlayedCloseUp = true
            for frame in Self.frames(for: track) { try check(item.name, frame, appearance, item.label) }
        }
        let label = CueLabel(text: "New cue")
        var look = CueAppearance()
        look.playheadMode = .edgeHeld
        look.zoom = .five
        let hidden: [(String, WritableKeyPath<CueAppearance, Bool>)] = [
            ("hideTitle", \.showTitle), ("hideElapsed", \.showElapsed), ("hideRemaining", \.showRemaining),
            ("hideOverview", \.showFullTrack)
        ]
        for (name, setting) in hidden {
            var copy = look
            copy[keyPath: setting] = false
            try check(name, 375, copy, label)
        }
        for shading in CloseUpShading.allCases {
            var copy = look
            copy.warning = .ten
            copy.closeUpShading = shading
            try check(shading.rawValue, 625, copy, label)
        }
        look.playheadMode = .centered
        try check("centered", 0, look, label)
        try check("centered", track.frames, look, label)
        look.endZoom = .two
        try check("centeredEndZoom", 700, look, label)
        look.playheadMode = .edgeHeld
        try check("endZoom", 700, look, label)
    }

    func testRenderIsDeterministic() {
        let track = Self.syntheticTrack()
        let a = Self.render(track, frame: 100, label: CueLabel(text: "x"), appearance: CueAppearance())
        let b = Self.render(track, frame: 100, label: CueLabel(text: "x"), appearance: CueAppearance())
        XCTAssertEqual(a, b)
    }

    // MARK: - Clock, frames, countdown, close-up

    func testClock() {
        XCTAssertEqual(AudioTrack.clock(0), "00:00:00")
        XCTAssertEqual(AudioTrack.clock(24), "00:00:24")
        XCTAssertEqual(AudioTrack.clock(25), "00:01:00")
        XCTAssertEqual(AudioTrack.clock(25 * 61 + 3), "01:01:03")
        XCTAssertEqual(AudioTrack.clock(-5), "00:00:00")
        XCTAssertEqual(AudioTrack.clock(25 * 3600), "60:00:00")
    }

    func testFrameRounding() {
        XCTAssertEqual(Self.syntheticTrack(seconds: 10).frames, 250)
        XCTAssertEqual(Self.syntheticTrack(seconds: 10.001).frames, 251)
        XCTAssertEqual(Self.syntheticTrack(seconds: 10.04).frames, 251)
        XCTAssertEqual(Self.syntheticTrack(seconds: 0.01).frames, 1)
        XCTAssertEqual(Self.syntheticTrack(seconds: 30).frames, 750)
    }

    func testCountdownFraction() {
        XCTAssertEqual(CountdownWarning.off.fraction(framesLeft: 1, solidAt: .lastFrame), 0)
        XCTAssertEqual(CountdownWarning.five.fraction(framesLeft: 125, solidAt: .lastFrame), 0)
        XCTAssertEqual(CountdownWarning.five.fraction(framesLeft: 124, solidAt: .lastFrame), 1.0 / 124, accuracy: 1e-12)
        XCTAssertEqual(CountdownWarning.five.fraction(framesLeft: 1, solidAt: .lastFrame), 1)
        XCTAssertEqual(CountdownWarning.ten.fraction(framesLeft: 25, solidAt: .oneSecond), 1)
        XCTAssertEqual(CountdownWarning.ten.fraction(framesLeft: 26, solidAt: .oneSecond), 224.0 / 225, accuracy: 1e-12)
        XCTAssertEqual(CountdownWarning.ten.fraction(framesLeft: 0, solidAt: .lastFrame), 1)
    }

    func testCloseUpWindow() {
        XCTAssertEqual(CuePicture.closeUp(frame: 0, total: 750, zoom: .auto), 0..<250)
        XCTAssertEqual(CuePicture.closeUp(frame: 375, total: 750, zoom: .auto), 250..<500)
        XCTAssertEqual(CuePicture.closeUp(frame: 750, total: 750, zoom: .auto), 500..<750)
        XCTAssertEqual(CuePicture.closeUp(frame: 10, total: 100, zoom: .auto), 0..<50)
        XCTAssertEqual(CuePicture.closeUp(frame: 300, total: 750, zoom: .two), 275..<325)
        XCTAssertEqual(CuePicture.closeUp(frame: 300, total: 750, zoom: .off), 0..<750)
        XCTAssertEqual(CuePicture.closeUp(frame: 5, total: 20, zoom: .sixty), 0..<20)
    }

    // MARK: - Benchmark

    func testRenderBenchmark() throws {
        try XCTSkipUnless(ProcessInfo.processInfo.environment["CUE_BENCH"] == "1", "Set CUE_BENCH=1 to run the benchmark.")
        let track = Self.syntheticTrack(seconds: 180)
        let flags = CGImageAlphaInfo.noneSkipFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue
        let bitmap = CGContext(data: nil, width: 1920, height: 1080, bitsPerComponent: 8, bytesPerRow: 7680,
                               space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: flags)!
        let appearance = CueAppearance()
        let path = CuePicture.overviewPath(track, layout: appearance.layout)
        let count = 500
        let start = Date()
        for frame in 0..<count {
            autoreleasepool {
                CuePicture.draw(in: bitmap, rect: CGRect(origin: .zero, size: CuePicture.size), track: track,
                                path: path, frame: frame * 9, label: CueLabel(text: "Benchmark"), appearance: appearance)
            }
        }
        let fps = Double(count) / Date().timeIntervalSince(start)
        print(String(format: "BENCH CuePicture.draw 1920x1080: %.1f frames/s", fps))
    }
}
