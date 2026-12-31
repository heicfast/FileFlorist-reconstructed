#!/bin/bash
# Local typecheck loop for File Florist reconstruction (Swift 6.2, Linux).
# Stubs: /home/z/my-project/stubs/<Module>/module.swift (never shipped)
# Sources are COPIED to /tmp/tc/<module> with purely mechanical transforms that
# neutralize Linux-only stdlib gaps (macOS CI always builds the real sources):
#   @Generable struct X  ->  struct X: Generable   (stub protocol, no macros)
#   @Guide(...) lines    ->  removed
#   static Regex lets    ->  nonisolated(unsafe)   (Linux Regex lacks Sendable)
#   $x.keyPath on a plain @Observable stored property -> Bindable(x).keyPath
#   NSApp?.x -> NSApp.x (the stub's NSApp is non-optional)
#   (the $ sugar for non-wrapper declarations does not resolve against the stub)
#   run[.speech.confidence] -> run[SpeechConfidenceAttribute.self]
#   NSDataDetector       ->  FFDataDetector        (init?(types: UInt64) only, as on macOS)
# plus a __linux_shim.swift companion file.
# Darwin-renamed ObjC names (propertyListWithData, stringByDeletingPathExtension)
# are rewritten to undefined identifiers — comments keep the selector names.
# Known Linux-only mixes (both compile on macOS — CI 52449840487 built
# Washi.swift, Vortex.swift is green on every run): Washi.swift:321 (axis) and
# Vortex.swift:422 (pose) mix CGFloat with Double arithmetic (CGFloat is a
# distinct struct on Linux, Double on macOS) — both get spelled-out Double
# conversions by the transforms below, with a NOTE if the source moves. The
# stub ImageRenderer is deliberately not @MainActor (the real NSView is, so
# BranchView.build() is MainActor on macOS and may call render(into:)).
# Usage: ./typecheck.sh [module] ; N=... controls head lines
set -u
export LD_LIBRARY_PATH=${FF_LIBS:-/tmp/lib:/tmp/tc/usr/lib/swift/linux:/tmp/tc/usr/lib/swift/host/compiler}
SWIFT=${SWIFTBIN:-$( [ -x /tmp/tc/usr/bin/swiftc ] && echo /tmp/tc/usr/bin || echo /tmp/toolchain/bin )}
# the symlink is the only thing /tmp/tc/usr holds; a careless `rm -rf /tmp/tc/*` removes it and would
# otherwise leave the gate silently green with no compiler at all
[ -e /tmp/tc/usr ] && [ -x /tmp/swift-full/usr/bin/swiftc ] && [ ! -x /tmp/tc/usr/bin/swiftc ] && ln -sfn /tmp/swift-full/usr /tmp/tc/usr
if [ ! -x "$SWIFT/swiftc" ]; then echo "NO TOOLCHAIN at $SWIFT — run scripts/toolchain_setup.sh (or set SWIFTBIN)"; exit 2; fi
REPO=$(cd "$(dirname "$0")/.." && pwd)
STUBS="$REPO/stubs"
# Scratch dirs are overridable so parallel agents on one machine do not race on the
# same .swiftmodule files (two `rm -f` + emit-module on one path = spurious FAIL):
#   FF_TC_STUBS (stub module dir), FF_TC_COPYROOT (copy-only source root).
BUILD=${FF_TC_STUBS:-/tmp/stubbuild}
CROOT=${FF_TC_COPYROOT:-/tmp/tc}
PROJ="$REPO"
MOD=${1:-TidyCore}
mkdir -p "$BUILD"

# 1. build stub modules (two passes so stub-stub deps resolve)
cd "$STUBS"
FAILS=" "
for pass in 1 2 3 4 5; do
for d in */; do
  M="${d%/}"
  # a stub that names its own type (EKEventStore.addAlarm(EKAlarm)) would otherwise
  # see the PREVIOUS build of its own module through -I and call the type ambiguous
  rm -f "$BUILD/$M.swiftmodule" "$BUILD/$M.swiftdoc" "$BUILD/$M.swiftsourceinfo"
  if ! "$SWIFT/swiftc" -emit-module -module-name "$M" -swift-version 5 \
       -I "$BUILD" -o "$BUILD/$M.swiftmodule" "$STUBS/$M/module.swift" 2>"$BUILD/$M.err"; then
    case " $FAILS" in *" $M "*) ;; *) FAILS="$FAILS$M " ;; esac
  else
    FAILS="${FAILS//$M /}"
  fi
done
done
# only a stub still missing after the last pass is a real failure (a pass-2 message
# was a false alarm whenever a later pass succeeded)
for M in $FAILS; do echo "STUB BUILD FAIL: $M"; head -3 "$BUILD/$M.err"; done

