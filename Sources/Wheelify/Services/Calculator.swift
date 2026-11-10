import Combine
import Foundation

// MARK: - Calculator Engine

public enum Calculator {
    public static func evaluate(_ input: String) -> Double? {
        let cleaned = input
            .replacingOccurrences(of: "×", with: "*")
            .replacingOccurrences(of: "÷", with: "/")
            .replacingOccurrences(of: "−", with: "-")
            .replacingOccurrences(of: ",", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)

        guard !cleaned.isEmpty else { return nil }
        var parser = Parser(cleaned)
        guard let result = parser.parseExpression(),
              parser.isAtEnd,
              result.isFinite else {
            return nil
        }
        return result
    }

    public static func format(_ value: Double) -> String {
        if abs(value.rounded() - value) < 1e-10 && abs(value) < 1e15 {
            let formatter = NumberFormatter()
            formatter.numberStyle = .decimal
            formatter.maximumFractionDigits = 0
            return formatter.string(from: NSNumber(value: Int64(value.rounded()))) ?? "\(Int64(value.rounded()))"
        }
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.maximumFractionDigits = 8
        formatter.minimumFractionDigits = 0
        return formatter.string(from: NSNumber(value: value)) ?? String(format: "%.6g", value)
    }

    public static func programmerReadout(_ value: Double) -> (hex: String, binary: String, octal: String)? {
        guard value.isFinite,
              abs(value.rounded() - value) < 1e-9,
              abs(value) <= Double(Int64.max) else {
            return nil
        }
        let intVal = Int64(value.rounded())
        let unsigned = UInt64(bitPattern: intVal)
        let hex = "0x" + String(unsigned, radix: 16, uppercase: true)
        let oct = "0o" + String(unsigned, radix: 8)
        let binRaw = String(intVal >= 0 ? UInt64(intVal) : unsigned, radix: 2)
        let bin = "0b" + (binRaw.count > 24 ? String(binRaw.suffix(24)) : binRaw)
        return (hex, bin, oct)
    }

    // MARK: - Recursive Descent Parser

    public struct Parser {
        private let chars: [Character]
        private var index: Int = 0

        public init(_ text: String) {
            self.chars = Array(text)
        }

        public var isAtEnd: Bool {
            var copy = self
            copy.skipWhitespace()
            return copy.index >= copy.chars.count
        }

        public mutating func parseExpression() -> Double? {
            guard var lhs = parseTerm() else { return nil }
            while true {
                skipWhitespace()
                guard let c = peek() else { break }
                if c == "+" || c == "-" {
                    advance()
                    guard let rhs = parseTerm() else { return nil }
                    lhs = (c == "+") ? (lhs + rhs) : (lhs - rhs)
                } else {
                    break
                }
            }
            return lhs
        }

        private mutating func parseTerm() -> Double? {
            guard var lhs = parsePower() else { return nil }
            while true {
                skipWhitespace()
                guard let c = peek() else { break }
                if c == "*" || c == "/" {
                    advance()
                    guard let rhs = parsePower() else { return nil }
                    if c == "/" && rhs == 0 { return nil }
                    lhs = (c == "*") ? (lhs * rhs) : (lhs / rhs)
                } else if c == "(" {
                    // Implicit multiplication e.g. 2(3+4)
                    guard let rhs = parsePower() else { return nil }
                    lhs *= rhs
                } else {
                    break
                }
            }
            return lhs
        }

        private mutating func parsePower() -> Double? {
            guard var base = parsePostfix() else { return nil }
            skipWhitespace()
            if peek() == "^" {
                advance()
                guard let exp = parsePower() else { return nil }
                base = pow(base, exp)
            }
            return base
        }

        private mutating func parsePostfix() -> Double? {
            guard var val = parseUnary() else { return nil }
            while true {
                skipWhitespace()
                if peek() == "%" {
                    advance()
                    val /= 100.0
                } else if peek() == "!" {
                    advance()
                    guard val >= 0, val <= 170, abs(val.rounded() - val) < 1e-9 else { return nil }
                    let n = Int(val.rounded())
                    var acc = 1.0
                    if n > 1 {
                        for i in 2...n { acc *= Double(i) }
                    }
                    val = acc
                } else {
                    break
                }
            }
            return val
        }

