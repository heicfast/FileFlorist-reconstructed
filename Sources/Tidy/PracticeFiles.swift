import SwiftUI
import AppKit
import CoreGraphics
import CoreText
import ImageIO
import TidyCore

// Tidy/PracticeFiles.swift — the "File Florist Practice" folder of ten messy files, and the pill that makes them

/// The little pill shown while File Florist runs as a demo.
struct DemoPill: View {
    @Environment(AppModel.self) private var _model

    var body: some View {
        Button {
            _model.make(.card, from: URL(fileURLWithPath: "/"), title: "Practice")
        } label: {
            Label("Practice Files", systemImage: "leaf.fill")
        }
        .buttonStyle(.borderless)
        .help("Without a key, File Florist runs as a demo on its practice folder. History and Undo always work.")
    }
}

/// Makes and refreshes the practice folder: ten messy files (and one more that
/// arrives later, when auto-sort is on), so everything can be tried on them.
enum PracticeFiles {

    /// Where the practice folder lives: the home folder (tests get their own).
    static func folder(for profile: Profile) -> URL {
        let base = profile.isTest
            ? URL(fileURLWithPath: NSTemporaryDirectory(), isDirectory: true)
            : URL(fileURLWithPath: NSHomeDirectory(), isDirectory: true)
        return base.appendingPathComponent("File Florist Practice", isDirectory: true)
    }

    /// Make the ten messy files: an invoice, a scanned lease, a screenshot, a
    /// coffee receipt, meeting notes, a quarterly report, a boarding pass, a
    /// nameless zip, a ride receipt, and a duplicate of the invoice.
    ///
    /// Concurrency evidence: the original's make() is a single async function
    /// whose task runs its work directly (the disassembled body sets up ONE
    /// task with the main executor from 0x100757110 — no detached hop), and
    /// its draw() uses NSFont/NSGraphicsContext (0x100236f28/0x100236e28),
    /// which are main-thread-affine AppKit APIs. Our old Task.detached version
    /// ran those AppKit calls on a utility queue — on the macOS 26 CI runner
    /// the font subsystem deadlocked: the driven run's stage 14-22 windows
    /// went black mid-frame (the CA transaction never committed) while the AX
    /// tree stayed alive. Running the work on the main actor (like the
    /// original) removes the deadlock entirely.
    static func make(in folder: URL) async throws {
        try await MainActor.run { () throws -> () in
            try? FileManager.default.removeItem(at: folder)
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            try Data(".file-florist-practice".utf8)
                .write(to: folder.appendingPathComponent(".file-florist-practice"), options: .atomic)

            try pdf(folder.appendingPathComponent("invoice (3).pdf"), [
                "Amazon Web Services",
                "Invoice number: 4411-2290",
                "Invoice date: October 2, 2026",
                "Billing period: Sep 1 - Sep 30, 2026",
                "",
                "Amazon EC2 ............ $31.40",
                "Amazon S3 ............. $11.72",
                "Total due: $43.12",
            ])
            attribute("com.apple.metadata:kMDItemWhereFroms",
                      "https://console.aws.amazon.com/billing/",
                      on: folder.appendingPathComponent("invoice (3).pdf"))
            try FileManager.default.copyItem(
                at: folder.appendingPathComponent("invoice (3).pdf"),
                to: folder.appendingPathComponent("invoice (3) (1).pdf"))

            try pdf(folder.appendingPathComponent("ScannedDoc_0021.pdf"), [
                "Residential Lease Agreement",
                "This lease is made on March 1, 2026 between",
                "Greenview Apartments LLC (Landlord) and the Tenant",
                "Property: 22 Oak Street, Apt 4B",
                "Monthly rent: $1,850.00",
            ])
            try pdf(folder.appendingPathComponent("Quarterly report Q3 2026.pdf"), [
                "Quarterly report",
                "Revenue grew 12%",
            ])
            try pdf(folder.appendingPathComponent("Air India  AI 302.pdf"), [
                "Air India  AI 302",
                "From: Mumbai (BOM)  To: Tokyo (NRT)",
                "Date: 12 Nov 2026   Gate 21   Seat 14A",
            ])
            try pdf(folder.appendingPathComponent("receipt_8841.pdf"), [
                "Thanks for riding",
                "Trip on November 14, 2026",
                "Pickup: Bandra West  Drop-off: Lower Parel",
                "Fare ............ ₹412.00",
            ])
            try png(folder.appendingPathComponent("Screenshot 2026-10-21 at 4.32.11 PM.png"),
                    ["Screenshot 2026-10-21 at 4.32.11 PM"])
            attribute("com.apple.metadata:kMDItemIsScreenCapture", true,
                      on: folder.appendingPathComponent("Screenshot 2026-10-21 at 4.32.11 PM.png"))
            try png(folder.appendingPathComponent("IMG_2384.jpg"), [
                "Blue Bottle Coffee",
                "Oct 18, 2026  9:12 AM",
                "",
                "Croissant  $4.25",
                "",
                "Thank you for your order",
            ])
            try write(into: folder.appendingPathComponent("Team sync notes.txt"))
            try Data((0..<4096).map { _ in UInt8.random(in: 0...255) })
                .write(to: folder.appendingPathComponent("a8f3e2b1c4d5e6f7a9b0.zip"), options: .atomic)
        }
    }

