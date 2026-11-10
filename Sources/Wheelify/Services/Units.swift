import Combine
import Foundation

public enum UnitCategory: String, CaseIterable, Identifiable {
    case length = "Length"
    case weight = "Weight"
    case temperature = "Temperature"
    case volume = "Volume"
    case speed = "Speed"
    case area = "Area"
    case data = "Data"
    case time = "Time"
    case currency = "Currency"

    public var id: String { rawValue }

    public var symbol: String {
        switch self {
        case .length: return "ruler"
        case .weight: return "scalemass"
        case .temperature: return "thermometer.medium"
        case .volume: return "drop.fill"
        case .speed: return "gauge.with.dots.needle.67percent"
        case .area: return "square.dashed"
        case .data: return "externaldrive.fill"
        case .time: return "clock.fill"
        case .currency: return "dollarsign.circle.fill"
        }
    }

    public var sampleQuery: String {
        switch self {
        case .length: return "100 km to mi"
        case .weight: return "75 kg to lb"
        case .temperature: return "98.6 f to c"
        case .volume: return "2.5 l to gal"
        case .speed: return "120 kmh to mph"
        case .area: return "1500 sqft to sqm"
        case .data: return "4096 mb to gb"
        case .time: return "90 min to hr"
        case .currency: return "250 usd to eur"
        }
    }
}

public struct CompanionUnit: Equatable {
    public let unit: String
    public let value: String

    public init(unit: String, value: String) {
        self.unit = unit
        self.value = value
    }
}

public struct UnitConversionResult: Equatable {
    public let category: UnitCategory
    public let sourceValue: Double
    public let sourceUnit: String
    public let targetValue: Double
    public let targetUnit: String
    public let primaryText: String
    public let secondaryText: String
    public let companions: [CompanionUnit]
}

public final class Units: ObservableObject {
    public static let shared = Units()

    private struct UnitDef {
        let canonical: String
        let category: UnitCategory
        let toBase: (Double) -> Double
        let fromBase: (Double) -> Double
    }

    @Published public private(set) var rates: [String: Double] = [
        "USD": 1.0,
        "EUR": 0.92,
        "GBP": 0.79,
        "INR": 84.10,
        "JPY": 152.40,
        "CAD": 1.39,
        "AUD": 1.53,
        "CHF": 0.88,
        "CNY": 7.24,
        "SGD": 1.34,
        "AED": 3.67,
        "BRL": 5.75,
        "KRW": 1385.0,
        "MXN": 20.15,
        "SEK": 10.65
    ]

    private var definitions: [String: UnitDef] = [:]
    private let cacheURL = StoragePaths.file("exchange-rates.json")

    public init() {
        registerAllUnits()
        loadCachedRates()
        refreshRatesAsync()
    }

    public func convert(_ rawInput: String) -> UnitConversionResult? {
        let input = rawInput.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !input.isEmpty else { return nil }

        // Pattern: "<number> <fromUnit> [to|in|as|->] <toUnit>" or "<number><fromUnit>"
        let pattern = #"^\s*([+-]?\d+(?:\.\d+)?)\s*([a-zA-Z°²³/$€£¥₹]+)(?:\s+(?:to|in|as|->)\s+([a-zA-Z°²³/$€£¥₹]+))?\s*$"#
        guard let regex = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive),
              let match = regex.firstMatch(in: input, range: NSRange(input.startIndex..., in: input)),
              let valRange = Range(match.range(at: 1), in: input),
              let fromRange = Range(match.range(at: 2), in: input),
              let value = Double(input[valRange]) else {
            return nil
        }

        let fromToken = normalizeToken(String(input[fromRange]))
        let toToken: String? = {
            let r = match.range(at: 3)
            guard r.location != NSNotFound, let range = Range(r, in: input) else { return nil }
            return normalizeToken(String(input[range]))
        }()

        // Currency check first if both or source is currency
        if let currencyResult = convertCurrencyIfApplicable(value: value, from: fromToken.uppercased(), to: toToken?.uppercased()) {
            return currencyResult
        }

