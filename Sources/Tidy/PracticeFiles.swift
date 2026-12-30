import SwiftUI
import AppKit
import CoreGraphics
import TidyCore

// Tidy/PracticeFiles.swift — the "File Florist Practice" folder of ten messy files, and the pill that makes them

/// The little pill shown while File Florist runs as a demo. In the original this
/// lives in Tidy/ProView.swift (executor lines 455 = 0x1c7 in the action closure
/// 0x100246b10, 457 = 0x1c9, 458 = 0x1ca in the content closure 0x100246ef8).
/// The action is `model.proOffer = ProOffer(feature: nil)` — Observation
/// withMutation on key path \.proOffer (0x10060e880) with the feature tag byte
/// 6 (= nil for the six-case Pro.Feature) at 0x100246bb0; the label is
/// HStack(alignment: .center, spacing: 6) (0x4018… = 6.0) { Image(systemName:
/// "leaf") (0x100246f78); Text("Demo") (0x100246fb0).font(.system(size: 11.5 *
/// Studio.textScale)) (fmul 0x100246d28).foregroundStyle(.secondary) (0x100246ff4);
/// Text("Unlock") (0x100247048).fontWeight(.semibold) (0x10024708c) }.
struct DemoPill: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        Button {
            model.proOffer = ProOffer(feature: nil)
        } label: {
            HStack(spacing: 6) {
                Image(systemName: "leaf")
                Text("Demo")
                    .font(.system(size: 11.5 * Studio.textScale))
                    .foregroundStyle(.secondary)
                Text("Unlock")
                    .font(.system(size: 11.5 * Studio.textScale))
                    .fontWeight(.semibold)
            }
        }
        .buttonStyle(.borderless)
        .help("Without a key, File Florist runs as a demo on its practice folder. History and Undo always work.")
    }
}

/// Makes and refreshes the practice folder: ten messy files (and one more that
/// arrives later, when auto-sort is on), so everything can be tried on them.
enum PracticeFiles {

    /// Where the practice folder lives: the home folder (tests get their own).
    /// Evidence (folder(for:) 0x1002359f4): `homeDirectoryForCurrentUser`
    /// (0x100235aa8) + "File Florist Practice" (cstr 0x1006c9f20) with
    /// isDirectory: true (0x100235af0); the isTest branch (field #3 at
    /// metadata+0x1c, == 1) is `profile.searchIndex` (field #2, +0x18)
    /// .deletingLastPathComponent() (0x100235a6c) + "Practice" (small string
    /// 0x100235a70, isDirectory: true).
    static func folder(for profile: Profile) -> URL {
        if profile.isTest {
            return profile.searchIndex.deletingLastPathComponent()
                .appendingPathComponent("Practice", isDirectory: true)
        }
        return FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("File Florist Practice", isDirectory: true)
    }

    /// Make the ten messy files. Evidence (make 0x100235f14): the body is one
    /// `Task(priority: .userInitiated) { try write(into: folder) }` whose value
    /// is awaited (`swift_task_create` 0x100236150 with the closure's partial
    /// apply forwarder 0x10060e670, `swift_task_future_wait_throwing`
    /// 0x1002361a0; the closure 0x100236280/0x100236298 calls write(into:)
    /// 0x1002362b8). The function is main-actor isolated (MainActor.shared +
    /// unownedExecutor 0x100235f88-0x100235fac), so the task runs on the main
    /// actor, where AppKit's drawing in draw() is allowed.
    @MainActor
    static func make(in folder: URL) async throws {
        _ = try await Task(priority: .userInitiated) {
            try write(into: folder)
        }.value
    }

    /// A new receipt lands in the practice folder — what auto-sort then picks
    /// up, a moment later. Evidence (arrival 0x100235b24): same shape as make
    /// (Task(priority: .userInitiated) 0x100235d60, value awaited 0x100235db0);
    /// the closure 0x100235e60 writes ONLY "receipt_8841.pdf" (cstr
    /// 0x1006ca4d0) through pdf() at 0x100235eb8 with the 7 lines of the
    /// outlined array at 0x1007265c0. Nothing is removed first.
    @MainActor
    static func arrival(in folder: URL) async throws {
        _ = try await Task(priority: .userInitiated) {
            try pdf(folder.appendingPathComponent("receipt_8841.pdf"), [
                "Uber",
                "Thanks for riding",
                "Trip on November 14, 2026",
                "Pickup: Bandra West  Drop-off: Lower Parel",
                "Fare ............ ₹412.00",
                "Total ₹412.00",
                "Paid by card",
            ])
        }.value
    }

