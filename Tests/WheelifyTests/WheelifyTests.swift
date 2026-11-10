import XCTest
@testable import Wheelify

final class WheelifyTests: XCTestCase {

    func testCalculatorArithmeticAndPrecedence() {
        XCTAssertEqual(Calculator.evaluate("2 + 3 * 4"), 14.0)
        XCTAssertEqual(Calculator.evaluate("(2 + 3) * 4"), 20.0)
        XCTAssertEqual(Calculator.evaluate("2^10"), 1024.0)
        XCTAssertEqual(Calculator.evaluate("5!"), 120.0)
        XCTAssertEqual(Calculator.evaluate("50% * 200"), 100.0)
        XCTAssertEqual(Calculator.evaluate("3(4 + 5)"), 27.0)
    }

    func testCalculatorScientificFunctions() {
        let sqrtVal = Calculator.evaluate("sqrt(144)")
        XCTAssertEqual(sqrtVal, 12.0)

        let trigVal = Calculator.evaluate("cos(0) + sin(0)")
        XCTAssertEqual(trigVal, 1.0)

        let logVal = Calculator.evaluate("log(1000)")
        XCTAssertNotNil(logVal)
        XCTAssertEqual(logVal!, 3.0, accuracy: 1e-9)

        let prog = Calculator.programmerReadout(255)
        XCTAssertEqual(prog?.hex, "0xFF")
        XCTAssertEqual(prog?.octal, "0o377")
        XCTAssertEqual(prog?.binary, "0b11111111")
    }

    func testUnitsConverter() {
        let kmToMi = Units.shared.convert("100 km to mi")
        XCTAssertNotNil(kmToMi)
        XCTAssertEqual(kmToMi?.category, .length)
        XCTAssertEqual(kmToMi!.targetValue, 62.1371, accuracy: 0.01)

        let tempCtoF = Units.shared.convert("100 c to f")
        XCTAssertNotNil(tempCtoF)
        XCTAssertEqual(tempCtoF?.category, .temperature)
        XCTAssertEqual(tempCtoF!.targetValue, 212.0, accuracy: 0.01)

        let dataConv = Units.shared.convert("2048 mb to gb")
        XCTAssertNotNil(dataConv)
        XCTAssertEqual(dataConv?.category, .data)
        XCTAssertEqual(dataConv!.targetValue, 2.0, accuracy: 0.001)

        let currencyConv = Units.shared.convert("100 usd to eur")
        XCTAssertNotNil(currencyConv)
        XCTAssertEqual(currencyConv?.category, .currency)
        XCTAssertTrue(currencyConv!.targetValue > 0)
    }

    func testRingGeometryAnglesAndSlices() {
        // Slice 0 is at 12 o'clock (+pi/2)
        let a0 = RingGeometry.sliceAngle(index: 0, count: 8)
        XCTAssertEqual(a0, .pi / 2.0, accuracy: 1e-9)

        // Nearest index for +pi/2 is 0
        XCTAssertEqual(RingGeometry.nearestIndex(theta: .pi / 2.0, count: 8), 0)
        // Nearest index for 0 (3 o'clock) is 2 when count = 8
        XCTAssertEqual(RingGeometry.nearestIndex(theta: 0.0, count: 8), 2)
        // Nearest index for -pi/2 (6 o'clock) is 4 when count = 8
        XCTAssertEqual(RingGeometry.nearestIndex(theta: -.pi / 2.0, count: 8), 4)
        // Nearest index for pi (9 o'clock) is 6 when count = 8
        XCTAssertEqual(RingGeometry.nearestIndex(theta: .pi, count: 8), 6)
    }

    func testRingGeometryChildLayout() {
        let children = [
            RingItem(id: "c1", title: "One", icon: .symbol("1.circle")),
            RingItem(id: "c2", title: "Two", icon: .symbol("2.circle")),
            RingItem(id: "c3", title: "Three", icon: .symbol("3.circle"))
        ]
        let layout = RingGeometry.childLayout(parent: .pi / 2.0, children: children)
        XCTAssertEqual(layout.centers.count, 3)
        XCTAssertEqual(layout.centers[1], .pi / 2.0, accuracy: 1e-6)
        XCTAssertEqual(RingGeometry.nearestChild(theta: .pi / 2.0, in: layout), 1)
    }

    @MainActor
    func testRingModelPaginationAndInlineSearch() {
        let model = RingModel()
        model.inlineEvaluator = { query in
            if let v = Calculator.evaluate(query) {
                return InlineCommandResult(title: Calculator.format(v), subtitle: "Math", copyValue: Calculator.format(v))
            }
            return nil
        }

        let sampleItems = (0..<16).map { idx in
            RingItem(id: "item.\(idx)", title: "Tool \(idx)", icon: .symbol("star"))
        }
        model.reset(items: sampleItems, center: nil, capacity: 8)
        XCTAssertEqual(model.pages.count, 2)
        XCTAssertEqual(model.items.count, 8)

        model.turnPage(1)
        XCTAssertEqual(model.page, 1)

        model.updateSearchQuery("12 * 12")
        XCTAssertEqual(model.inlineResult?.title, "144")
    }

    func testClipboardTransformsAndHexColor() {
        let item = ClipItem(kind: .text("#00E5FF"))
        XCTAssertNotNil(item.detectedHexColor)

        XCTAssertEqual(ClipboardTransform.uppercase.apply(to: "wheelify"), "WHEELIFY")
        let encoded = ClipboardTransform.base64Encode.apply(to: "hello")
        XCTAssertEqual(ClipboardTransform.base64Decode.apply(to: encoded), "hello")
    }

    func testGlassThemesAndLatestAIModels() {
        XCTAssertTrue(RingStyle.allCases.contains(.liquidGlass))
        XCTAssertTrue(RingStyle.allCases.contains(.daylightGlass))
        XCTAssertEqual(RingStyle.daylightGlass.colorScheme, .light)
        XCTAssertEqual(RingStyle.liquidGlass.colorScheme, .light)
        XCTAssertEqual(RingStyle.obsidian.colorScheme, .dark)

        XCTAssertEqual(ClaudeModel.opus55.rawValue, "claude-opus-5-5")
        XCTAssertEqual(ClaudeModel.fable52.rawValue, "claude-fable-5-2")
        XCTAssertEqual(OpenAIModel.gpt6Astra.rawValue, "gpt-6-astra")
        XCTAssertEqual(OpenAIModel.gpt61Sol.rawValue, "gpt-6.1-sol")
        XCTAssertEqual(GeminiModel.gemini4Argon.rawValue, "gemini-4-argon")
        XCTAssertEqual(GeminiModel.gemini38Flash.rawValue, "gemini-3.8-flash")
        XCTAssertEqual(OllamaPresetModel.qwen35.rawValue, "qwen3.5")
    }
}