        guard let sourceDef = definitions[fromToken] else { return nil }
        let targetDef: UnitDef
        if let toToken, let explicitTarget = definitions[toToken], explicitTarget.category == sourceDef.category {
            targetDef = explicitTarget
        } else if let defaultTargetKey = defaultCompanion(for: sourceDef.canonical),
                  let def = definitions[defaultTargetKey] {
            targetDef = def
        } else {
            return nil
        }

        let baseVal = sourceDef.toBase(value)
        let converted = targetDef.fromBase(baseVal)

        let primary = "\(Self.formatNumber(converted)) \(targetDef.canonical)"
        let secondary = "\(Self.formatNumber(value)) \(sourceDef.canonical) • \(sourceDef.category.rawValue)"

        let companions = buildCompanions(category: sourceDef.category, baseValue: baseVal, excluding: [sourceDef.canonical, targetDef.canonical])

        return UnitConversionResult(
            category: sourceDef.category,
            sourceValue: value,
            sourceUnit: sourceDef.canonical,
            targetValue: converted,
            targetUnit: targetDef.canonical,
            primaryText: primary,
            secondaryText: secondary,
            companions: companions
        )
    }

    private func convertCurrencyIfApplicable(value: Double, from: String, to: String?) -> UnitConversionResult? {
        let symbolMap: [String: String] = ["$": "USD", "€": "EUR", "£": "GBP", "¥": "JPY", "₹": "INR"]
        let srcCode = symbolMap[from] ?? from
        guard let srcRate = rates[srcCode] else { return nil }

        let dstCode: String
        if let to {
            dstCode = symbolMap[to] ?? to
        } else {
            dstCode = (srcCode == "USD") ? "EUR" : "USD"
        }
        guard let dstRate = rates[dstCode] else { return nil }

        let usdValue = value / srcRate
        let targetValue = usdValue * dstRate

        let primary = String(format: "%.2f %@", targetValue, dstCode)
        let secondary = String(format: "%.2f %@ • Live ECB Rate (1 %@ = %.4f %@)", value, srcCode, srcCode, dstRate / srcRate, dstCode)

        let popularCodes = ["USD", "EUR", "GBP", "INR", "JPY", "CAD", "AUD", "CHF"]
        let companions: [CompanionUnit] = popularCodes
            .filter { $0 != srcCode && $0 != dstCode }
            .compactMap { code in
                guard let r = rates[code] else { return nil }
                return CompanionUnit(unit: code, value: String(format: "%.2f", usdValue * r))
            }

        return UnitConversionResult(
            category: .currency,
            sourceValue: value,
            sourceUnit: srcCode,
            targetValue: targetValue,
            targetUnit: dstCode,
            primaryText: primary,
            secondaryText: secondary,
            companions: companions
        )
    }

    private func buildCompanions(category: UnitCategory, baseValue: Double, excluding: Set<String>) -> [CompanionUnit] {
        var seen = excluding
        var list: [CompanionUnit] = []
        for (_, def) in definitions.sorted(by: { $0.key < $1.key }) where def.category == category {
            guard !seen.contains(def.canonical) else { continue }
            seen.insert(def.canonical)
            let v = def.fromBase(baseValue)
            list.append(CompanionUnit(unit: def.canonical, value: Self.formatNumber(v)))
            if list.count >= 4 { break }
        }
        return list
    }

    public static func formatNumber(_ value: Double) -> String {
        if abs(value) >= 1000 || (abs(value) > 0 && abs(value) < 0.001) {
            let fmt = NumberFormatter()
            fmt.numberStyle = .decimal
            fmt.maximumFractionDigits = 3
            return fmt.string(from: NSNumber(value: value)) ?? String(format: "%.4g", value)
        }
        let fmt = NumberFormatter()
        fmt.numberStyle = .decimal
        fmt.maximumFractionDigits = 4
        return fmt.string(from: NSNumber(value: value)) ?? String(format: "%.4f", value)
    }

    private func normalizeToken(_ s: String) -> String {
        s.lowercased().replacingOccurrences(of: "°", with: "")
    }

    private func defaultCompanion(for canonical: String) -> String? {
        switch canonical {
        case "km": return "mi"
        case "mi": return "km"
        case "m": return "ft"
        case "ft": return "m"
        case "cm": return "in"
        case "in": return "cm"
        case "kg": return "lb"
        case "lb": return "kg"
        case "g": return "oz"
        case "oz": return "g"
        case "°C": return "f"
        case "°F": return "c"
        case "K": return "c"
        case "L": return "gal"
        case "gal": return "l"
        case "mL": return "floz"
        case "fl oz": return "ml"
        case "km/h": return "mph"
        case "mph": return "kmh"
        case "m/s": return "kmh"
        case "m²": return "sqft"
        case "ft²": return "sqm"
        case "MB": return "gb"
        case "GB": return "mb"
        case "TB": return "gb"
        case "min": return "hr"
        case "hr": return "min"
        case "sec": return "min"
        default: return nil
        }
    }

    private func registerAllUnits() {
        func addLinear(_ aliases: [String], canonical: String, category: UnitCategory, factorToBase: Double) {
            let def = UnitDef(
                canonical: canonical,
                category: category,
                toBase: { $0 * factorToBase },
                fromBase: { $0 / factorToBase }
            )
            for a in aliases {
                definitions[a.lowercased()] = def
            }
        }

        // Length (base: meter)
        addLinear(["mm", "millimeter", "millimeters"], canonical: "mm", category: .length, factorToBase: 0.001)
        addLinear(["cm", "centimeter", "centimeters"], canonical: "cm", category: .length, factorToBase: 0.01)
        addLinear(["m", "meter", "meters"], canonical: "m", category: .length, factorToBase: 1.0)
        addLinear(["km", "kilometer", "kilometers"], canonical: "km", category: .length, factorToBase: 1000.0)
        addLinear(["in", "inch", "inches"], canonical: "in", category: .length, factorToBase: 0.0254)
        addLinear(["ft", "foot", "feet"], canonical: "ft", category: .length, factorToBase: 0.3048)
        addLinear(["yd", "yard", "yards"], canonical: "yd", category: .length, factorToBase: 0.9144)
        addLinear(["mi", "mile", "miles"], canonical: "mi", category: .length, factorToBase: 1609.344)

        // Weight (base: kilogram)
        addLinear(["mg", "milligram", "milligrams"], canonical: "mg", category: .weight, factorToBase: 1e-6)
        addLinear(["g", "gram", "grams"], canonical: "g", category: .weight, factorToBase: 0.001)
        addLinear(["kg", "kilogram", "kilograms", "kilo"], canonical: "kg", category: .weight, factorToBase: 1.0)
        addLinear(["lb", "lbs", "pound", "pounds"], canonical: "lb", category: .weight, factorToBase: 0.45359237)
        addLinear(["oz", "ounce", "ounces"], canonical: "oz", category: .weight, factorToBase: 0.028349523125)
        addLinear(["st", "stone"], canonical: "st", category: .weight, factorToBase: 6.35029318)

        // Temperature (base: Celsius)
        let celsiusDef = UnitDef(canonical: "°C", category: .temperature, toBase: { $0 }, fromBase: { $0 })
        for a in ["c", "celsius", "centigrade"] { definitions[a] = celsiusDef }

        let fahrenheitDef = UnitDef(
            canonical: "°F",
            category: .temperature,
            toBase: { ($0 - 32.0) * 5.0 / 9.0 },
            fromBase: { ($0 * 9.0 / 5.0) + 32.0 }
        )
        for a in ["f", "fahrenheit"] { definitions[a] = fahrenheitDef }

        let kelvinDef = UnitDef(
            canonical: "K",
            category: .temperature,
            toBase: { $0 - 273.15 },
            fromBase: { $0 + 273.15 }
        )
        for a in ["k", "kelvin"] { definitions[a] = kelvinDef }

        // Volume (base: liter)
        addLinear(["ml", "milliliter", "milliliters"], canonical: "mL", category: .volume, factorToBase: 0.001)
        addLinear(["l", "liter", "liters", "litre"], canonical: "L", category: .volume, factorToBase: 1.0)
        addLinear(["gal", "gallon", "gallons"], canonical: "gal", category: .volume, factorToBase: 3.785411784)
        addLinear(["qt", "quart", "quarts"], canonical: "qt", category: .volume, factorToBase: 0.946352946)
        addLinear(["pt", "pint", "pints"], canonical: "pt", category: .volume, factorToBase: 0.473176473)
        addLinear(["cup", "cups"], canonical: "cup", category: .volume, factorToBase: 0.2365882365)
        addLinear(["floz", "fl"], canonical: "fl oz", category: .volume, factorToBase: 0.02957352956)

        // Speed (base: m/s)
        addLinear(["ms", "mps"], canonical: "m/s", category: .speed, factorToBase: 1.0)
        addLinear(["kmh", "kph"], canonical: "km/h", category: .speed, factorToBase: 1.0 / 3.6)
        addLinear(["mph"], canonical: "mph", category: .speed, factorToBase: 0.44704)
        addLinear(["kn", "knot", "knots"], canonical: "kn", category: .speed, factorToBase: 0.514444)

        // Area (base: m²)
        addLinear(["sqm", "m2"], canonical: "m²", category: .area, factorToBase: 1.0)
        addLinear(["sqft", "ft2"], canonical: "ft²", category: .area, factorToBase: 0.09290304)
        addLinear(["acre", "acres", "ac"], canonical: "acre", category: .area, factorToBase: 4046.8564224)
        addLinear(["ha", "hectare", "hectares"], canonical: "ha", category: .area, factorToBase: 10000.0)
        addLinear(["sqkm", "km2"], canonical: "km²", category: .area, factorToBase: 1_000_000.0)

        // Data (base: MB)
        addLinear(["b", "byte", "bytes"], canonical: "B", category: .data, factorToBase: 1.0 / (1024.0 * 1024.0))
        addLinear(["kb", "kilobyte", "kilobytes"], canonical: "KB", category: .data, factorToBase: 1.0 / 1024.0)
        addLinear(["mb", "megabyte", "megabytes"], canonical: "MB", category: .data, factorToBase: 1.0)
        addLinear(["gb", "gigabyte", "gigabytes"], canonical: "GB", category: .data, factorToBase: 1024.0)
        addLinear(["tb", "terabyte", "terabytes"], canonical: "TB", category: .data, factorToBase: 1024.0 * 1024.0)

        // Time (base: second)
        addLinear(["sec", "s", "second", "seconds"], canonical: "sec", category: .time, factorToBase: 1.0)
        addLinear(["min", "mins", "minute", "minutes"], canonical: "min", category: .time, factorToBase: 60.0)
        addLinear(["hr", "hrs", "h", "hour", "hours"], canonical: "hr", category: .time, factorToBase: 3600.0)
        addLinear(["day", "days", "d"], canonical: "days", category: .time, factorToBase: 86400.0)
        addLinear(["wk", "week", "weeks"], canonical: "weeks", category: .time, factorToBase: 604800.0)
    }

    private struct RatePayload: Codable {
        let rates: [String: Double]
    }

    private func loadCachedRates() {
        guard let data = try? Data(contentsOf: cacheURL),
              let payload = try? JSONDecoder().decode(RatePayload.self, from: data) else {
            return
        }
        var merged = rates
        for (k, v) in payload.rates { merged[k] = v }
        merged["USD"] = 1.0
        rates = merged
    }

    public func refreshRatesAsync() {
        guard let url = URL(string: "https://api.frankfurter.dev/v1/latest?base=USD") else { return }
        URLSession.shared.dataTask(with: url) { [weak self] data, _, _ in
            guard let self,
                  let data,
                  let payload = try? JSONDecoder().decode(RatePayload.self, from: data) else {
                return
            }
            try? data.write(to: self.cacheURL, options: .atomic)
            DispatchQueue.main.async {
                var merged = self.rates
                for (k, v) in payload.rates { merged[k] = v }
                merged["USD"] = 1.0
                self.rates = merged
            }
        }.resume()
    }
}
