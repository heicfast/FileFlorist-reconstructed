// fontprobe.swift — run on the CI runner: which fonts the custom names in the
// reconstruction resolve to, and how wide the folder headline renders in each
// candidate at 34 pt (the driven original measures 616 px for "Your File Florist
// Practice folder is in order"; run 52295857508's rebuilt measured ~810 px).
//   swift scripts/licence_sim/fontprobe.swift
import AppKit

let names = ["HiraMinProN-W6", "HiraMinProN-W3", "HiraginoSans-W5", "HiraginoSans-W6", "HiraginoSans-W3"]
print("== available families containing Hira / Mincho")
for f in NSFontManager.shared.availableFontFamilies where f.contains("Hira") || f.contains("Mincho") {
    print("  family:", f, "→", (NSFontManager.shared.availableMembers(ofFontFamily: f) ?? []).compactMap { ($0 as? [Any])?.first as? String })
}
print("== PostScript-name resolution (NSFont(name:size:))")
for n in names {
    if let font = NSFont(name: n, size: 34) {
        print("  \(n) → \(font.fontName) / \(font.fontDescriptor.object(forKey: .fullName) as? String ?? "?") / family \(font.familyName ?? "?") weight \(font.weight)")
    } else {
        print("  \(n) → NIL (not installed)")
    }
}
let sample = "Your File Florist Practice folder is in order"
func width(_ font: NSFont) -> CGFloat { sample.size(withAttributes: [.font: font]).width }
print("== advance width of the headline sample at 34 pt")
for n in names {
    if let font = NSFont(name: n, size: 34) { print(String(format: "  %@: %.1f px", n, width(font))) }
}
let sys = NSFont.systemFont(ofSize: 34)
print(String(format: "  system 34: %.1f px", width(sys)))
if let d = sys.fontDescriptor.withDesign(.serif), let serif = NSFont(descriptor: d, size: 34) {
    print(String(format: "  system serif 34 (%@): %.1f px", serif.fontName, width(serif)))
    let bd = NSFontManager.shared.convert(serif, toHaveTrait: .boldFontMask)
    print(String(format: "  system serif bold 34 (%@): %.1f px", bd.fontName, width(bd)))
}
for n in ["TimesNewRomanPSMT", "TimesNewRomanPS-BoldMT", "Georgia-Bold", "Baskerville-SemiBold", "Didot-Bold", "Palatino-Bold"] {
    if let font = NSFont(name: n, size: 34) { print(String(format: "  %@: %.1f px", n, width(font))) }
}
