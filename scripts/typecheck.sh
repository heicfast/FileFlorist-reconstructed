#!/bin/bash
# Local typecheck loop for File Florist reconstruction (Swift 6.2, Linux).
# Stubs: /home/z/my-project/stubs/<Module>/module.swift (never shipped)
# Sources are COPIED to /tmp/tc/<module> with purely mechanical transforms that
# neutralize Linux-only stdlib gaps (macOS CI always builds the real sources):
#   @Generable struct X  ->  struct X: Generable   (stub protocol, no macros)
#   @Guide(...) lines    ->  removed
#   static Regex lets    ->  nonisolated(unsafe)   (Linux Regex lacks Sendable)
#   run[.speech.confidence] -> run[SpeechConfidenceAttribute.self]
#   NSDataDetector       ->  FFDataDetector        (+ .date -> .ffDate)
# plus a __linux_shim.swift companion file.
# Usage: ./typecheck.sh [module] ; N=... controls head lines
set -u
export LD_LIBRARY_PATH=/tmp/lib
SWIFT=${SWIFTBIN:-/tmp/toolchain/usr/bin}
REPO=$(cd "$(dirname "$0")/.." && pwd)
STUBS="$REPO/stubs"
BUILD=/tmp/stubbuild
PROJ="$REPO"
MOD=${1:-TidyCore}
mkdir -p "$BUILD"

# 1. build stub modules (two passes so stub-stub deps resolve)
cd "$STUBS"
for pass in 1 2; do
for d in */; do
  M="${d%/}"
  if ! "$SWIFT/swiftc" -emit-module -module-name "$M" -swift-version 5 \
       -I "$BUILD" -o "$BUILD/$M.swiftmodule" "$STUBS/$M/module.swift" 2>"$BUILD/$M.err"; then
    [ "$pass" = 2 ] && echo "STUB BUILD FAIL: $M" && head -3 "$BUILD/$M.err"
  fi
done
done

# 2. copy + mechanically transform sources
SRC="$PROJ/Sources/$MOD"
TC="/tmp/tc/$MOD"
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
    text = re.sub(r'[ \t]*@Guide\([^)]*\)[ \t]*\n', '', text)
    text = re.sub(r'([ \t]*)((?:private |public |internal )?static (?:let|var) [A-Za-z0-9_]+: Regex<)',
                  r'\1nonisolated(unsafe) \2', text)
    text = text.replace('DispatchSourceMemoryPressure', 'FFMemoryPressureWatch')
    text = re.sub(r'@Entry var ([A-Za-z0-9_]+): ([^=\n]+)= [^\n]+', r'var \1: \2{ get { fatalError() } set { } }', text)
    # @Entry macros need SwiftUI's Entry macro (macOS-only); expand to a computed property locally
    text = re.sub(r'@Entry var ([A-Za-z0-9_]+): ([^=\n]+)= [^\n]+',
                  r'var \1: \2{ get { fatalError() } set { } }', text)
    # @Entry macros need SwiftUI's Entry macro (macOS-only); expand to a computed property locally
    text = re.sub(r'@Entry var ([A-Za-z0-9_]+): ([^=\n]+)= [^\n]+',
                  r'var \1: \2{ get { fatalError() } set { } }', text)
    text = text.replace('NSDataDetector(types:', 'FFDataDetector(types:')
    text = re.sub(r'(?<=[ )])(result|match)\.date\b', r'\1.ffDate', text)
    text = text.replace("NSTextCheckingResult.CheckingType.date.rawValue", "NSTextCheckingResult.CheckingType.ffDateChecking.rawValue")
    open(os.path.join(dst, f), 'w', encoding='utf-8').write(text)
PYEOF

# 3. Linux-only Foundation shims (never part of the reconstruction)
cat > "$TC/__linux_shim.swift" << 'SHIM'
// LOCAL HARNESS ONLY: fills Foundation gaps on Linux (NSDataDetector + date).
// The macOS build uses the real Foundation APIs; this file never ships.
import Foundation

final class FFDataDetector {
    init?(types: UInt64) throws {}
    func enumerateMatches(in string: String, options: NSString.EnumerationOptions, range: NSRange,
                          using block: (NSTextCheckingResult?, NSString.EnumerationOptions, UnsafeMutablePointer<ObjCBool>) -> Void) {}
}

extension NSTextCheckingResult {
    var ffDate: Date? { nil }
}

