import AppKit
import SwiftUI

// MARK: - CalculatorTool & CalculatorView

@MainActor
public struct CalculatorTool: RingTool {
    public let services: Services

    public func makeItem() -> RingItem {
        let last = services.calculatorHistory.entries.first?.result
        return RingItem(
            id: ToolKind.calculator.rawValue,
            title: ToolKind.calculator.title,
            detail: last.map { "= \($0)" } ?? "Scientific & Hex",
            icon: .symbol(ToolKind.calculator.symbol),
            accentColor: ToolKind.calculator.accentColor
        ) { ctx in
            services.panels.show(
                id: "calculator",
                size: CGSize(width: 400, height: 460),
                near: ctx.cursor,
                closesWhenInactive: false,
                positionKey: "calculator"
            ) { dismiss in
                CalculatorView(history: services.calculatorHistory, onClose: dismiss)
            }
        }
    }
}

public struct CalculatorView: View {
    @ObservedObject public var history: CalculatorHistory
    public let onClose: () -> Void

    @State private var expression: String = ""

    private var evaluatedValue: Double? {
        Calculator.evaluate(expression)
    }

    private var formattedResult: String? {
        evaluatedValue.map { Calculator.format($0) }
    }

    private let quickTokens = ["sqrt(", "sin(", "cos(", "tan(", "log(", "ln(", "pi", "^", "!", "%"]

    public init(history: CalculatorHistory, onClose: @escaping () -> Void) {
        self.history = history
        self.onClose = onClose
    }

