# Flight / pond decode notes (session: Vortex.swift + Pond.swift owner)

## Decoded (addresses)
- FlightDeck.init 0x1003398d0: flightTime=0.95 (0x3fee6666666666666), sphereEpoch=Date.now, no landing clock in init.
- launch(_:to:) 0x1003330bc: slot=reserved[g]??0; reserved[g]=slot+1; waiting.append; if !publishing {publishing=true; Task{@MainActor weak self; sleep 33ms; publish()}}. No departed/unread mutation.
- publish 0x100335cc8: publishing=false; animate = flightTime>0 && !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion (0x100335e48-e84); per waiting: departed.insert; locate(url) (fallback sphereFiles.firstIndex + sphereFrame 0x1003364c0); cardFrames[group]; slot(_:in:kind:); Flight; tallies; Dictionary(grouping:) 0x100336f8c; scheduleLandings() 0x1003376c4.
- slot 0x10033dde0: row cols=max(1,((w-26)+4)/24) rows=max(1,((h-26-28)+4)/24) cap rows*cols-1 centre(minX+13+col*24+10, minY+13+28+row*24) size 20; grid perRow=max(1,((w-26)+5)/31) cap perRow-1 centre(minX+13+slot*31+13, maxY-26) size 26.
- pose 0x10033eebc: e=1-(1-t)^3; quadratic Bezier; size*=1+0.25*sin(min(t*1.6,1)*pi); tilt=fromTilt+(to.x<from.x ? -14:14)*sin(t*pi); constants 0.5,-20.
- FlightView: flying:[UUID:CALayer]; launch 0x10033a6e0 uses CAAnimation keys transform.scale/transform.rotation.z/position/opacity/lineWidth, shadow 7.0, scale 1.25, static rate CAFrameRateRange (0x100775d90).
- scheduleLandings 0x1003377e4 closure 0x100337a0c: sleep 50ms; Sounds.play + Haptics.land per landing.
- Duration encoding: word0 = attoseconds (e.g. 33ms=0x0753d533d968000, 50ms=0xb1a2bc2ec50000).
- FolderView body ZStack order: StudioCanvas, SakuraBranch, DriftingPetals, board GeometryReader(ScrollView{TopBar, Notice?, BoardView}), FlightLayer, PetalShower(ignoresSafeArea), GroupPanel?(transition+zIndex); .overlay(SortedBar.padding).
- Counter: no "N of M" CSTR anywhere; SphereStage.caption(empty:) 0x1001274e4 strings: 'reading the mess…', 'all in order', '1 waiting to bloom', ' waiting to bloom'. SortedBar (fields shown/hovering/remaining:Double) = transient progress overlay with .task.
- PondView.update 0x10022905c constants 6.0, 0.5; CATransaction + DispatchWorkItem; PondView.spot 0x100228b14 uses transform.scale.
- FolderState original fields: proposals, scanning, done, total, alreadyTidy, pending, sphere, waitingBeyond, listedCount, sorted:[SortedFile], sorting, lastBatch, duplicates, groups:[URL:String].
- Field-order layout of FlightDeck (offset globals are zero-filled in __DATA): flights +0x10 ... registrar +0xa0.

## Changed
- Sources/Tidy/Vortex.swift rewritten (launch queues + 33ms debounce; publish builds flights w/ reduce-motion gate, locate fallback, slot(), 0.95 flightTime, clock started from publish and stops when idle; FlightLayer.pose cubic ease-out + Bezier + puff + tilt; FlightView = per-flight CALayers; FlightSky representable).

## UNCERTAIN
- reset/flyHome/dissolve bodies not disassembled (0x100332bc4/0x1003334f4/closure 0x100335838); flyHome constant 12.0 seen.
- Bezier control-point exact formula (lift term) is approximate.
- PondView.update drift maths not decoded.