extension NSTextCheckingResult.CheckingType {
    static var ffDateChecking: NSTextCheckingResult.CheckingType { NSTextCheckingResult.CheckingType(rawValue: 0) }
}
final class FFMemoryPressureWatch {}
@_silgen_name("getxattr") public func ff_getxattr(_ path: UnsafePointer<CChar>, _ name: UnsafePointer<CChar>, _ value: UnsafeMutableRawPointer?, _ size: Int, _ position: UInt32, _ options: Int32) -> Int
@_silgen_name("setxattr") public func ff_setxattr(_ path: UnsafePointer<CChar>, _ name: UnsafePointer<CChar>, _ value: UnsafeRawPointer?, _ size: Int, _ position: UInt32, _ options: Int32) -> Int
@_silgen_name("removexattr") public func ff_removexattr(_ path: UnsafePointer<CChar>, _ name: UnsafePointer<CChar>, _ options: Int32) -> Int
func getxattr(_ path: UnsafePointer<CChar>, _ name: UnsafePointer<CChar>, _ value: UnsafeMutableRawPointer?, _ size: Int, _ position: UInt32, _ options: Int32) -> Int { ff_getxattr(path, name, value, size, position, options) }
func setxattr(_ path: UnsafePointer<CChar>, _ name: UnsafePointer<CChar>, _ value: UnsafeRawPointer?, _ size: Int, _ position: UInt32, _ options: Int32) -> Int { ff_setxattr(path, name, value, size, position, options) }
func removexattr(_ path: UnsafePointer<CChar>, _ name: UnsafePointer<CChar>, _ options: Int32) -> Int { ff_removexattr(path, name, options) }
extension URL {
    public func setResourceValue(_ value: Any?, forKey key: String) throws {}
    public func resourceValues(forKeys keys: [String]) -> [String: Any]? { nil }
}
extension FileManager {
    public func trashItem(at url: URL, resultingItemURL: UnsafeMutablePointer<URL>?) throws {}
}
@_silgen_name("getxattr_shim") func _getxattr(_ p: UnsafePointer<CChar>?, _ n: UnsafePointer<CChar>?, _ v: UnsafeMutableRawPointer?, _ l: Int, _ u: UInt32, _ o: UInt32) -> Int
@_silgen_name("setxattr_shim") func _setxattr(_ p: UnsafePointer<CChar>?, _ n: UnsafePointer<CChar>?, _ v: UnsafeRawPointer?, _ l: Int, _ u: UInt32, _ o: UInt32) -> Int32
@_silgen_name("removexattr_shim") func _removexattr(_ p: UnsafePointer<CChar>?, _ n: UnsafePointer<CChar>?, _ o: UInt32) -> Int32
func getxattr(_ p: UnsafePointer<CChar>, _ n: UnsafePointer<CChar>, _ v: UnsafeMutableRawPointer?, _ l: Int, _ u: UInt32, _ o: UInt32) -> Int { _getxattr(p, n, v, l, u, o) }
func setxattr(_ p: UnsafePointer<CChar>, _ n: UnsafePointer<CChar>, _ v: UnsafeRawPointer?, _ l: Int, _ u: UInt32, _ o: UInt32) -> Int32 { _setxattr(p, n, v, l, u, o) }
func removexattr(_ p: UnsafePointer<CChar>, _ n: UnsafePointer<CChar>, _ o: UInt32) -> Int32 { _removexattr(p, n, o) }
SHIM

# 4. build in-repo dependency modules first (same transforms)
declare -A DEPS=( [Tidy]="TidyCore FloristWidgetFace" [FloristWidgets]="FloristWidgetFace" )
for dep in ${DEPS[$MOD]:-}; do
  SRCDEP="$PROJ/Sources/$dep"
  TCDEP="/tmp/tc/$dep"
  if [ ! -f "$BUILD/$dep.swiftmodule" ] || [ "$SRCDEP" -nt "$BUILD/$dep.swiftmodule" ]; then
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
    text = re.sub(r'[ 	]*@Guide\([^)]*\)[ 	]*\n', '', text)
    text = re.sub(r'([ 	]*)((?:private |public |internal )?static (?:let|var) [A-Za-z0-9_]+: Regex<)',
                  r'\1nonisolated(unsafe) \2', text)
    text = text.replace('DispatchSourceMemoryPressure', 'FFMemoryPressureWatch')
    text = re.sub(r'@Entry var ([A-Za-z0-9_]+): ([^=\n]+)= [^\n]+', r'var \1: \2{ get { fatalError() } set { } }', text)
    # @Entry macros need SwiftUI's Entry macro (macOS-only); expand to a computed property locally
    text = re.sub(r'@Entry var ([A-Za-z0-9_]+): ([^=\n]+)= [^\n]+',
                  r'var \1: \2{ get { fatalError() } set { } }', text)
    text = text.replace('NSDataDetector(types:', 'FFDataDetector(types:')
    text = re.sub(r'(?<=[ )])(result|match)\.date\b', r'\1.ffDate', text)
    text = text.replace('NSTextCheckingResult.CheckingType.date.rawValue', 'NSTextCheckingResult.CheckingType.ffDateChecking.rawValue')
    open(os.path.join(dst, f), 'w', encoding='utf-8').write(text)