# 2. copy + mechanically transform sources
SRC="$PROJ/Sources/$MOD"
TC="$CROOT/$MOD"
rm -rf "$TC"; mkdir -p "$TC"
python3 - "$SRC" "$TC" << 'PYEOF'
import sys, re, os
src, dst = sys.argv[1], sys.argv[2]
for f in sorted(os.listdir(src)):
    if not f.endswith('.swift'): continue
    text = open(os.path.join(src, f), encoding='utf-8').read()
    text = re.sub(r'@Generable[ \t]*\n([ \t]*)((?:public |final |)*(?:struct|enum|class) [A-Za-z0-9_]+)([ \t]*\{)',
                  r'\1\2: Generable\3', text)
    text = re.sub(r'@Generable +((?:public |final |)*(?:struct|enum|class) [A-Za-z0-9_]+)([ \t]*\{)',
                  r'\1: Generable\2', text)
    text = re.sub(r'[ \t]*@Guide\((?:[^()"]|"(?:[^"\\]|\\.)*"|\([^()]*\))*\)[ \t]*\n', '', text)
    # @Generable's macro synthesises `struct PartiallyGenerated` (id + optional
    # properties): synthesize the same beside each struct for the stub protocol.
    partials = []
    for m in re.finditer(r'(?m)^(?:public |final |)*(?:struct|enum) ([A-Za-z0-9_]+)[^{\n]*: Generable[^\n{]*\{', text):
        start = m.end() - 1
        depth, i = 0, start
        while i < len(text):
            if text[i] == '{': depth += 1
            elif text[i] == '}':
                depth -= 1
                if depth == 0: break
            i += 1
        props = re.findall(r'(?m)^\s*var\s+([A-Za-z_][A-Za-z0-9_]*)\s*:\s*([^\n=]+?)\s*(?:=[^\n]*)?$', text[start + 1:i])
        if props:
            fields = ''.join('        var %s: %s? = nil\n' % (n, t) for n, t in props)
            partials.append('\nextension %s {\n    struct PartiallyGenerated: Sendable {\n        var id: Int = 0\n%s    }\n}\n' % (m.group(1), fields))
        elif 'enum ' in m.group(0).split('{')[0]:
            partials.append('\nextension %s { struct PartiallyGenerated: Sendable {} }\n' % m.group(1))
    text += ''.join(partials)
    # SettingsView tabs: `Tab(..., value: .general)` infers through the real
    # TabContentBuilder; the stub's builder cannot bind the implicit member, so
    # spell the base (harness only)
    text = re.sub(r'(Tab\("[^"\n]*", (?:systemImage: "[^"\n]*", )?value: )\.(\w+)\)', r'\1SettingsView.Pane.\2)', text)
    text = re.sub(r'([ \t]*)((?:private |public |internal )?static (?:let|var) [A-Za-z0-9_]+: Regex<)',
                  r'\1nonisolated(unsafe) \2', text)
    text = text.replace('DispatchSourceMemoryPressure', 'FFMemoryPressureWatch')
    # Darwin's libdispatch object classes (the real types of Browser.watcher and
    # AppModel.memoryWatch: fieldmd `qqýÿ_pSg`) — mapped onto the harness classes
    text = text.replace('OS_dispatch_source_memorypressure', 'FFMemoryPressureWatch')
    text = text.replace('OS_dispatch_source_vnode', 'FFVnodeWatch')
    text = text.replace('DispatchSourceFileSystemObject', 'FFVnodeWatch')
    # CoreText / CVPixelBuffer attribute names are NSAttributedString.Keys and
    # plain Strings in the harness (Keepsakes' ctKey/pixelKey helpers)
    text = re.sub(r'ctKey\((kCT\w+)\)', r'NSAttributedString.Key.\1', text)
    text = re.sub(r'pixelKey\((kCV\w+)\)', r'\1', text)
    text = text.replace('private func ctKey(_ name: CFString) -> NSAttributedString.Key { NSAttributedString.Key(name as String) }',
                        'private func ctKey(_ name: NSAttributedString.Key) -> NSAttributedString.Key { name }')
    text = text.replace('private func pixelKey(_ name: CFString) -> String { name as String }',
                        'private func pixelKey(_ name: String) -> String { name }')
    # `isolated deinit` (Swift 6.1; the 6.0.3 toolchain has no keyword for it)
    text = text.replace('isolated deinit {', 'deinit {')
    # SwiftUI's concrete `ButtonStyle` class (the default look) shares its name with
    # the protocol the stub declares; RecordingCard's button row uses the class
    text = text.replace('.buttonStyle(ButtonStyle())', '.buttonStyle(PlainButtonStyle())')
    text = text.replace('DefaultButtonStyle()', 'PlainButtonStyle()')
    # Darwin `struct stat`/`dirent` spellings used by Browser.list (Linux Glibc
    # has st_mtim and no d_namlen) — routed through the shim helper
    text = text.replace('info.st_mtimespec.tv_sec', 'info.st_mtim.tv_sec')
    text = text.replace('Int(entry.pointee.d_namlen)', 'ffNameLength(&entry.pointee)')
    text = text.replace('size: isDirectory ? 0 : info.st_size', 'size: isDirectory ? 0 : Int64(info.st_size)')  # off_t is Int64 on Darwin
    text = text.replace('.documentsDirectory', '.documentDirectory')  # Linux corelibs spelling
    # `#if hasSymbol(X)` needs a Swift 6.3+ compiler (Tidier.visionCapable, 7566058); this
    # harness runs 6.1.2, so the block is simply not taken here (harness only)
    text = re.sub(r'#if[ \t]+hasSymbol\((.*)\)[ \t]*$', r'#if false /* hasSymbol(\1) */', text, flags=re.M)
    text = text.replace('.assumingMemoryBound(to: ', '.ffCast(to: ')
    # the Swift 6.3.3 SDK name of the global defaults domain (NSGlobalDomain is
    # obsoleted on macOS, run 52729212588); corelibs spells it only as NSGlobalDomain
    text = text.replace('UserDefaults.globalDomain', 'NSGlobalDomain')
    # KVO on Progress (macOS-only on Linux's Foundation): route the one use
    # through a harness helper defined in the same transformed file
    if 'progress.observe(\\.fractionCompleted, options: [.new])' in text:
        text = text.replace('request.progress.observe(\\.fractionCompleted, options: [.new]) { value, _ in',
                            'FFProgressObservation.observing(request.progress) { value, _ in')
        text += '\nstruct FFProgressObservation { static func observing(_ progress: Progress, _ handler: @escaping (Progress, Any?) -> Void) -> FFProgressObservation { FFProgressObservation() }; func invalidate() {} }\n'

    # @Entry macros need SwiftUI's Entry macro (macOS-only); expand to a
    # computed property locally (typed and type-inferred forms both).
    text = re.sub(r'@Entry var ([A-Za-z0-9_]+)(?:: ([^=\n]+))? = [^\n]+',
                  (lambda m: 'var ' + m.group(1) + (': ' + m.group(2).strip() if m.group(2) else ': Bool') + '{ get { fatalError() } set { } }'), text)
    # @FocusState uses SwiftUI's macro; the stub exposes FocusStateAlias instead
    text = re.sub(r'@FocusState', '@FocusStateAlias', text)
    text = text.replace('FocusStateAlias<Bool>.BindingAlias', 'FocusStateAlias<Bool>.BindingAlias')
    text = text.replace('NSDataDetector(types:', 'FFDataDetector(types:')
    # Darwin's NSAttributedString(url:options:documentAttributes:) throws; Linux's is failable
    text = text.replace('try? NSAttributedString(url:', 'try? FFMakeAttributedString(url:')
    text = re.sub(r'\.currency\(code: [^(),]+, locale: [^(),]+\)(\s*\.precision\()', r'.number\1', text)
    # …and that rewrite leaves `case .money(let code)` unbound in the 6.2 branch of
    # an `#if compiler(>=6.3)` split (the 6.3 branch is inactive here and never
    # type-checked), so the binding becomes `_` in the copy — InsightChart.describe.
    text = re.sub(r'case \.money\(let code\):(\s*(?://[^\n]*\n\s*)*#if compiler\(>=6\.3\)\n)', r'case .money(_):\1', text)
    # Local harness only: the `$x` sugar for a PLAIN stored property of an
    # @Observable class (SwiftUI's Observable.projectedValue: Bindable<Self>)
    # does not resolve against the stub (SwiftUI's real declaration is
    # @_alwaysEmitIntoClient); the identical expansion is spelled out here.
    # Real source keeps `$session.items` (the original's field list has no
    # Bindable storage — fieldmd RenameWindow {session, _model}).
    text = re.sub(r'\$(session|model|settings)\.', r'Bindable(\1).', text)
    # Local harness only: corelibs Foundation has no FloatingPointFormatStyle
    # .currency(code:locale:) (the original uses it in Insights.money and
    # InsightChart.describe); the copy takes .number with the same precision.
    text = re.sub(r'\.currency\(code: [^(),]+, locale: [^(),]+\)(\s*\.precision\()', r'.number\1', text)
    # …and that rewrite leaves `case .money(let code)` unbound in the 6.2 branch of
    # an `#if compiler(>=6.3)` split (the 6.3 branch is inactive here and never
    # type-checked), so the binding becomes `_` in the copy — InsightChart.describe.
    text = re.sub(r'case \.money\(let code\):(\s*(?://[^\n]*\n\s*)*#if compiler\(>=6\.3\)\n)', r'case .money(_):\1', text)
    # The stub's NSApp is non-optional (making it `NSApplication!` blows the
    # local type-check budget on Vortex.pose's CGFloat algebra), so the
    # original's `NSApp?.activate(...)` (IUO on macOS) is spelled flat here.
    text = text.replace('NSApp?.', 'NSApp.')
    # Vortex.pose (0x10033eebc) mixes CGFloat components with Double algebra in
    # two closed forms; Foundation's many CGFloat<->Double operator overloads
    # make the Linux solver exceed its budget here *intermittently* (it was
    # seen failing at :422 or :424 on a loaded box). Spell the conversions out
    # locally; the real source keeps the original's arithmetic (CGFloat ==
    # Double on macOS — CI is green on this file).
    if f == 'Vortex.swift':
        old_point = ("let point = CGPoint(x: u * u * from.x + 2 * e * u * control.x + e * e * to.x,\n"
                     "                            y: u * u * from.y + 2 * e * u * control.y + e * e * to.y)\n"
                     "        let base = flight.fromSize + (flight.toSize - flight.fromSize) * e\n"
                     "        let size = base * (1 + 0.25 * sin(min(t * 1.6, 1) * .pi))")
        new_point = ("let fx = Double(from.x), fy = Double(from.y), cx = Double(control.x), cy = Double(control.y), tx = Double(to.x), ty = Double(to.y)\n"
                     "        let point = CGPoint(x: u * u * fx + 2 * e * u * cx + e * e * tx,\n"
                     "                            y: u * u * fy + 2 * e * u * cy + e * e * ty)\n"
                     "        let base = flight.fromSize + (flight.toSize - flight.fromSize) * CGFloat(e)\n"
                     "        let size = base * CGFloat(1 + 0.25 * sin(min(t * 1.6, 1) * .pi))")
        if old_point in text:
            text = text.replace(old_point, new_point)
        else:
            sys.stderr.write('NOTE: Vortex.pose CGFloat transform no longer matches (source changed?)\n')
    # Same class of mix in Washi.axis (B-spline evaluation): the closed form
    # over CGFloat parameters and Double t/t2/t3. Convert once at the top.
    if f == 'Washi.swift':
        old_axis = ("                func axis(_ p0: CGFloat, _ p1: CGFloat, _ p2: CGFloat, _ p3: CGFloat) -> CGFloat {\n"
                    "                    CGFloat(0.5 * (2 * p1 + (p2 - p0) * t\n")
        new_axis = ("                func axis(_ p0c: CGFloat, _ p1c: CGFloat, _ p2c: CGFloat, _ p3c: CGFloat) -> CGFloat {\n"
                    "                    let p0 = Double(p0c), p1 = Double(p1c), p2 = Double(p2c), p3 = Double(p3c)\n"
                    "                    return CGFloat(0.5 * (2 * p1 + (p2 - p0) * t\n")
        if old_axis in text:
            text = text.replace(old_axis, new_axis)
        else:
            sys.stderr.write('NOTE: Washi.axis CGFloat transform no longer matches (source changed?)\n')
    # The private ImageRenderer wrapper and BranchDrawHost (LivingBranch.swift;
    # Tidy/LivingBranch.o holds BranchView) are @MainActor in the source because
    # the real NSView (hence BranchView.build()) is too; the stub NSView is not
    # @MainActor (making it so cascades into Pond.swift Timer blocks the macOS
    # SDK accepts) — drop the two annotations, wherever they live.
    if '@MainActor func render(into layer: CALayer)' in text or '@MainActor func makeImage()' in text:
        for m in ('@MainActor func render(into layer: CALayer)', '@MainActor func makeImage()'):
            text = text.replace(m, m[len('@MainActor '):])
    # The 26.4 SDK's @State macro runs the initial value in a @MainActor thunk
    # (Welcome's `_initialStoredValue` 0x100345360 carries the executor check);
    # corelibs 6.0's property wrapper evaluates it in the nonisolated memberwise
    # init, so MacPermissions' isolated init needs the isolation borrowed here.
    text = text.replace('@State private var access = MacPermissions(model: .shared)',
                        '@State private var access = MainActor.assumeIsolated({ MacPermissions(model: .shared) })')
    # The SDK's View protocol is @MainActor, so a body may read the @MainActor
    # MacPermissions; the Linux stub's body requirement is not — borrow the
    # isolation for the one page whose body reads it.
    text = text.replace('struct PermissionsPage: View {', '@MainActor struct PermissionsPage: View {')
    # the IOPS power-source functions live in the IOKit.ps submodule on macOS
    # (`import IOKit.ps`, AppModel.easyGoing); the Linux stub is a flat module
    # (swiftc rejects a dotted -module-name), so the import is flattened here
    text = text.replace('import IOKit.ps', 'import IOKit')
    # macOS's SwiftUI re-exports AppKit; the Linux stubs do not — add the import
    # when the file uses AppKit types. (This Linux Foundation lacks
    # String(localized:) for literals — plain String(_:) for the typecheck.)
    if re.search(r'\bNS[A-Z]\w*', text) and 'import AppKit' not in text:
        text = 'import AppKit\n' + text
    text = text.replace('String(localized: ', 'String(')
    # (the old propertyListWithData rescue transform is gone — the lint below
    #  turns that selector spelling into an undefined identifier)
    # Linux: URLSession lives in FoundationNetworking; macOS Foundation has it all
    if 'URLSession' in text and 'FoundationNetworking' not in text:
        text = 'import FoundationNetworking\n' + text
    if 'CTLine' in text and 'import CoreText' not in text:
        text = 'import CoreText\n' + text
    text = re.sub(r'(?<=[ )])(result|match)\.date\b', r'\1.ffDate', text)
    text = text.replace("NSTextCheckingResult.CheckingType.date.rawValue", "NSTextCheckingResult.CheckingType.ffDateChecking.rawValue")
    # Darwin renamed ObjC names on import; corelibs Foundation still exposes the
    # old ones, so a selector spelling slipped past the local gate (run
    # 52473807907: propertyListWithData, stringByDeletingPathExtension). Rewrite
    # them into undefined identifiers so the gate fails the way macOS does.
    for bad in ('propertyListWithData', 'stringByDeletingPathExtension'):
        text = '\n'.join(l if l.lstrip().startswith('//') else re.sub(r'\b' + bad + r'\b', 'FF_DARWIN_RENAMED_' + bad, l)
                        for l in text.split('\n'))
    # Local-checker speedup only: spell `.font(.custom(...))`/`.font(.system(...))`
    # as `Font.custom/Font.system` — same call, trivial overload resolution. The
    # drop-hint and similar font chains are CI-proven (run 51771444081); the
    # local checker just times out resolving `.custom`/`.system` members inside
    # big expressions. Real source unchanged.
    text = re.sub(r'\.font\(\.custom\(', '.font(Font.custom(', text)
    text = re.sub(r'\.font\(\.system\(', '.font(Font.system(', text)
    text = re.sub(r'\.font\(\.title\)', '.font(Font.title)', text)
    text = re.sub(r'\.font\(\.headline\)', '.font(Font.headline)', text)
    text = re.sub(r'\.font\(\.body\)', '.font(Font.body)', text)
    text = re.sub(r'\.font\(\.caption\)', '.font(Font.caption)', text)
    # Task-isolation history (superseded): the original binary's scheduleSave
    # closures are isolated closures (swift_task_switch at ENTRY — the body
    # runs on the actor). The original toolchain inferred that from a plain
    # `self?.save()` (SE-0434, Swift 6.2-era, v5 mode). Xcode 26.6 (Swift
    # 6.3.3) stopped inferring in v5 mode, so the shipped source spells the
    # hop directly: `await self?.save()` — semantics identical, CI-green
    # (PhotoLooks precedent). No transform needed anymore.
    # The AppIntents stub models the REAL API surface (result(value:dialog:) on
    # the ReturnsValue protocol extension, $parameter.needsValue) — matching
    # the original's decoded perform() shapes. Xcode 26 resolves the contextual
    # static `.result(…)` on `some IntentResult & ReturnsValue<Int>` opaque
    # compositions; local swiftc 6.4.4 cannot (the known opaque-composition
    # gap) — so locally the calls are spelled through the concrete stub type
    # (transform only; the real source keeps the macOS-faithful form).
    text = re.sub(r'\.result\(value: ([A-Za-z0-9_\.]+), dialog: ("(?:[^"\\]|\\.)*")\)',
                  r'_ResultValue(value: \1)', text)
    text = text.replace('some ReturnsValue<Int>', '_ResultValue<Int>')
    open(os.path.join(dst, f), 'w', encoding='utf-8').write(text)