    public var body: some View {
        VStack(spacing: 0) {
            PanelHeader(
                title: "Scientific Calculator",
                symbol: ToolKind.calculator.symbol,
                accent: ToolKind.calculator.accentColor,
                onClose: onClose
            ) {
                if !history.entries.isEmpty {
                    Button("Clear") {
                        history.clear()
                    }
                    .font(.system(size: 11))
                    .buttonStyle(.plain)
                    .foregroundStyle(.secondary)
                }
            }

            // Expression input & live result box
            VStack(alignment: .trailing, spacing: 8) {
                TextField("e.g. 24 * 19 + sqrt(144) or 2^10", text: $expression)
                    .textFieldStyle(.plain)
                    .font(.system(size: 17, weight: .medium, design: .monospaced))
                    .multilineTextAlignment(.trailing)
                    .onSubmit {
                        commitCurrent()
                    }

                HStack {
                    if let val = evaluatedValue, let prog = Calculator.programmerReadout(val) {
                        HStack(spacing: 6) {
                            Text(prog.hex)
                                .font(.system(size: 10, weight: .semibold, design: .monospaced))
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Capsule().fill(Color.orange.opacity(0.16)))
                                .foregroundStyle(.orange)

                            Text(prog.octal)
                                .font(.system(size: 10, weight: .medium, design: .monospaced))
                                .foregroundStyle(.secondary)
                        }
                    }

                    Spacer()

                    if let res = formattedResult {
                        Button {
                            commitCurrent()
                        } label: {
                            HStack(spacing: 5) {
                                Text("= \(res)")
                                    .font(.system(size: 22, weight: .bold))
                                    .foregroundStyle(Color.primary)
                                Image(systemName: "doc.on.doc")
                                    .font(.system(size: 11))
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .buttonStyle(.plain)
                    } else {
                        Text("Enter math expression")
                            .font(.system(size: 12))
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .padding(14)
            .glassCard(cornerRadius: 12, fillOpacity: 0.11)
            .padding(.horizontal, 14)

            // Quick scientific token chips
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(quickTokens, id: \.self) { tok in
                        Button {
                            expression += tok
                        } label: {
                            Text(tok)
                                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                                .foregroundStyle(Color.primary)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .glassCard(cornerRadius: 6, fillOpacity: 0.12)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
            }

            Hairline()

            // History list
            if history.entries.isEmpty {
                VStack(spacing: 8) {
                    Spacer()
                    Image(systemName: "function")
                        .font(.system(size: 28, weight: .medium))
                        .foregroundStyle(Color.primary.opacity(0.72))
                    Text("Press Return to save & copy result")
                        .font(.system(size: 12.5, weight: .medium))
                        .foregroundStyle(Color.primary.opacity(0.80))
                    Spacer()
                }
            } else {
                ScrollView {
                    LazyVStack(spacing: 4) {
                        ForEach(history.entries) { entry in
                            HStack {
                                Text(entry.expression)
                                    .font(.system(size: 12.5, design: .monospaced))
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                                Spacer()
                                Text("= \(entry.result)")
                                    .font(.system(size: 13.5, weight: .semibold))
                                    .foregroundStyle(.primary)
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .background(
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .fill(Color.primary.opacity(0.04))
                            )
                            .contentShape(Rectangle())
                            .onTapGesture {
                                expression = entry.result
                                NSPasteboard.general.clearContents()
                                NSPasteboard.general.setString(entry.result, forType: .string)
                                Toast.show("Copied \(entry.result)", style: .success)
                            }
                        }
                    }
                    .padding(12)
                }
            }
        }
    }

    private func commitCurrent() {
        guard let res = formattedResult else { return }
        history.record(expression: expression, result: res)
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(res, forType: .string)
        Toast.show("Copied \(res)", style: .success)
    }
}

// MARK: - UnitsTool & UnitsView

@MainActor
public struct UnitsTool: RingTool {
    public let services: Services

    public func makeItem() -> RingItem {
        return RingItem(
            id: ToolKind.units.rawValue,
            title: ToolKind.units.title,
            detail: "Units & Live FX",
            icon: .symbol(ToolKind.units.symbol),
            accentColor: ToolKind.units.accentColor
        ) { ctx in
            services.panels.show(
                id: "units",
                size: CGSize(width: 420, height: 440),
                near: ctx.cursor,
                closesWhenInactive: false,
                positionKey: "units"
            ) { dismiss in
                UnitsView(onClose: dismiss)
            }
        }
    }
}

public struct UnitsView: View {
    @ObservedObject private var units = Units.shared
    public let onClose: () -> Void

    @State private var query: String = "100 km to mi"

    public init(onClose: @escaping () -> Void) {
        self.onClose = onClose
    }

    private var conversion: UnitConversionResult? {
        units.convert(query)
    }

    public var body: some View {
        VStack(spacing: 0) {
            PanelHeader(
                title: "Unit & Currency Converter",
                symbol: ToolKind.units.symbol,
                accent: ToolKind.units.accentColor,
                onClose: onClose
            ) {
                Button {
                    units.refreshRatesAsync()
                    Toast.show("Refreshed ECB exchange rates", style: .info)
                } label: {
                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
                .help("Refresh Currency Rates")
            }

            VStack(spacing: 12) {
                HStack(spacing: 8) {
                    Image(systemName: "arrow.left.arrow.right")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(ToolKind.units.accentColor)

                    TextField("Try '250 usd to eur', '72 f to c', '4096 mb to gb'…", text: $query)
                        .textFieldStyle(.plain)
                        .font(.system(size: 15, weight: .medium, design: .monospaced))
                        .foregroundStyle(Color.primary)
                }
                .padding(12)
                .glassCard(cornerRadius: 10, fillOpacity: 0.11)

                if let conv = conversion {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(conv.primaryText)
                                    .font(.system(size: 24, weight: .bold))
                                    .foregroundStyle(Color.primary)
                                Text(conv.secondaryText)
                                    .font(.system(size: 11.5))
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Button {
                                NSPasteboard.general.clearContents()
                                NSPasteboard.general.setString(conv.primaryText, forType: .string)
                                Toast.show("Copied \(conv.primaryText)", style: .success)
                            } label: {
                                Label("Copy", systemImage: "doc.on.doc")
                                    .font(.system(size: 11.5, weight: .semibold))
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(Color(red: 0.08, green: 0.08, blue: 0.09))
                            .controlSize(.small)
                        }
                        .padding(14)
                        .background(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(Color.primary.opacity(0.045))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .strokeBorder(Color.primary.opacity(0.08), lineWidth: 1)
                        )

                        if !conv.companions.isEmpty {
                            Text("Related Conversions")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(.secondary)

                            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                                ForEach(Array(conv.companions.enumerated()), id: \.offset) { _, item in
                                    HStack {
                                        Text(item.unit)
                                            .font(.system(size: 11, weight: .semibold))
                                            .foregroundStyle(.secondary)
                                        Spacer()
                                        Text(item.value)
                                            .font(.system(size: 12.5, weight: .semibold, design: .monospaced))
                                            .foregroundStyle(.primary)
                                    }
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 8)
                                    .background(
                                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                                            .fill(Color.primary.opacity(0.05))
                                    )
                                }
                            }
                        }
                    }
                } else {
                    Text("Type any number + unit (e.g. `100 km to mi`, `98.6 f to c`, `150 usd to inr`)")
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                        .padding(.vertical, 20)
                }

                Spacer(minLength: 4)

                // Category presets
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(UnitCategory.allCases) { cat in
                            Button {
                                query = cat.sampleQuery
                            } label: {
                                HStack(spacing: 4) {
                                    Image(systemName: cat.symbol)
                                        .font(.system(size: 10))
                                    Text(cat.rawValue)
                                        .font(.system(size: 11, weight: .medium))
                                }
                                .padding(.horizontal, 9)
                                .padding(.vertical, 5)
                                .background(
                                    Capsule()
                                        .fill(Color.primary.opacity(0.08))
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
            .padding(14)
        }
    }
}
