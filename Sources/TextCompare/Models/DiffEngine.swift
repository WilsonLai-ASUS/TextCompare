import Foundation

/// A single edit operation produced by the Myers diff algorithm.
enum DiffOp<Element: Equatable>: Equatable {
    case equal(Element)
    case delete(Element)
    case insert(Element)
}

/// Myers' O(ND) shortest-edit-script diff, generic over any Equatable element.
/// Used both at the line level (comparing whole files) and the character
/// level (comparing two lines that were paired up as "changed").
enum DiffEngine {

    static func diff<Element: Equatable>(_ a: [Element], _ b: [Element]) -> [DiffOp<Element>] {
        let n = a.count
        let m = b.count
        if n == 0 { return b.map { .insert($0) } }
        if m == 0 { return a.map { .delete($0) } }

        let max = n + m
        var v = [Int](repeating: 0, count: 2 * max + 1)
        var trace: [[Int]] = []

        outer: for d in 0...max {
            trace.append(v)
            for k in stride(from: -d, through: d, by: 2) {
                let idx = k + max
                var x: Int
                if k == -d {
                    x = v[idx + 1]
                } else if k == d {
                    x = v[idx - 1] + 1
                } else if v[idx - 1] + 1 > v[idx + 1] {
                    x = v[idx - 1] + 1
                } else {
                    x = v[idx + 1]
                }
                var y = x - k
                while x < n, y < m, a[x] == b[y] {
                    x += 1
                    y += 1
                }
                v[idx] = x
                if x >= n, y >= m {
                    break outer
                }
            }
        }

        // Backtrack through the trace to build the edit script.
        var ops: [DiffOp<Element>] = []
        var x = n
        var y = m
        for d in stride(from: trace.count - 1, through: 0, by: -1) {
            let v = trace[d]
            let k = x - y
            let idx = k + max
            let prevK: Int
            if k == -d {
                prevK = k + 1
            } else if k == d {
                prevK = k - 1
            } else if v[idx - 1] + 1 > v[idx + 1] {
                prevK = k - 1
            } else {
                prevK = k + 1
            }
            let prevX = v[prevK + max]
            let prevY = prevX - prevK

            while x > prevX, y > prevY {
                ops.append(.equal(a[x - 1]))
                x -= 1
                y -= 1
            }
            if d > 0 {
                if x == prevX {
                    ops.append(.insert(b[y - 1]))
                    y -= 1
                } else {
                    ops.append(.delete(a[x - 1]))
                    x -= 1
                }
            }
        }
        return ops.reversed()
    }
}