PYEOF

# 3. Linux-only Foundation shims (never part of the reconstruction)
cat > "$TC/__linux_shim.swift" << 'SHIM'
// LOCAL HARNESS ONLY: fills Foundation gaps on Linux (NSDataDetector + date).
// Shims mirror the macOS shapes: no CheckingType init, no
// stringByDeletingPathExtension (both were CI errors in run 52473807907).
// NSString: deletingPathExtension only — the SDK has no stringByDeletingPathExtension.
// The macOS build uses the real Foundation APIs; this file never ships.
import Foundation
import UniformTypeIdentifiers

// KVO on Progress (Progress.observe(_:options:changeHandler:), NSKeyValueObservingOptions,
// NSKeyValueObservingChange, NSKeyValueObservation) is macOS-only; SpeechLanguages.download
// observes fractionCompleted with it. SDK shapes; the Linux shim never fires the handler.
struct NSKeyValueObservingOptions: OptionSet { let rawValue: UInt; init(rawValue: UInt) { self.rawValue = rawValue } }
struct NSKeyValueObservingChange<Value> { var newValue: Value? { nil } }
final class NSKeyValueObservation { init() {} ; func invalidate() {} }
extension Progress {
    func observe<Value>(_ keyPath: KeyPath<Progress, Value>, options: NSKeyValueObservingOptions = [],
                        changeHandler: @escaping (Progress, NSKeyValueObservingChange<Value>) -> Void) -> NSKeyValueObservation { NSKeyValueObservation() }
}