    // MARK: - The hands that make the mess

    /// Everything make(in:) does, in order. Evidence: write(into:) 0x100237b48.
    ///
    /// 1. Marker logic (0x100237e30-0x100237fa0): if the folder exists and the
    ///    marker ".file-florist-practice" (cstr 0x1006c9fe0) is missing, throw
    ///    CocoaError(.fileWriteFileExists, userInfo: [NSFilePathErrorKey:
    ///    folder.path]) (0x100237ff4-0x1002380dc). Otherwise remove the folder
    ///    only when the marker was there (removeItemAtURL: 0x100237ef8),
    ///    create it again (createDirectoryAtURL: 0x100237f44) and write the
    ///    marker as an EMPTY Data() (Data.write 0x100237fa0, options 0).
    /// 2. invoice (3).pdf (pdf 0x100238164, 9 lines from 0x100726288), its
    ///    where-froms (attribute 0x10023826c: the one-string array at
    ///    0x100726338), and the duplicate "invoice (4).pdf" via copyItemAtURL:
    ///    (0x10023831c; small strings "invoice " + "(4).pdf" at 0x1002382c8).
    /// 3. scan0001.pdf (0x100238340-0x100238430): the 6 lease lines (array
    ///    0x100726368) rendered by image() at 1216.03125 x 1536.1875 (1216 x 1536 px) and drawn into a
    ///    CGPDFContext on a 612 x 792 page (q0 constant 0x10060e620); a nil
    ///    context is skipped silently (cbz 0x1002383fc).
    /// 4. The screenshot (0x100238438-0x100238580): 4 lines (array 0x1007263e8)
    ///    at 1347.5 x 896.25, PNG via NSBitmapImageRep (type 4 at 0x100238528),
    ///    then attribute kMDItemIsScreenCapture = true (0x1002386c0-0x100238708).
    /// 5. IMG_2834.jpg (0x100238720-0x10023882c): 7 coffee-receipt lines (array
    ///    0x100726448) at 896.25 x 1155, JPEG via NSBitmapImageRep (type 3 at
    ///    0x1002387d4).
    /// 6. untitled.txt (0x100238938-0x1002389b8): the 113-byte notes string
    ///    (cstr 0x1006ca350, trailing newline) written with
    ///    write(to:atomically:true, encoding:.utf8).
    /// 7. Quarterly report Q3 2026.pdf (pdf 0x100238a44, 3 lines from
    ///    0x1007264d8) and document.pdf (pdf 0x100238ad8, the 5 boarding-pass
    ///    lines from 0x100726528).
    /// 8. Figma-125.2.dmg = Data(repeating: 1, count: 4096) (0x100238b40) and
    ///    a8f3e2b1c4d5e6f7a9b0.zip = Data(repeating: 2, count: 3072)
    ///    (0x100238be0).
    /// 9. Back-date every file except the marker (0x100238c78-0x100238fb8):
    ///    Date.now.addingTimeInterval(-60) (0x100238c80-0x100238c90) as both
    ///    modificationDate and creationDate (NSFileModificationDate /
    ///    NSFileCreationDate 0x100238d6c), over contentsOfDirectory(atPath:)
    ///    (0x100238cd8), skipping ".file-florist-practice" (compare
    ///    0x100238dd0-0x100238df4), with setAttributes(_:ofItemAtPath:)
    ///    (0x100238f60).
    private static func write(into folder: URL) throws {
        let fm = FileManager.default
        let marker = ".file-florist-practice"
        if fm.fileExists(atPath: folder.path) {
            guard fm.fileExists(atPath: folder.appendingPathComponent(marker).path) else {
                throw CocoaError(.fileWriteFileExists, userInfo: [NSFilePathErrorKey: folder.path]) as NSError
            }
            try fm.removeItem(at: folder)
        }
        try fm.createDirectory(at: folder, withIntermediateDirectories: true)
        try Data().write(to: folder.appendingPathComponent(marker))

        let invoice = folder.appendingPathComponent("invoice (3).pdf")
        try pdf(invoice, [
            "Amazon Web Services",
            "INVOICE",
            "Invoice number: 4411-2290",
            "Invoice date: October 2, 2026",
            "Bill to: You",
            "Billing period: Sep 1 - Sep 30, 2026",
            "Amazon EC2 ............ $31.40",
            "Amazon S3 ............. $11.72",
            "Total due: $43.12",
        ])
        try attribute("com.apple.metadata:kMDItemWhereFroms", ["https://console.aws.amazon.com/billing/"], on: invoice)
        try fm.copyItem(at: invoice, to: folder.appendingPathComponent("invoice (4).pdf"))

        let scan = image([
            "Residential Lease Agreement",
            "This lease is made on March 1, 2026 between",
            "Greenview Apartments LLC (Landlord) and the Tenant",
            "Property: 22 Oak Street, Apt 4B",
            "Monthly rent: $1,850.00",
            "Term: 12 months",
        ], size: CGSize(width: 1216.03125, height: 1536.1875))   // 0x4093002000000000 / 0x409800c0000000000 at 0x10023835c
        var page = CGRect(x: 0, y: 0, width: 612, height: 792)
        // The Swift-facing form of the same C calls (CGPDFContextCreateWithURL
        // & co. are marked unavailable on the CI SDK).
        if let context = CGContext(folder.appendingPathComponent("scan0001.pdf") as CFURL, mediaBox: &page, nil) {
            context.beginPDFPage(nil)
            context.draw(scan, in: page, byTiling: false)
            context.endPDFPage()
            context.closePDF()
        }

        let screenshot = folder.appendingPathComponent("Screenshot 2026-10-21 at 4.32.11 PM.png")
        let shot = image([
            "Checkout",
            "Payment failed",
            "Your card was declined. Try a different card.",
            "Order total $89.00",
        ], size: CGSize(width: 1347.5, height: 896.25))
        guard let png = NSBitmapImageRep(cgImage: shot).representation(using: .png, properties: [:]) else {
            throw CocoaError(.fileWriteUnknown) as NSError
        }
        try png.write(to: screenshot)
        try attribute("com.apple.metadata:kMDItemIsScreenCapture", true, on: screenshot)

        let photo = image([
            "Blue Bottle Coffee",
            "Order #2231",
            "Oct 18, 2026  9:12 AM",
            "Latte  $5.50",
            "Croissant  $4.25",
            "Total $9.75",
            "Thank you for your order",
        ], size: CGSize(width: 896.25, height: 1152.75))   // 0x408c200000000000 / 0x4092c00000000000 at 0x100238728
        guard let jpeg = NSBitmapImageRep(cgImage: photo).representation(using: .jpeg, properties: [:]) else {
            throw CocoaError(.fileWriteUnknown) as NSError
        }
        try jpeg.write(to: folder.appendingPathComponent("IMG_2834.jpg"))

        try "Team sync notes\nDate: 2026-10-14\nAttendees: Riya, Sam and you\n- Ship onboarding v2 by Nov 1\n- Fix the export bug\n"
            .write(to: folder.appendingPathComponent("untitled.txt"), atomically: true, encoding: .utf8)
        try pdf(folder.appendingPathComponent("Quarterly report Q3 2026.pdf"), [
            "Quarterly report",
            "Q3 2026 results",
            "Revenue grew 12%",
        ])
        try pdf(folder.appendingPathComponent("document.pdf"), [
            "Boarding Pass",
            "Air India  AI 302",
            "Passenger: You",
            "From: Mumbai (BOM)  To: Tokyo (NRT)",
            "Date: 12 Nov 2026   Gate 21   Seat 14A",
        ])
        try Data(repeating: 1, count: 4096).write(to: folder.appendingPathComponent("Figma-125.2.dmg"))
        try Data(repeating: 2, count: 3072).write(to: folder.appendingPathComponent("a8f3e2b1c4d5e6f7a9b0.zip"))

        let then = Date.now.addingTimeInterval(-60)
        let stamps: [FileAttributeKey: Any] = [.modificationDate: then, .creationDate: then]
        for name in try fm.contentsOfDirectory(atPath: folder.path) where name != marker {
            try fm.setAttributes(stamps, ofItemAtPath: folder.appendingPathComponent(name).path)
        }
    }