PYDEP
    if [ "$dep" = "TidyCore" ]; then
      cat > "$TCDEP/__linux_shim.swift" << 'SHIM'
import Foundation
final class FFDataDetector {
    init?(types: UInt64) throws {}
    func enumerateMatches(in string: String, options: NSString.EnumerationOptions, range: NSRange,
                          using block: (NSTextCheckingResult?, NSString.EnumerationOptions, UnsafeMutablePointer<ObjCBool>) -> Void) {}
}
extension NSTextCheckingResult {
    var ffDate: Date? { nil }
}
extension NSTextCheckingResult.CheckingType {
    static var ffDateChecking: NSTextCheckingResult.CheckingType { NSTextCheckingResult.CheckingType(rawValue: 0) }
}
final class FFMemoryPressureWatch {}
@_silgen_name("getxattr") public func ff_getxattr(_ path: UnsafePointer<CChar>, _ name: UnsafePointer<CChar>, _ value: UnsafeMutableRawPointer?, _ size: Int, _ position: UInt32, _ options: Int32) -> Int
@_silgen_name("setxattr") public func ff_setxattr(_ path: UnsafePointer<CChar>, _ name: UnsafePointer<CChar>, _ value: UnsafeRawPointer?, _ size: Int, _ position: UInt32, _ options: Int32) -> Int
@_silgen_name("removexattr") public func ff_removexattr(_ path: UnsafePointer<CChar>, _ name: UnsafePointer<CChar>, _ options: Int32) -> Int
func getxattr(_ path: UnsafePointer<CChar>, _ name: UnsafePointer<CChar>, _ value: UnsafeMutableRawPointer?, _ size: Int, _ position: UInt32, _ options: Int32) -> Int { ff_getxattr(path, name, value, size, position, options) }
func setxattr(_ path: UnsafePointer<CChar>, _ name: UnsafePointer<CChar>, _ value: UnsafeRawPointer?, _ size: Int, _ position: UInt32, _ options: Int32) -> Int { ff_setxattr(path, name, value, size, position, options) }
func removexattr(_ path: UnsafePointer<CChar>, _ name: UnsafePointer<CChar>, _ options: Int32) -> Int { ff_removexattr(path, name, options) }
extension URL {
    public func setResourceValue(_ value: Any?, forKey key: String) throws {}
    public func resourceValues(forKeys keys: [String]) -> [String: Any]? { nil }
}
extension FileManager {
    public func trashItem(at url: URL, resultingItemURL: UnsafeMutablePointer<URL>?) throws {}
}
@_silgen_name("getxattr_shim") func _getxattr(_ p: UnsafePointer<CChar>?, _ n: UnsafePointer<CChar>?, _ v: UnsafeMutableRawPointer?, _ l: Int, _ u: UInt32, _ o: UInt32) -> Int
@_silgen_name("setxattr_shim") func _setxattr(_ p: UnsafePointer<CChar>?, _ n: UnsafePointer<CChar>?, _ v: UnsafeRawPointer?, _ l: Int, _ u: UInt32, _ o: UInt32) -> Int32
@_silgen_name("removexattr_shim") func _removexattr(_ p: UnsafePointer<CChar>?, _ n: UnsafePointer<CChar>?, _ o: UInt32) -> Int32
func getxattr(_ p: UnsafePointer<CChar>, _ n: UnsafePointer<CChar>, _ v: UnsafeMutableRawPointer?, _ l: Int, _ u: UInt32, _ o: UInt32) -> Int { _getxattr(p, n, v, l, u, o) }
func setxattr(_ p: UnsafePointer<CChar>, _ n: UnsafePointer<CChar>, _ v: UnsafeRawPointer?, _ l: Int, _ u: UInt32, _ o: UInt32) -> Int32 { _setxattr(p, n, v, l, u, o) }
func removexattr(_ p: UnsafePointer<CChar>, _ n: UnsafePointer<CChar>, _ o: UInt32) -> Int32 { _removexattr(p, n, o) }
SHIM
    fi
    "$SWIFT/swiftc" -emit-module -module-name "$dep" -swift-version 5 \
      -I "$BUILD" -o "$BUILD/$dep.swiftmodule" "$TCDEP"/*.swift 2>/tmp/em_$$  || { echo "DEP BUILD FAIL: $dep"; head -5 /tmp/em_$$; }
  fi
done

# 5. typecheck
cd "$PROJ"
FILES=("$TC"/*.swift)
"$SWIFT/swiftc" -typecheck -parse-as-library -swift-version 5 \
  -I "$BUILD" -module-name "$MOD" "${FILES[@]}" 2>&1 | tee /tmp/typecheck_$MOD.log | head -${N:-50}
echo "=== $(grep -c 'error:' /tmp/typecheck_$MOD.log) errors, $(grep -c 'warning:' /tmp/typecheck_$MOD.log) warnings in $MOD ==="