final class FFDataDetector {
    init?(types: UInt64) throws {}
    func enumerateMatches(in string: String, options: NSString.EnumerationOptions, range: NSRange,
                          using block: (NSTextCheckingResult?, NSString.EnumerationOptions, UnsafeMutablePointer<ObjCBool>) -> Void) {}
    func matches(in string: String, options: NSString.CompareOptions = [], range: NSRange) -> [NSTextCheckingResult] { [] }
}

extension NSTextCheckingResult {
    var ffDate: Date? { nil }
}

// ProcessInfo.thermalState / isLowPowerModeEnabled are macOS-only (AppModel.easyGoing
// reads them beside IOPSGetProvidingPowerSourceType). SDK shapes; Linux answers nominal,
// never low-power.
extension ProcessInfo {
    enum ThermalState: Int { case nominal, fair, serious, critical }
    var thermalState: ThermalState { .nominal }
    var isLowPowerModeEnabled: Bool { false }
}
extension Unicode.Scalar {
    // macOS: Unicode.Scalar.wholeNumberValue (TextClues.number 0x1005a5580); the
    // Linux harness' corelibs snapshot spells it differently, so spell it here.
    var wholeNumberValue: Int? {
        let v = value
        if v >= 0x30 && v <= 0x39 { return Int(v - 0x30) }
        if v >= 0x660 && v <= 0x669 { return Int(v - 0x660) }
        if v >= 0x6F0 && v <= 0x6F9 { return Int(v - 0x6F0) }
        return nil
    }
}

// NSAttributedString(url:options:documentAttributes:) throws on macOS (what the
// source uses) and does not exist on Linux; the shim has the thrown shape.
func FFMakeAttributedString(url: URL, options: [String: Any], documentAttributes: UnsafeMutableRawPointer?) throws -> FFAttributedString {
    FFAttributedString(string: "")
}
struct FFAttributedString { let string: String }

