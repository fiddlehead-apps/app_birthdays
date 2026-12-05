#!/bin/bash
# Checks the versions of the Lock Screen line (SolaBirthdaysWidget/InlineLine.swift) against the
# table in the design, without a device or test target: compiles the file with a small test.
#
#   tools/check_inline_line.sh
set -e
HERE="$(cd "$(dirname "$0")" && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
cat > "$TMP/main.swift" <<'SWIFT'
import Foundation
typealias V = InlineLine.Version
func show(_ v: [V]) -> String {
    v.map { v in
        var parts: [String] = []
        if let t = v.today { parts.append("🎉 \(t)") }
        switch v.soon {
        case .nameIn(let n, let d, let m)?: parts.append("🎂 \(n) in \(d)" + (m > 0 ? "; +\(m)" : ""))
        case .name(let n, let m)?: parts.append("🎂 \(n)" + (m > 0 ? " +\(m)" : ""))
        case .count(let c)?: parts.append("🎂 \(c)")
        case nil: break
        }
        return parts.joined(separator: " · ")
    }.joined(separator: " → ")
}
var failed = 0
func expect(_ today: [String], _ next: (String, Int)?, _ soon: Int, _ want: String) {
    let got = InlineLine.versions(today: today, next: next.map { (name: $0.0, days: $0.1) }, soonCount: soon)
    let text = show(got)
    let ok = text == want && got.count <= InlineLine.maxVersions
    if !ok { failed += 1 }
    print("\(ok ? "✓" : "✗") \(today.count) today, \(soon) soon: \(text)")
    if !ok { print("    expected: \(want)") }
}
expect([], nil, 0, "")
expect([], ("Ben", 3), 1, "🎂 Ben in 3 → 🎂 Ben → 🎂 1")
expect([], ("Ben", 3), 3, "🎂 Ben in 3; +2 → 🎂 Ben +2 → 🎂 3")
expect(["Anna"], nil, 0, "🎉 Anna → 🎉 1")
expect(["Anna"], ("Ben", 3), 2, "🎉 Anna · 🎂 2 → 🎉 Anna → 🎉 1 · 🎂 2 → 🎉 1")
// The tester's day: two today, one upcoming.
expect(["Anna", "Ben"], ("Johannes", 2), 1, "🎉 Anna, Ben · 🎂 1 → 🎉 Anna, Ben → 🎉 Anna +1 → 🎉 2 · 🎂 1 → 🎉 2")
expect(["Anna", "Ben"], nil, 0, "🎉 Anna, Ben → 🎉 Anna +1 → 🎉 2")
expect(["Anna", "Ben", "Clara"], ("Dora", 4), 2, "🎉 Anna, Ben, Clara · 🎂 2 → 🎉 Anna, Ben, Clara → 🎉 Anna, Ben +1 → 🎉 Anna +2 → 🎉 3 · 🎂 2 → 🎉 3")
// More people today than names fit: never all names, so no upcoming count next to names.
expect(["A", "B", "C", "D", "E"], ("F", 1), 4, "🎉 A, B, C +2 → 🎉 A, B +3 → 🎉 A +4 → 🎉 5 · 🎂 4 → 🎉 5")
// More than 12 in total: the counts come from the full list, not the 12 the widget keeps.
expect((1...14).map { "P\($0)" }, nil, 0, "🎉 P1, P2, P3 +11 → 🎉 P1, P2 +12 → 🎉 P1 +13 → 🎉 14")
if failed > 0 { print("\(failed) failed"); exit(1) }
print("All passed.")
SWIFT
swiftc -O -o "$TMP/check" "$HERE/../SolaBirthdaysWidget/InlineLine.swift" "$TMP/main.swift"
"$TMP/check"