        private mutating func parseUnary() -> Double? {
            skipWhitespace()
            guard let c = peek() else { return nil }
            if c == "+" {
                advance()
                return parseUnary()
            }
            if c == "-" {
                advance()
                guard let v = parseUnary() else { return nil }
                return -v
            }
            return parsePrimary()
        }

        private mutating func parsePrimary() -> Double? {
            skipWhitespace()
            guard let c = peek() else { return nil }

            if c == "(" {
                advance()
                guard let inner = parseExpression() else { return nil }
                skipWhitespace()
                guard peek() == ")" else { return nil }
                advance()
                return inner
            }

            if c.isNumber || c == "." {
                return parseNumber()
            }

            if c.isLetter || c == "π" {
                let ident = parseIdentifier().lowercased()
                switch ident {
                case "pi", "π":
                    return Double.pi
                case "e":
                    return M_E
                case "tau":
                    return Double.pi * 2.0
                default:
                    skipWhitespace()
                    let arg: Double?
                    if peek() == "(" {
                        advance()
                        arg = parseExpression()
                        skipWhitespace()
                        guard peek() == ")" else { return nil }
                        advance()
                    } else {
                        arg = parseUnary()
                    }
                    guard let x = arg else { return nil }
                    return applyFunction(ident, to: x)
                }
            }

            return nil
        }

        private func applyFunction(_ name: String, to x: Double) -> Double? {
            switch name {
            case "sqrt": return x >= 0 ? sqrt(x) : nil
            case "cbrt": return cbrt(x)
            case "sin": return sin(x)
            case "cos": return cos(x)
            case "tan": return tan(x)
            case "asin": return (-1...1).contains(x) ? asin(x) : nil
            case "acos": return (-1...1).contains(x) ? acos(x) : nil
            case "atan": return atan(x)
            case "log", "log10": return x > 0 ? log10(x) : nil
            case "ln": return x > 0 ? log(x) : nil
            case "log2": return x > 0 ? log2(x) : nil
            case "abs": return abs(x)
            case "floor": return floor(x)
            case "ceil": return ceil(x)
            case "round": return x.rounded()
            case "exp": return exp(x)
            default: return nil
            }
        }

        private mutating func parseNumber() -> Double? {
            let start = index
            var hasDot = false
            while let c = peek() {
                if c.isNumber {
                    advance()
                } else if c == "." && !hasDot {
                    hasDot = true
                    advance()
                } else {
                    break
                }
            }
            let str = String(chars[start..<index])
            return Double(str)
        }

        private mutating func parseIdentifier() -> String {
            if peek() == "π" {
                advance()
                return "pi"
            }
            let start = index
            while let c = peek(), c.isLetter || c.isNumber {
                advance()
            }
            return String(chars[start..<index])
        }

        private mutating func skipWhitespace() {
            while let c = peek(), c.isWhitespace {
                advance()
            }
        }

        private func peek() -> Character? {
            index < chars.count ? chars[index] : nil
        }

        private mutating func advance() {
            index += 1
        }
    }
}

// MARK: - CalculatorHistory

@MainActor
public final class CalculatorHistory: ObservableObject {
    public struct Entry: Identifiable, Codable, Equatable {
        public let id: UUID
        public let expression: String
        public let result: String
        public let createdAt: Date

        public init(id: UUID = UUID(), expression: String, result: String, createdAt: Date = Date()) {
            self.id = id
            self.expression = expression
            self.result = result
            self.createdAt = createdAt
        }
    }

    @Published public private(set) var entries: [Entry] = []
    private let fileURL: URL

    public init(fileURL: URL = StoragePaths.file("calculator.json")) {
        self.fileURL = fileURL
        load()
    }

    public func record(expression: String, result: String) {
        let trimmed = expression.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !result.isEmpty else { return }
        if let first = entries.first, first.expression == trimmed && first.result == result {
            return
        }
        let entry = Entry(expression: trimmed, result: result)
        entries = [entry] + Array(entries.prefix(39))
        save()
    }

    public func clear() {
        entries = []
        save()
    }

    private func load() {
        guard let data = try? Data(contentsOf: fileURL),
              let decoded = try? JSONDecoder().decode([Entry].self, from: data) else {
            return
        }
        entries = decoded
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(entries) else { return }
        try? data.write(to: fileURL, options: .atomic)
    }
}