extension NSTextCheckingResult.CheckingType {
    static var ffDateChecking: NSTextCheckingResult.CheckingType { NSTextCheckingResult.CheckingType(rawValue: 0) }
}
final class FFMemoryPressureWatch {
    func setEventHandler(_ handler: @escaping @Sendable () -> Void) {}
    func setCancelHandler(_ handler: @escaping @Sendable () -> Void) {}
    func cancel() {} ; func activate() {} ; func resume() {}
    var isCancelled: Bool { false }
}
// macOS-only DispatchSource.makeFileSystemObjectSource (Browser.watch) — SDK
// shapes: DispatchSource.FileSystemEvent with .write/.rename/.delete cases
// (Linux's Dispatch has neither the protocol nor the factory).
final class FFVnodeWatch {
    func setEventHandler(_ handler: @escaping @Sendable () -> Void) {}
    func setCancelHandler(_ handler: @escaping @Sendable () -> Void) {}
    func cancel() {} ; func resume() {}
}
extension DispatchSource {
    struct FFVnodeEvent: OptionSet {
        public let rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        public static let delete = FFVnodeEvent(rawValue: 0x1)
        public static let write = FFVnodeEvent(rawValue: 0x2)
        public static let rename = FFVnodeEvent(rawValue: 0x20)
    }
    static func makeFileSystemObjectSource(fileDescriptor fd: Int32, eventMask: FFVnodeEvent, queue: DispatchQueue? = nil) -> FFVnodeWatch { FFVnodeWatch() }
}
// macOS-only DispatchSource.makeMemoryPressureSource (AppModel.watchMemory) and
// the AppKit NSArgumentDomain constant (LaunchArguments) — both exist on macOS.
// SDK shapes: DispatchSource.MemoryPressureEvent (not an invented *Mask name),
// setEventHandler(_:) / setCancelHandler(_:) labels.
// (NSArgumentDomain / NSWorkspaceVolumeURLKey moved to the AppKit stub under their SDK names)
extension DispatchSource {
    struct MemoryPressureEvent: OptionSet {
        public let rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        public static let warning = MemoryPressureEvent(rawValue: 0x2)
        public static let critical = MemoryPressureEvent(rawValue: 0x4)
    }
    static func makeMemoryPressureSource(eventMask: MemoryPressureEvent, queue: DispatchQueue? = nil) -> FFMemoryPressureWatch { FFMemoryPressureWatch() }
}
// CoreServices FSEvents (macOS-only C API; FolderWatcher.watch(_:changes:) and
// stop()). Types as the SDK declares them: FSEventStreamRef = OpaquePointer.
typealias FSEventStreamEventId = UInt64
typealias FSEventStreamCreateFlags = UInt32
let kFSEventStreamEventIdSinceNow: FSEventStreamEventId = 0xFFFF_FFFF_FFFF_FFFF
struct FSEventStreamContext {
    var version: Int = 0
    var info: UnsafeMutableRawPointer? = nil
    var retain: (@convention(c) (UnsafeRawPointer?) -> UnsafeRawPointer?)? = nil
    var release: (@convention(c) (UnsafeRawPointer?) -> Void)? = nil
    var copyDescription: ((UnsafeRawPointer?) -> Unmanaged<NSString>?)? = nil
    init(version: Int = 0, info: UnsafeMutableRawPointer? = nil, retain: (@convention(c) (UnsafeRawPointer?) -> UnsafeRawPointer?)? = nil, release: (@convention(c) (UnsafeRawPointer?) -> Void)? = nil, copyDescription: ((UnsafeRawPointer?) -> Unmanaged<NSString>?)? = nil) {}
}
typealias FSEventStreamCallback = @convention(c) (UnsafeMutableRawPointer?, UnsafeMutableRawPointer?, Int, UnsafeMutableRawPointer, UnsafePointer<UInt32>, UnsafePointer<UInt64>?) -> Void
// corelibs Foundation has no CFArray / CFTimeInterval (the source's `as CFArray`). Exactly one
// set per block: 68c0daa and 4bedd94 each added one, bf4b6dd and 03937f5 each
// removed the other's — merged, none were left and the shim stopped building.
typealias CFArray = NSArray
typealias CFTimeInterval = Double
func FSEventStreamCreate(_ allocator: UnsafeRawPointer?, _ callback: FSEventStreamCallback?, _ context: UnsafeMutablePointer<FSEventStreamContext>?, _ pathsToWatch: CFArray?, _ sinceWhen: FSEventStreamEventId, _ latency: CFTimeInterval, _ flags: FSEventStreamCreateFlags) -> OpaquePointer? { nil }
func FSEventStreamSetDispatchQueue(_ stream: OpaquePointer, _ queue: DispatchQueue?) {}
func FSEventStreamStart(_ stream: OpaquePointer) -> Bool { false }
func FSEventStreamStop(_ stream: OpaquePointer) {}
func FSEventStreamInvalidate(_ stream: OpaquePointer) {}
func FSEventStreamRelease(_ stream: OpaquePointer) {}
extension UnsafeMutablePointer { func ffCast<T>(to: T.Type) -> UnsafeMutablePointer<T> { UnsafeMutablePointer<T>(OpaquePointer(self)) } }  // assumingMemoryBound(to:) is ObjC-interop only
extension UnsafeMutableRawPointer { func ffCast<T>(to: T.Type) -> UnsafeMutablePointer<T> { UnsafeMutablePointer<T>(OpaquePointer(self)) } }  // same, for the raw-pointer form
extension UnsafeRawPointer { func ffCast<T>(to: T.Type) -> UnsafePointer<T> { UnsafePointer<T>(OpaquePointer(self)) } }  // …and the immutable raw form
// Darwin's struct stat carries Finder flags; Linux's does not (Clean Up walk).
let UF_HIDDEN: Int32 = 0x8000  // macOS: #define UF_HIDDEN 0x8000 (int)
let O_EVTONLY: Int32 = 0x8000  // macOS: #define O_EVTONLY 0x8000 (open(2): events only)
// Darwin `dirent.d_namlen` (Browser.list): the length of d_name's C string.
func ffNameLength(_ entry: inout dirent) -> Int {
    withUnsafePointer(to: &entry.d_name) { $0.withMemoryRebound(to: CChar.self, capacity: 1024) { Int(strlen($0)) } }
}
extension stat { var st_flags: UInt32 { 0 } }  // macOS: __uint32_t st_flags
let SF_DATALESS: Int32 = 0x40000000  // macOS: #define SF_DATALESS 0x40000000 (bit 30: tbnz w8, #6 on st_flags byte 3 at 0x100409c2c); imported as Int32, st_flags is UInt32 (source needs UInt32(SF_DATALESS))
// macOS-only Color(nsColor:) (the SwiftUI stub stays free of an AppKit import cycle).
import SwiftUI
import AppKit
extension SwiftUI.Color { public init(nsColor: NSColor) { self.init() } }
// macOS-only NSAttributedString(url:options:documentAttributes:) (throws).
extension NSAttributedString {
    public convenience init?(url: URL, options: [String: Any] = [:], documentAttributes: UnsafeMutablePointer<NSDictionary?>?) throws {
        self.init(string: "")
    }
}
// macOS Foundation shapes the Linux corelibs lack (local harness only)
extension URLResourceKey { static var contentTypeKey: URLResourceKey { .typeIdentifierKey } }
extension URLResourceKey { static var contentType: URLResourceKey { .typeIdentifierKey } }   // (macOS names it .contentTypeKey — run 52743771962) = _NSURLContentTypeKey
extension URLResourceValues { var contentType: UTType? { nil } }
extension URLResourceKey { static var volumeAvailableCapacityForImportantUsageKey: URLResourceKey { .volumeAvailableCapacityKey } }
extension URLResourceValues { var volumeAvailableCapacityForImportantUsage: Int64? { nil } }
@_silgen_name("sysctlbyname") public func sysctlbyname(_ name: UnsafePointer<CChar>, _ oldp: UnsafeMutableRawPointer?, _ oldlenp: UnsafeMutablePointer<Int>?, _ newp: UnsafeRawPointer?, _ newlen: Int) -> Int
@_silgen_name("getxattr") public func ff_getxattr(_ path: UnsafePointer<CChar>, _ name: UnsafePointer<CChar>, _ value: UnsafeMutableRawPointer?, _ size: Int, _ position: UInt32, _ options: Int32) -> Int
@_silgen_name("setxattr") public func ff_setxattr(_ path: UnsafePointer<CChar>, _ name: UnsafePointer<CChar>, _ value: UnsafeRawPointer?, _ size: Int, _ position: UInt32, _ options: Int32) -> Int
@_silgen_name("removexattr") public func ff_removexattr(_ path: UnsafePointer<CChar>, _ name: UnsafePointer<CChar>, _ options: Int32) -> Int
// corelibs has no autoreleasepool (Darwin-only): a plain invocation
func autoreleasepool<U>(_ body: () throws -> U) rethrows -> U { try body() }
func getxattr(_ path: UnsafePointer<CChar>, _ name: UnsafePointer<CChar>, _ value: UnsafeMutableRawPointer?, _ size: Int, _ position: UInt32, _ options: Int32) -> Int { ff_getxattr(path, name, value, size, position, options) }
func setxattr(_ path: UnsafePointer<CChar>, _ name: UnsafePointer<CChar>, _ value: UnsafeRawPointer?, _ size: Int, _ position: UInt32, _ options: Int32) -> Int { ff_setxattr(path, name, value, size, position, options) }
func removexattr(_ path: UnsafePointer<CChar>, _ name: UnsafePointer<CChar>, _ options: Int32) -> Int { ff_removexattr(path, name, options) }
extension URL {
    public func setResourceValue(_ value: Any?, forKey key: String) throws {}
    public func resourceValues(forKeys keys: [String]) -> [String: Any]? { nil }
}
extension FileManager {
    public func trashItem(at url: URL, resultingItemURL: UnsafeMutablePointer<NSURL?>?) throws {}
}
// corelibs Foundation has no ListFormatter (Darwin-only): Permissions.swift joins
// the folder display names with the class method the binary calls
// (NSListFormatter + localizedStringByJoiningStrings:).
enum ListFormatter {
    static func localizedString(byJoining list: [String]) -> String { list.joined(separator: ", ") }
}
SHIM

# 4. build in-repo dependency modules first (same transforms)
declare -A DEPS=( [Tidy]="TidyCore FloristWidgetFace" [FloristWidgets]="FloristWidgetFace" )
for dep in ${DEPS[$MOD]:-}; do
  SRCDEP="$PROJ/Sources/$dep"
  TCDEP="$CROOT/$dep"
  # rebuild when any source file is newer than the module (the directory's own
  # mtime does not change on edits — a stale module hid new TidyCore members),
  # or when this script (the dep shim block lives in it) is newer than the module
  if [ ! -f "$BUILD/$dep.swiftmodule" ] || [ "$PROJ/scripts/typecheck.sh" -nt "$BUILD/$dep.swiftmodule" ] \
     || [ -n "$(find "$SRCDEP" -maxdepth 1 -name '*.swift' -newer "$BUILD/$dep.swiftmodule" -print -quit)" ]; then
    rm -rf "$TCDEP"; mkdir -p "$TCDEP"
    python3 - "$SRCDEP" "$TCDEP" << 'PYDEP'