    /// A PDF that looks printed: the lines, drawn one under another. Evidence
    /// (pdf 0x100237248): CGPDFContextCreateWithURL 0x10023730c on a 612 x 792
    /// page, a nil context throws CocoaError(.fileWriteUnknown) (0x10023735c),
    /// draw() with font 13 (fmov 0x100237330).
    private static func pdf(_ url: URL, _ lines: [String]) throws {
        var page = CGRect(x: 0, y: 0, width: 612, height: 792)
        guard let context = CGContext(url as CFURL, mediaBox: &page, nil) else {
            throw CocoaError(.fileWriteUnknown) as NSError
        }
        context.beginPDFPage(nil)
        draw(lines, size: page.size, font: 13, in: context)
        context.endPDFPage()
        context.closePDF()
    }

    /// A picture of the lines, as a camera might have taken it. Evidence
    /// (image 0x10023779c): Int(width)/Int(height) truncation (fcvtzs
    /// 0x100237828), CGBitmapContextCreate with bitsPerComponent 8,
    /// bytesPerRow 0, DeviceRGB, bitmapInfo 1 = premultipliedLast (0x100237854),
    /// draw() with font 22 (fmov 0x100237868), CGBitmapContextCreateImage
    /// (0x100237884), all force-unwrapped (brk 0x1002378c8/0x1002378cc).
    private static func image(_ lines: [String], size: CGSize) -> CGImage {
        let context = CGContext(data: nil, width: Int(size.width), height: Int(size.height),
                                bitsPerComponent: 8, bytesPerRow: 0,
                                space: CGColorSpaceCreateDeviceRGB(),
                                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        draw(lines, size: size, font: 22, in: context)
        return context.makeImage()!
    }

    /// Write the lines onto the page, top down — with AppKit, not CoreText.
    /// Evidence (draw 0x100236dd8): NSGraphicsContext.saveGraphicsState
    /// (0x100236e28), graphicsContextWithCGContext:flipped:false (0x100236e38),
    /// setCurrentContext (0x100236e50), NSColor.white.setFill (0x100236e6c),
    /// CGRect(origin: .zero, size:).fill() with the default compositing
    /// operation (currentContext.compositingOperation, 2 = copy when nil;
    /// 0x100236e90-0x100236ed3). Lines start at y = size.height - 70 (constant
    /// 0xc051800000000000 at 0x100236ee0), x = 60 (0x100236f08); the first line
    /// is boldSystemFont(ofSize:), the rest systemFontOfSize(ofSize:)
    /// (0x100237100-0x100237108); attributes [.font, .foregroundColor: black]
    /// (dictionaryLiteral 0x100237014); NSString.draw(at:withAttributes:)
    /// (0x1002370a8); y -= pointSize * 1.6 (0x1002370c0-0x1002370d4);
    /// restoreGraphicsState (0x100237114).
    private static func draw(_ lines: [String], size: CGSize, font: CGFloat, in context: CGContext) {
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(cgContext: context, flipped: false)
        NSColor.white.setFill()
        CGRect(origin: .zero, size: size).fill()
        var y = size.height - 70
        for (index, line) in lines.enumerated() {
            // The title is bold at 1.5× the size (fmul d10, d8, #1.5 then boldSystemFontOfSize: d10 at
            // 0x100237104); the step is pointSize × 1.6 (d13 = −1.6, 0x1002370d0).
            let face = index == 0 ? NSFont.boldSystemFont(ofSize: font * 1.5) : NSFont.systemFont(ofSize: font)
            (line as NSString).draw(at: CGPoint(x: 60, y: y), withAttributes: [.font: face, .foregroundColor: NSColor.black])
            y -= face.pointSize * 1.6
        }
        NSGraphicsContext.restoreGraphicsState()
    }

    /// Set a bit of metadata on a file, the way downloads and screenshots carry
    /// theirs — as extended attributes, plist-encoded. Evidence (attribute
    /// 0x10023740c): PropertyListSerialization.data(fromPropertyList:format:
    /// .binary (200), options: 0) THROWS on failure (0x100237490-0x100237578);
    /// then setxattr(url.path, name, bytes, count, 0, 0) over
    /// String.utf8CString (0x100237650), its result ignored.
    private static func attribute(_ name: String, _ value: Any, on url: URL) throws {
        let data = try PropertyListSerialization.data(fromPropertyList: value, format: .binary, options: 0)
        _ = data.withUnsafeBytes { bytes in
            setxattr(url.path, name, bytes.baseAddress, data.count, 0, 0)
        }
    }
}