    /// A new receipt lands in the practice folder — what auto-sort then picks up, a moment later.
    /// (Same main-actor shape as make — see the concurrency note above.)
    static func arrival(in folder: URL) async throws {
        try await MainActor.run { () throws -> () in
            try? FileManager.default.removeItem(at: folder.appendingPathComponent("receipt_9102.pdf"))
            try pdf(folder.appendingPathComponent("receipt_9102.pdf"), [
                "Your card was declined. Try a different card.",
                "",
                "Order total $89.00",
            ])
        }
    }

    // MARK: - The hands that make the mess

    /// A PDF that looks printed: the lines, drawn one under another.
    private static func pdf(_ url: URL, _ lines: [String]) throws {
        var page = CGRect(x: 0, y: 0, width: 595, height: 842)
        guard let context = CGContext(url as CFURL, mediaBox: &page, nil) else { return }
        context.beginPDFPage(nil)
        try draw(lines, size: page.size, font: 11, in: context)
        context.endPDFPage()
        context.closePDF()
    }

    /// A picture of the lines, as a camera might have taken it.
    private static func image(_ lines: [String], size: CGSize) -> CGImage {
        let context = CGContext(data: nil, width: Int(size.width), height: Int(size.height),
                                bitsPerComponent: 8, bytesPerRow: 0,
                                space: CGColorSpaceCreateDeviceRGB(),
                                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        context.setFillColor(CGColor(gray: 0.96, alpha: 1))
        context.fill(CGRect(origin: .zero, size: size))
        try? draw(lines, size: size, font: 14, in: context)
        return context.makeImage()!
    }

    /// Write the lines onto the page, top down. (CoreText, per the original's
    /// imports: _CTLineCreateWithAttributedString + _CTLineDraw + _CTLineGetTypographicBounds.)
    private static func draw(_ lines: [String], size: CGSize, font: CGFloat, in context: CGContext) throws {
        context.textPosition = CGPoint(x: 40, y: size.height - 40)
        for line in lines {
            let attributed = NSAttributedString(string: line, attributes: [
                .font: NSFont.systemFont(ofSize: font)
            ])
            CTLineDraw(CTLineCreateWithAttributedString(attributed), context)
            context.textPosition = CGPoint(x: 40, y: context.textPosition.y - font * 1.7)
        }
    }

    /// The meeting notes, as a text file someone forgot to name well.
    private static func write(into url: URL) throws {
        let notes = """
        Team sync notes
        Date: 2026-10-14
        Attendees: Riya, Sam and you

        - Ship onboarding v2 by Nov 1
        - Fix the export bug
        """
        try Data(notes.utf8).write(to: url, options: .atomic)
    }

    /// Set a bit of metadata on a file, the way downloads and screenshots carry
    /// theirs — as extended attributes (the binary imports _setxattr; kMDItem
    /// where-froms / screen-capture markers are xattrs, plist-encoded).
    private static func attribute(_ name: String, _ value: Any, on url: URL) {
        guard let data = try? PropertyListSerialization.data(fromPropertyList: value, format: .binary, options: 0) else { return }
        _ = url.path.withCString { path in
            name.withCString { key in
                data.withUnsafeBytes { bytes in
                    setxattr(path, key, bytes.baseAddress, data.count, 0, 0)
                }
            }
        }
    }

    /// Save a picture of the lines as an image file.
    private static func png(_ url: URL, _ lines: [String]) throws {
        let picture = image(lines, size: CGSize(width: 900, height: 600))
        guard let out = CGImageDestinationCreateWithURL(url as CFURL, "public.png" as CFString, 1, nil) else { return }
        CGImageDestinationAddImage(out, picture, nil)
        CGImageDestinationFinalize(out)
    }
}