import sys, re, os
src, dst = sys.argv[1], sys.argv[2]
for f in sorted(os.listdir(src)):
    if not f.endswith('.swift'): continue
    text = open(os.path.join(src, f), encoding='utf-8').read()
    text = re.sub(r'@Generable[ \t]*\n([ \t]*)((?:public |final |)*(?:struct|enum|class) [A-Za-z0-9_]+)([ \t]*\{)',
                  r'\1\2: Generable\3', text)
    text = re.sub(r'@Generable +((?:public |final |)*(?:struct|enum|class) [A-Za-z0-9_]+)([ \t]*\{)',
                  r'\1: Generable\2', text)
    text = re.sub(r'[ \t]*@Guide\((?:[^()"]|"(?:[^"\\]|\\.)*"|\([^()]*\))*\)[ \t]*\n', '', text)
    # @Generable's macro synthesises `struct PartiallyGenerated` (id + optional
    # properties): synthesize the same beside each struct for the stub protocol.
    partials = []
    for m in re.finditer(r'(?m)^(?:public |final |)*(?:struct|enum) ([A-Za-z0-9_]+)[^{\n]*: Generable[^\n{]*\{', text):
        start = m.end() - 1
        depth, i = 0, start
        while i < len(text):
            if text[i] == '{': depth += 1
            elif text[i] == '}':
                depth -= 1
                if depth == 0: break
            i += 1
        props = re.findall(r'(?m)^\s*var\s+([A-Za-z_][A-Za-z0-9_]*)\s*:\s*([^\n=]+?)\s*(?:=[^\n]*)?$', text[start + 1:i])
        if props:
            fields = ''.join('        var %s: %s? = nil\n' % (n, t) for n, t in props)
            partials.append('\nextension %s {\n    struct PartiallyGenerated: Sendable {\n        var id: Int = 0\n%s    }\n}\n' % (m.group(1), fields))
        elif 'enum ' in m.group(0).split('{')[0]:
            partials.append('\nextension %s { struct PartiallyGenerated: Sendable {} }\n' % m.group(1))
    text += ''.join(partials)
    # SettingsView tabs: `Tab(..., value: .general)` infers through the real
    # TabContentBuilder; the stub's builder cannot bind the implicit member, so
    # spell the base (harness only)
    text = re.sub(r'(Tab\("[^"\n]*", (?:systemImage: "[^"\n]*", )?value: )\.(\w+)\)', r'\1SettingsView.Pane.\2)', text)
    text = re.sub(r'([  ]*)((?:private |public |internal )?static (?:let|var) [A-Za-z0-9_]+: Regex<)',
                  r'\1nonisolated(unsafe) \2', text)
    text = text.replace('DispatchSourceMemoryPressure', 'FFMemoryPressureWatch')
    # Darwin's libdispatch object classes (the real types of Browser.watcher and
    # AppModel.memoryWatch: fieldmd `qqýÿ_pSg`) — mapped onto the harness classes
    text = text.replace('OS_dispatch_source_memorypressure', 'FFMemoryPressureWatch')
    text = text.replace('OS_dispatch_source_vnode', 'FFVnodeWatch')
    # `isolated deinit` (Swift 6.1; the 6.0.3 toolchain has no keyword for it)
    text = text.replace('isolated deinit {', 'deinit {')
    # SwiftUI's concrete `ButtonStyle` class (the default look) shares its name with
    # the protocol the stub declares; RecordingCard's button row uses the class
    text = text.replace('.buttonStyle(ButtonStyle())', '.buttonStyle(PlainButtonStyle())')
    # Darwin `struct stat`/`dirent` spellings used by Browser.list (Linux Glibc
    # has st_mtim and no d_namlen) — routed through the shim helper
    text = text.replace('info.st_mtimespec.tv_sec', 'info.st_mtim.tv_sec')
    text = text.replace('Int(entry.pointee.d_namlen)', 'ffNameLength(&entry.pointee)')
    text = text.replace('size: isDirectory ? 0 : info.st_size', 'size: isDirectory ? 0 : Int64(info.st_size)')  # off_t is Int64 on Darwin
    text = text.replace('.documentsDirectory', '.documentDirectory')  # Linux corelibs spelling
    # `#if hasSymbol(X)` needs a Swift 6.3+ compiler (Tidier.visionCapable, 7566058); this
    # harness runs 6.1.2, so the block is simply not taken here (harness only)
    text = re.sub(r'#if[ \t]+hasSymbol\((.*)\)[ \t]*$', r'#if false /* hasSymbol(\1) */', text, flags=re.M)
    text = text.replace('.assumingMemoryBound(to: ', '.ffCast(to: ')
    # the Swift 6.3.3 SDK name of the global defaults domain (NSGlobalDomain is
    # obsoleted on macOS, run 52729212588); corelibs spells it only as NSGlobalDomain
    text = text.replace('UserDefaults.globalDomain', 'NSGlobalDomain')
    # @FocusState uses SwiftUI's macro; the stub exposes FocusStateAlias instead
    text = re.sub(r'@FocusState', '@FocusStateAlias', text)
    text = text.replace('FocusStateAlias<Bool>.BindingAlias', 'FocusStateAlias<Bool>.BindingAlias')
    text = text.replace('NSDataDetector(types:', 'FFDataDetector(types:')
    # Darwin's NSAttributedString(url:options:documentAttributes:) throws; Linux's is failable
    text = text.replace('try? NSAttributedString(url:', 'try? FFMakeAttributedString(url:')
    text = re.sub(r'\.currency\(code: [^(),]+, locale: [^(),]+\)(\s*\.precision\()', r'.number\1', text)
    # …and that rewrite leaves `case .money(let code)` unbound in the 6.2 branch of
    # an `#if compiler(>=6.3)` split (the 6.3 branch is inactive here and never
    # type-checked), so the binding becomes `_` in the copy — InsightChart.describe.
    text = re.sub(r'case \.money\(let code\):(\s*(?://[^\n]*\n\s*)*#if compiler\(>=6\.3\)\n)', r'case .money(_):\1', text)
    # the IOPS power-source functions live in the IOKit.ps submodule on macOS
    # (`import IOKit.ps`, AppModel.easyGoing); the Linux stub is a flat module
    # (swiftc rejects a dotted -module-name), so the import is flattened here
    text = text.replace('import IOKit.ps', 'import IOKit')
    # macOS's SwiftUI re-exports AppKit; the Linux stubs do not — add the import
    # when the file uses AppKit types. (This Linux Foundation lacks
    # String(localized:) for literals — plain String(_:) for the typecheck.)
    if re.search(r'\bNS[A-Z]\w*', text) and 'import AppKit' not in text:
        text = 'import AppKit\n' + text
    text = text.replace('String(localized: ', 'String(')
    # (the old propertyListWithData rescue transform is gone — the lint below
    #  turns that selector spelling into an undefined identifier)
    # Linux: URLSession lives in FoundationNetworking; macOS Foundation has it all
    if 'URLSession' in text and 'FoundationNetworking' not in text:
        text = 'import FoundationNetworking\n' + text
    if 'CTLine' in text and 'import CoreText' not in text:
        text = 'import CoreText\n' + text
    text = re.sub(r'(?<=[ )])(result|match)\.date\b', r'\1.ffDate', text)
    text = text.replace('NSTextCheckingResult.CheckingType.date.rawValue', 'NSTextCheckingResult.CheckingType.ffDateChecking.rawValue')
    # Darwin renamed ObjC names on import; corelibs Foundation still exposes the
    # old ones, so a selector spelling slipped past the local gate (run
    # 52473807907: propertyListWithData, stringByDeletingPathExtension). Rewrite
    # them into undefined identifiers so the gate fails the way macOS does.
    for bad in ('propertyListWithData', 'stringByDeletingPathExtension'):
        text = '\n'.join(l if l.lstrip().startswith('//') else re.sub(r'\b' + bad + r'\b', 'FF_DARWIN_RENAMED_' + bad, l)
                        for l in text.split('\n'))
    open(os.path.join(dst, f), 'w', encoding='utf-8').write(text)
PYDEP
    if [ "$dep" = "TidyCore" ]; then
      cat > "$TCDEP/__linux_shim.swift" << 'SHIM'
import Foundation
import UniformTypeIdentifiers

// KVO on Progress (Progress.observe(_:options:changeHandler:), NSKeyValueObservingOptions,
// NSKeyValueObservingChange, NSKeyValueObservation) is macOS-only; SpeechLanguages.download
// observes fractionCompleted with it. SDK shapes; the Linux shim never fires the handler.
struct NSKeyValueObservingOptions: OptionSet { let rawValue: UInt; init(rawValue: UInt) { self.rawValue = rawValue } }
struct NSKeyValueObservingChange<Value> { var newValue: Value? { nil } }
final class NSKeyValueObservation { init() {} ; func invalidate() {} }
extension Progress {
    func observe<Value>(_ keyPath: KeyPath<Progress, Value>, options: NSKeyValueObservingOptions = [],
                        changeHandler: @escaping (Progress, NSKeyValueObservingChange<Value>) -> Void) -> NSKeyValueObservation { NSKeyValueObservation() }
}
final class FFDataDetector {
    init?(types: UInt64) throws {}
    func enumerateMatches(in string: String, options: NSString.EnumerationOptions, range: NSRange,
                          using block: (NSTextCheckingResult?, NSString.EnumerationOptions, UnsafeMutablePointer<ObjCBool>) -> Void) {}
    func matches(in string: String, options: NSString.CompareOptions = [], range: NSRange) -> [NSTextCheckingResult] { [] }
}
extension NSTextCheckingResult {
    var ffDate: Date? { nil }
}

// ProcessInfo.thermalState / isLowPowerModeEnabled are macOS-only (AppModel.easyGoing
// reads them beside IOPSGetProvidingPowerSourceType). SDK shapes; Linux answers nominal,
// never low-power.
extension ProcessInfo {
    enum ThermalState: Int { case nominal, fair, serious, critical }
    var thermalState: ThermalState { .nominal }
    var isLowPowerModeEnabled: Bool { false }
}
extension Unicode.Scalar {
    // macOS: Unicode.Scalar.wholeNumberValue (TextClues.number 0x1005a5580); the
    // Linux harness' corelibs snapshot spells it differently, so spell it here.
    var wholeNumberValue: Int? {
        let v = value
        if v >= 0x30 && v <= 0x39 { return Int(v - 0x30) }
        if v >= 0x660 && v <= 0x669 { return Int(v - 0x660) }
        if v >= 0x6F0 && v <= 0x6F9 { return Int(v - 0x6F0) }
        return nil
    }
}
// NSAttributedString(url:options:documentAttributes:) throws on macOS (what the
// source uses) and does not exist on Linux; the shim has the thrown shape.
func FFMakeAttributedString(url: URL, options: [String: Any], documentAttributes: UnsafeMutableRawPointer?) throws -> FFAttributedString {
    FFAttributedString(string: "")
}
struct FFAttributedString { let string: String }

extension NSTextCheckingResult.CheckingType {
    static var ffDateChecking: NSTextCheckingResult.CheckingType { NSTextCheckingResult.CheckingType(rawValue: 0) }
}
final class FFMemoryPressureWatch {
    func setEventHandler(_ handler: @escaping @Sendable () -> Void) {}
    func setCancelHandler(_ handler: @escaping @Sendable () -> Void) {}
    func cancel() {} ; func activate() {} ; func resume() {}
    var isCancelled: Bool { false }
}
// macOS-only DispatchSource.makeFileSystemObjectSource (Browser.watch) — SDK
// shapes: DispatchSource.FileSystemEvent with .write/.rename/.delete cases
// (Linux's Dispatch has neither the protocol nor the factory).
final class FFVnodeWatch {
    func setEventHandler(_ handler: @escaping @Sendable () -> Void) {}
    func setCancelHandler(_ handler: @escaping @Sendable () -> Void) {}
    func cancel() {} ; func resume() {}
}
extension DispatchSource {
    struct FFVnodeEvent: OptionSet {
        public let rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        public static let delete = FFVnodeEvent(rawValue: 0x1)
        public static let write = FFVnodeEvent(rawValue: 0x2)
        public static let rename = FFVnodeEvent(rawValue: 0x20)
    }
    static func makeFileSystemObjectSource(fileDescriptor fd: Int32, eventMask: FFVnodeEvent, queue: DispatchQueue? = nil) -> FFVnodeWatch { FFVnodeWatch() }
}
// macOS-only DispatchSource.makeMemoryPressureSource (AppModel.watchMemory) and
// the AppKit NSArgumentDomain constant (LaunchArguments) — both exist on macOS.
// SDK shapes: DispatchSource.MemoryPressureEvent (not an invented *Mask name),
// setEventHandler(_:) / setCancelHandler(_:) labels.
// (NSArgumentDomain / NSWorkspaceVolumeURLKey moved to the AppKit stub under their SDK names)
extension DispatchSource {
    struct MemoryPressureEvent: OptionSet {
        public let rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        public static let warning = MemoryPressureEvent(rawValue: 0x2)
        public static let critical = MemoryPressureEvent(rawValue: 0x4)
    }
    static func makeMemoryPressureSource(eventMask: MemoryPressureEvent, queue: DispatchQueue? = nil) -> FFMemoryPressureWatch { FFMemoryPressureWatch() }
}
// CoreServices FSEvents (macOS-only C API; FolderWatcher.watch(_:changes:) and
// stop()). Types as the SDK declares them: FSEventStreamRef = OpaquePointer.
typealias FSEventStreamEventId = UInt64
typealias FSEventStreamCreateFlags = UInt32
let kFSEventStreamEventIdSinceNow: FSEventStreamEventId = 0xFFFF_FFFF_FFFF_FFFF
struct FSEventStreamContext {
    var version: Int = 0
    var info: UnsafeMutableRawPointer? = nil
    var retain: (@convention(c) (UnsafeRawPointer?) -> UnsafeRawPointer?)? = nil
    var release: (@convention(c) (UnsafeRawPointer?) -> Void)? = nil
    var copyDescription: ((UnsafeRawPointer?) -> Unmanaged<NSString>?)? = nil
    init(version: Int = 0, info: UnsafeMutableRawPointer? = nil, retain: (@convention(c) (UnsafeRawPointer?) -> UnsafeRawPointer?)? = nil, release: (@convention(c) (UnsafeRawPointer?) -> Void)? = nil, copyDescription: ((UnsafeRawPointer?) -> Unmanaged<NSString>?)? = nil) {}
}
typealias FSEventStreamCallback = @convention(c) (UnsafeMutableRawPointer?, UnsafeMutableRawPointer?, Int, UnsafeMutableRawPointer, UnsafePointer<UInt32>, UnsafePointer<UInt64>?) -> Void
// corelibs Foundation has no CFArray / CFTimeInterval (the source's `as CFArray`). Exactly one
// set per block: 68c0daa and 4bedd94 each added one, bf4b6dd and 03937f5 each
// removed the other's — merged, none were left and the shim stopped building.
typealias CFArray = NSArray
typealias CFTimeInterval = Double
func FSEventStreamCreate(_ allocator: UnsafeRawPointer?, _ callback: FSEventStreamCallback?, _ context: UnsafeMutablePointer<FSEventStreamContext>?, _ pathsToWatch: CFArray?, _ sinceWhen: FSEventStreamEventId, _ latency: CFTimeInterval, _ flags: FSEventStreamCreateFlags) -> OpaquePointer? { nil }
func FSEventStreamSetDispatchQueue(_ stream: OpaquePointer, _ queue: DispatchQueue?) {}
func FSEventStreamStart(_ stream: OpaquePointer) -> Bool { false }
func FSEventStreamStop(_ stream: OpaquePointer) {}
func FSEventStreamInvalidate(_ stream: OpaquePointer) {}
func FSEventStreamRelease(_ stream: OpaquePointer) {}
extension UnsafeMutablePointer { func ffCast<T>(to: T.Type) -> UnsafeMutablePointer<T> { UnsafeMutablePointer<T>(OpaquePointer(self)) } }  // assumingMemoryBound(to:) is ObjC-interop only
extension UnsafeMutableRawPointer { func ffCast<T>(to: T.Type) -> UnsafeMutablePointer<T> { UnsafeMutablePointer<T>(OpaquePointer(self)) } }  // same, for the raw-pointer form
extension UnsafeRawPointer { func ffCast<T>(to: T.Type) -> UnsafePointer<T> { UnsafePointer<T>(OpaquePointer(self)) } }  // …and the immutable raw form
// Darwin's struct stat carries Finder flags; Linux's does not (Clean Up walk).
let UF_HIDDEN: Int32 = 0x8000  // macOS: #define UF_HIDDEN 0x8000 (int)
let O_EVTONLY: Int32 = 0x8000  // macOS: #define O_EVTONLY 0x8000 (open(2): events only)
// Darwin `dirent.d_namlen` (Browser.list): the length of d_name's C string.
func ffNameLength(_ entry: inout dirent) -> Int {
    withUnsafePointer(to: &entry.d_name) { $0.withMemoryRebound(to: CChar.self, capacity: 1024) { Int(strlen($0)) } }
}
extension stat { var st_flags: UInt32 { 0 } }  // macOS: __uint32_t st_flags
let SF_DATALESS: Int32 = 0x40000000  // macOS: #define SF_DATALESS 0x40000000 (bit 30: tbnz w8, #6 on st_flags byte 3 at 0x100409c2c); imported as Int32, st_flags is UInt32 (source needs UInt32(SF_DATALESS))
// macOS Foundation shapes the Linux corelibs lack (local harness only)
extension URLResourceKey { static var contentTypeKey: URLResourceKey { .typeIdentifierKey } }
extension URLResourceKey { static var contentType: URLResourceKey { .typeIdentifierKey } }   // (macOS names it .contentTypeKey — run 52743771962) = _NSURLContentTypeKey
extension URLResourceValues { var contentType: UTType? { nil } }
extension URLResourceKey { static var volumeAvailableCapacityForImportantUsageKey: URLResourceKey { .volumeAvailableCapacityKey } }
extension URLResourceValues { var volumeAvailableCapacityForImportantUsage: Int64? { nil } }
@_silgen_name("sysctlbyname") public func sysctlbyname(_ name: UnsafePointer<CChar>, _ oldp: UnsafeMutableRawPointer?, _ oldlenp: UnsafeMutablePointer<Int>?, _ newp: UnsafeRawPointer?, _ newlen: Int) -> Int
@_silgen_name("getxattr") public func ff_getxattr(_ path: UnsafePointer<CChar>, _ name: UnsafePointer<CChar>, _ value: UnsafeMutableRawPointer?, _ size: Int, _ position: UInt32, _ options: Int32) -> Int
@_silgen_name("setxattr") public func ff_setxattr(_ path: UnsafePointer<CChar>, _ name: UnsafePointer<CChar>, _ value: UnsafeRawPointer?, _ size: Int, _ position: UInt32, _ options: Int32) -> Int
@_silgen_name("removexattr") public func ff_removexattr(_ path: UnsafePointer<CChar>, _ name: UnsafePointer<CChar>, _ options: Int32) -> Int
// corelibs has no autoreleasepool (Darwin-only): a plain invocation
func autoreleasepool<U>(_ body: () throws -> U) rethrows -> U { try body() }
func getxattr(_ path: UnsafePointer<CChar>, _ name: UnsafePointer<CChar>, _ value: UnsafeMutableRawPointer?, _ size: Int, _ position: UInt32, _ options: Int32) -> Int { ff_getxattr(path, name, value, size, position, options) }
func setxattr(_ path: UnsafePointer<CChar>, _ name: UnsafePointer<CChar>, _ value: UnsafeRawPointer?, _ size: Int, _ position: UInt32, _ options: Int32) -> Int { ff_setxattr(path, name, value, size, position, options) }
func removexattr(_ path: UnsafePointer<CChar>, _ name: UnsafePointer<CChar>, _ options: Int32) -> Int { ff_removexattr(path, name, options) }
extension URL {
    public func setResourceValue(_ value: Any?, forKey key: String) throws {}
    public func resourceValues(forKeys keys: [String]) -> [String: Any]? { nil }
}
extension FileManager {
    public func trashItem(at url: URL, resultingItemURL: UnsafeMutablePointer<NSURL?>?) throws {}
}
// corelibs Foundation has no ListFormatter (Darwin-only): Permissions.swift joins
// the folder display names with the class method the binary calls
// (NSListFormatter + localizedStringByJoiningStrings:).
enum ListFormatter {
    static func localizedString(byJoining list: [String]) -> String { list.joined(separator: ", ") }
}
SHIM
    fi
    "$SWIFT/swiftc" -emit-module -module-name "$dep" -swift-version 5 -enable-bare-slash-regex \
      -I "$BUILD" -o "$BUILD/$dep.swiftmodule" "$TCDEP"/*.swift 2>/tmp/em_$$  || { echo "DEP BUILD FAIL: $dep"; head -5 /tmp/em_$$; }
  fi
done

# 5. typecheck
cd "$PROJ"
FILES=("$TC"/*.swift)
# The full log is written first and only then previewed: piping swiftc straight
# into `head` closed the pipe early (SIGPIPE), killed the compile after the
# first warnings and reported "0 errors" for sources that do not build (the
# 52446143131 `for … in group` miss, session 34).
# -continue-building-after-errors: otherwise the driver stops scheduling after the
# first failing file and hides the other files' errors (run 52473807907 showed
# five errors that the gate revealed only one file at a time).
"$SWIFT/swiftc" -typecheck -parse-as-library -swift-version 5 -enable-bare-slash-regex -continue-building-after-errors \
  -I "$BUILD" -module-name "$MOD" "${FILES[@]}" > /tmp/typecheck_$MOD.log 2>&1
# Definite-initialization pass: `-typecheck` never runs the mandatory SIL
# passes, so "return from initializer without initializing all stored
# properties" and friends pass it (run 52494311216: Updates.rehearsal, 0
# errors locally). Emitting a module runs SILGen + DI on every body.
"$SWIFT/swiftc" -emit-module -parse-as-library -swift-version 5 -enable-bare-slash-regex -continue-building-after-errors \
  -I "$BUILD" -module-name "$MOD" -o "$BUILD/${MOD}_di.swiftmodule" "${FILES[@]}" > /tmp/di_$MOD.log 2>&1
head -${N:-50} /tmp/typecheck_$MOD.log
echo "=== $(grep -c ': error:' /tmp/typecheck_$MOD.log) errors, $(grep -c ': warning:' /tmp/typecheck_$MOD.log) warnings in $MOD ==="
DI=$(grep -c ': error:' /tmp/di_$MOD.log)
[ "$DI" = 0 ] || { echo "=== $DI definite-initialization errors (module emission) in $MOD ==="; grep ': error:' /tmp/di_$MOD.log | sed -E 's#^.*/(Sources/[^:]+|[^/]+\.swift):([0-9]+):[0-9]+: error: #\1:\2 #' | sort -u | head -${N:-50}; }
# Where the errors are (one line per file) — a quick read on stub gaps vs. source bugs.
grep ': error:' /tmp/typecheck_$MOD.log | sed -E 's#^.*/([^/]+\.swift):[0-9]+:[0-9]+: error: .*#\1#' | sort | uniq -c | sort -rn | sed 's/^/    /' 
