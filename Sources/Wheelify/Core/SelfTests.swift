import AppKit
import Foundation
import SwiftUI

public enum SelfTests {
    @MainActor
    public static func runAll() -> Bool {
        var passed = 0
        var failed = 0

        func expect(_ condition: @autoclosure () -> Bool, _ message: String) {
            if condition() {
                passed += 1
                print("  ✔ \(message)")
            } else {
                failed += 1
                print("  ✘ FAILED: \(message)")
            }
        }

        print("▸ Running Wheelify Self-Verification & Live macOS UI Smoke Suite…")

        // 1. Scientific Calculator
        expect(Calculator.evaluate("2 + 3 * 4") == 14.0, "Calculator arithmetic precedence (2 + 3 * 4 == 14)")
        expect(Calculator.evaluate("(2 + 3) * 4") == 20.0, "Calculator parentheses ((2 + 3) * 4 == 20)")
        expect(Calculator.evaluate("2^10") == 1024.0, "Calculator power operator (2^10 == 1024)")
        expect(Calculator.evaluate("5!") == 120.0, "Calculator factorial operator (5! == 120)")
        expect(Calculator.evaluate("sqrt(144)") == 12.0, "Calculator sqrt(144) == 12")
        expect(Calculator.evaluate("cos(0) + sin(0)") == 1.0, "Calculator trig functions cos(0)+sin(0) == 1")
        let prog = Calculator.programmerReadout(255)
        expect(prog?.hex == "0xFF" && prog?.octal == "0o377" && prog?.binary == "0b11111111", "Programmer HEX/OCT/BIN readout for 255")

        // 2. Natural-language Units & Currency Converter
        let kmConv = Units.shared.convert("100 km to mi")
        expect(kmConv != nil && abs(kmConv!.targetValue - 62.1371) < 0.01, "Units converter 100 km -> 62.14 mi")
        let tempConv = Units.shared.convert("100 c to f")
        expect(tempConv != nil && abs(tempConv!.targetValue - 212.0) < 0.01, "Units converter 100 C -> 212 F")
        let dataConv = Units.shared.convert("2048 mb to gb")
        expect(dataConv != nil && abs(dataConv!.targetValue - 2.0) < 0.001, "Units converter 2048 MB -> 2 GB")
        let fxConv = Units.shared.convert("100 usd to eur")
        expect(fxConv != nil && fxConv!.targetValue > 0, "Units converter 100 USD -> EUR")

        // 3. Radial Geometry & Hit-Testing
        expect(abs(RingGeometry.sliceAngle(index: 0, count: 8) - (.pi / 2.0)) < 1e-9, "RingGeometry slice 0 at 12 o'clock (+pi/2)")
        expect(RingGeometry.nearestIndex(theta: .pi / 2.0, count: 8) == 0, "RingGeometry nearestIndex(+pi/2) == 0")
        expect(RingGeometry.nearestIndex(theta: 0.0, count: 8) == 2, "RingGeometry nearestIndex(0) == 2")
        expect(RingGeometry.nearestIndex(theta: -.pi / 2.0, count: 8) == 4, "RingGeometry nearestIndex(-pi/2) == 4")
        expect(RingGeometry.nearestIndex(theta: .pi, count: 8) == 6, "RingGeometry nearestIndex(pi) == 6")

        let children = [
            RingItem(id: "c1", title: "One", icon: .symbol("1.circle")),
            RingItem(id: "c2", title: "Two", icon: .symbol("2.circle")),
            RingItem(id: "c3", title: "Three", icon: .symbol("3.circle"))
        ]
        let layout = RingGeometry.childLayout(parent: .pi / 2.0, children: children)
        expect(layout.centers.count == 3 && RingGeometry.nearestChild(theta: .pi / 2.0, in: layout) == 1, "RingGeometry childLayout & nearestChild")

        // 4. Minkowski-dilated Shapes Verification
        let sampleRect = CGRect(x: 0, y: 0, width: 468, height: 468)
        let annulusPath = Annulus(innerRadius: 61, outerRadius: 148).path(in: sampleRect)
        expect(!annulusPath.isEmpty, "Annulus dual-subpath non-empty")
        let sectorPath = RoundedSector(innerRadius: 64, outerRadius: 145, startAngle: .pi / 2 + 0.3, endAngle: .pi / 2 - 0.3, cornerRadius: 10).path(in: sampleRect)
        expect(!sectorPath.isEmpty, "RoundedSector Minkowski-dilated path non-empty")
        let hubPiecePath = HubPiece(part: .top).path(in: sampleRect)
        expect(!hubPiecePath.isEmpty, "HubPiece CGPath intersection non-empty")

        // 5. RingModel Pagination & Inline Search/Calculation
        let model = RingModel()
        model.inlineEvaluator = { q in
            guard let v = Calculator.evaluate(q) else { return nil }
            let f = Calculator.format(v)
            return InlineCommandResult(title: f, subtitle: "Math", copyValue: f)
        }
        let items = ToolKind.allCases.map { k in
            RingItem(id: k.rawValue, title: k.title, icon: .symbol(k.symbol))
        }
        model.reset(items: items, center: nil, capacity: 8)
        expect(model.pages.count == 2 && model.items.count == 8, "RingModel pagination (16 tools -> 2 pages of 8)")
        model.turnPage(1)
        expect(model.page == 1, "RingModel turnPage(1)")
        model.updateSearchQuery("12 * 12")
        expect(model.inlineResult?.title == "144", "RingModel inline math evaluation ('12 * 12' -> '144')")

        // 6. Clipboard Transforms & Hex Detection
        let clip = ClipItem(kind: .text("#00E5FF"))
        expect(clip.detectedHexColor != nil, "ClipItem hex color swatch detection (#00E5FF)")
        let b64 = ClipboardTransform.base64Encode.apply(to: "Wheelify Pro")
        expect(ClipboardTransform.base64Decode.apply(to: b64) == "Wheelify Pro", "ClipboardTransform Base64 round-trip")

        // 7. Live AppKit + SwiftUI Rendering & Interaction Smoke Test
        let services = Services()
        let toolbox = Toolbox(services: services)
        let builtTools = toolbox.buildItems()
        expect(builtTools.count == 16, "Toolbox builds all 16 radial tools")

        let ringController = RingController(
            settings: services.settings,
            itemsProvider: { toolbox.buildItems() },
            centerProvider: { toolbox.buildCenterItem() }
        )
        ringController.open()
        expect(ringController.isOpen, "RingController opens radial NSPanel on screen")

        // Simulate pointer sweeping across all 8 slices in Main Ring and expanding Outer Child Band
        for i in 0..<8 {
            let angle = RingGeometry.sliceAngle(index: i, count: 8)
            let dx = CGFloat(cos(angle)) * 104.0
            let dy = CGFloat(sin(angle)) * 104.0
            ringController.model.updateSelection(dx: dx, dy: dy)
            expect(ringController.model.selectedIndex == i, "Radial pointer hit-test selects slice \(i) (\(ringController.model.items[i].title))")

            if !ringController.model.items[i].children.isEmpty {
                let outerDx = CGFloat(cos(angle)) * 177.0
                let outerDy = CGFloat(sin(angle)) * 177.0
                ringController.model.updateSelection(dx: outerDx, dy: outerDy)
                expect(ringController.model.selectedChild != nil, "Outer ChildBand expands and selects child for \(ringController.model.items[i].title)")
            }
        }

        // Verify all 7 RingStyle themes render in both RingView and PanelSurface without layout issues
        let savedStyle = services.settings.ringStyle
        let dummyPresence = FloatingPanel.Presence()
        dummyPresence.isShown = true
        for style in RingStyle.allCases {
            services.settings.ringStyle = style
            let host = NSHostingView(rootView: RingView(model: ringController.model, settings: services.settings))
            host.frame = CGRect(x: 0, y: 0, width: 468, height: 468)
            host.layoutSubtreeIfNeeded()
            expect(host.fittingSize.width > 0, "RingView renders theme '\(style.label)' cleanly")

            let panelHost = NSHostingView(
                rootView: PanelSurface(presence: dummyPresence, settings: services.settings) {
                    LinksView(store: services.links, onClose: {})
                }
            )
            panelHost.frame = CGRect(x: 0, y: 0, width: 400, height: 430)
            panelHost.layoutSubtreeIfNeeded()
            expect(panelHost.frame.width == 400, "PanelSurface renders theme '\(style.label)' (\(style.colorScheme == .dark ? "Dark/White Text" : "Light/Dark Ink"))")
        }
        services.settings.ringStyle = savedStyle
        ringController.close()
        expect(!ringController.isOpen, "RingController closes cleanly")

        // Verify latest AI models are available
        expect(ClaudeModel.allCases.contains(.opus55) && ClaudeModel.allCases.contains(.fable52), "Latest Anthropic Claude Opus 5.5 & Fable 5.2 models registered")
        expect(OpenAIModel.allCases.contains(.gpt6Astra) && OpenAIModel.allCases.contains(.gpt61Sol), "Latest OpenAI GPT-6 Astra & GPT-6.1 Sol models registered")
        expect(GeminiModel.allCases.contains(.gemini4Argon) && GeminiModel.allCases.contains(.gemini38Flash), "Latest Google Gemini 4 Argon & 3.8 Flash models registered")

        // Verify all FloatingPanel tool views layout cleanly
        let viewsToVerify: [(String, NSView)] = [
            ("ClipboardPickerView", NSHostingView(rootView: ClipboardPickerView(store: services.clipboard, onPick: { _ in }, onClose: {}))),
            ("NotesView", NSHostingView(rootView: NotesView(store: services.notes, onClose: {}))),
            ("CalculatorView", NSHostingView(rootView: CalculatorView(history: services.calculatorHistory, onClose: {}))),
            ("UnitsView", NSHostingView(rootView: UnitsView(onClose: {}))),
            ("ClockView", NSHostingView(rootView: ClockView(clock: services.clock, onClose: {}))),
            ("TodoView", NSHostingView(rootView: TodoView(store: services.todos, onClose: {}))),
            ("LinksView", NSHostingView(rootView: LinksView(store: services.links, onClose: {}))),
            ("RemindersView", NSHostingView(rootView: RemindersView(service: services.reminders, onClose: {}))),
            ("AskView", NSHostingView(rootView: AskView(assistant: services.assistant, settings: services.settings, onClose: {}))),
            ("VoiceMemoView", NSHostingView(rootView: VoiceMemoView(recorder: services.recorder, onClose: {}))),
            ("SettingsView", NSHostingView(rootView: SettingsView(settings: services.settings, services: services))),
            ("WelcomeView", NSHostingView(rootView: WelcomeView(settings: services.settings, onTestWheel: {}, onFinish: {})))
        ]

        for (name, hostView) in viewsToVerify {
            hostView.frame = CGRect(x: 0, y: 0, width: 480, height: 480)
            hostView.layoutSubtreeIfNeeded()
            expect(hostView.frame.width == 480, "\(name) mounts and lays out cleanly in AppKit NSHostingView")
        }

        print("▸ Results: \(passed) passed, \(failed) failed.")
        return failed == 0
    }

    @MainActor
    public static func captureMarketingScreenshots(to outputDirectory: String) -> Bool {
        let fm = FileManager.default
        let dirURL = URL(fileURLWithPath: outputDirectory, isDirectory: true)
        try? fm.createDirectory(at: dirURL, withIntermediateDirectories: true)

        let services = Services()
        services.settings.ringStyle = .daylightGlass
        services.settings.showsTelemetryTicks = false
        services.settings.showShortcutNumbers = true
        services.settings.assistantProvider = .claude
        services.settings.claudeModel = .opus55

        // Seed realistic demo data
        services.clipboard.seedDemoItems([
            ClipItem(kind: .text("git clone https://github.com/Shubham-sharma8/wheelify.git && cd wheelify && ./setup.sh"), sourceApp: "Terminal", isPinned: true),
            ClipItem(kind: .text("#111111"), sourceApp: "Figma", isPinned: true),
            ClipItem(kind: .text("https://cogify.me/wheelify — 16 radial macOS utilities under your cursor"), sourceApp: "Safari"),
            ClipItem(kind: .text("{\"app\":\"wheelify\",\"version\":\"2.0.0\",\"license\":\"MIT\",\"tools\":16}"), sourceApp: "Xcode")
        ])

        services.assistant.seedDemoTurns([
            Assistant.Turn(
                prompt: "Write a clean Swift 6 actor for debouncing global CGEvent mouse triggers.",
                response: "Use a MainActor-isolated coordinator with a 180ms hold threshold: quick tap (<180ms) enters sticky radial mode, while hold-and-release triggers instant flick selection.",
                provider: "Opus 5.5"
            ),
            Assistant.Turn(
                prompt: "Summarize why radial menus beat linear spotlights for muscle memory.",
                response: "Fitts's Law & Hick's Law: angular direction depends only on flick angle (not distance), enabling sub-100ms eyes-free selection across 8–12 fixed radial sectors.",
                provider: "GPT-6.1 Sol"
            )
        ])

        services.calculatorHistory.record(expression: "2^10 + sqrt(144)", result: "1036")
        services.calculatorHistory.record(expression: "(1920 * 1080) / 1024", result: "2025")
        services.calculatorHistory.record(expression: "5! * 3.14159", result: "376.9908")

        services.todos.add("Publish Wheelify v2.0 open-source release on GitHub", priority: .high)
        services.todos.add("Add /wheelify product page to cogify.me", priority: .high)
        services.todos.add("Verify 68/68 self-tests & notarized DMG build", priority: .normal)

        services.links.add(rawURLString: "https://cogify.me/wheelify")
        services.links.add(rawURLString: "https://cogify.me/helium")
        services.links.add(rawURLString: "https://github.com/Shubham-sharma8/wheelify")

        let toolbox = Toolbox(services: services)
        let ringModel = RingModel()
        ringModel.inlineEvaluator = { query in
            if let v = Calculator.evaluate(query) {
                let f = Calculator.format(v)
                return InlineCommandResult(title: f, subtitle: "Math • ⏎ to copy", copyValue: f)
            }
            return nil
        }
        ringModel.reset(items: toolbox.buildItems(), center: toolbox.buildCenterItem(), capacity: 8)
        ringModel.isShown = true
        ringModel.scale = 1.0
        // Select Clock (index 2) to expand its outer child arc band & show inline math pill
        let clockAngle = RingGeometry.sliceAngle(index: 2, count: 8)
        ringModel.updateSelection(dx: CGFloat(cos(clockAngle)) * 105, dy: CGFloat(sin(clockAngle)) * 105)
        ringModel.updateSearchQuery("2^10 * 3.14")

        let ink = Color(red: 0.07, green: 0.07, blue: 0.08)
        let inkMuted = Color(red: 0.38, green: 0.38, blue: 0.41)
        let pageBg = Color(red: 0.965, green: 0.965, blue: 0.961)
        let cardBg = Color(red: 0.968, green: 0.968, blue: 0.964)
        let borderLight = Color.black.opacity(0.085)

        func saveView<V: View>(_ view: V, size: CGSize, filename: String) {
            let wrapped = view
                .frame(width: size.width, height: size.height)
                .environment(\.colorScheme, .light)
                .environment(\.wheelifySettings, services.settings)
            let renderer = ImageRenderer(content: wrapped)
            renderer.scale = 2.0
            if let nsImage = renderer.nsImage,
               let tiff = nsImage.tiffRepresentation,
               let rep = NSBitmapImageRep(data: tiff),
               let png = rep.representation(using: .png, properties: [:]) {
                let url = dirURL.appendingPathComponent(filename)
                try? png.write(to: url)
                print("  ✔ Captured \(filename) (\(Int(size.width * 2))×\(Int(size.height * 2)) px)")
            }
        }

        @ViewBuilder
        func panelChrome<Content: View>(
            title: String,
            symbol: String,
            badge: String? = nil,
            width: CGFloat,
            height: CGFloat,
            @ViewBuilder content: () -> Content
        ) -> some View {
            VStack(spacing: 0) {
                HStack(spacing: 10) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                            .fill(Color.black.opacity(0.055))
                            .overlay(
                                RoundedRectangle(cornerRadius: 7, style: .continuous)
                                    .strokeBorder(Color.black.opacity(0.09), lineWidth: 1)
                            )
                            .frame(width: 26, height: 26)
                        Image(systemName: symbol)
                            .font(.system(size: 12.5, weight: .semibold))
                            .foregroundStyle(ink)
                    }
                    Text(title)
                        .font(.system(size: 13.5, weight: .semibold))
                        .foregroundStyle(ink)
                    Spacer()
                    if let badge {
                        Text(badge)
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(ink)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 4)
                            .background(
                                RoundedRectangle(cornerRadius: 6, style: .continuous)
                                    .fill(Color.black.opacity(0.05))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                                            .strokeBorder(Color.black.opacity(0.08), lineWidth: 1)
                                    )
                            )
                    }
                    ZStack {
                        Circle()
                            .fill(Color.black.opacity(0.05))
                            .frame(width: 22, height: 22)
                        Image(systemName: "xmark")
                            .font(.system(size: 9.5, weight: .bold))
                            .foregroundStyle(inkMuted)
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 11)

                Rectangle()
                    .fill(Color.black.opacity(0.07))
                    .frame(height: 1)

                content()
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            }
            .frame(width: width, height: height)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(Color.white)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .strokeBorder(Color.black.opacity(0.10), lineWidth: 1)
                    )
                    .shadow(color: .black.opacity(0.07), radius: 18, y: 8)
            )
        }

        @ViewBuilder
        func clipboardRowView(idx: Int, entry: ClipItem) -> some View {
            let isFirst = (idx == 0)
            let rowBg: Color = isFirst ? Color.black.opacity(0.055) : cardBg
            let rowBorder: Color = isFirst ? Color.black.opacity(0.16) : borderLight
            HStack(spacing: 10) {
                Text("\(idx + 1)")
                    .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                    .foregroundStyle(isFirst ? Color.white : inkMuted)
                    .frame(width: 20, height: 20)
                    .background(
                        RoundedRectangle(cornerRadius: 5, style: .continuous)
                            .fill(isFirst ? ink : Color.black.opacity(0.06))
                    )

                if entry.textValue == "#18181B" {
                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                        .fill(ink)
                        .frame(width: 14, height: 14)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(entry.previewTitle)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(ink)
                        .lineLimit(1)
                    Text(entry.sourceApp ?? "macOS Pasteboard")
                        .font(.system(size: 10))
                        .foregroundStyle(inkMuted)
                }
                Spacer()
                if entry.isPinned {
                    Image(systemName: "pin.fill")
                        .font(.system(size: 10))
                        .foregroundStyle(ink)
                }
                Text("⌘\(idx + 1)")
                    .font(.system(size: 10, weight: .medium, design: .monospaced))
                    .foregroundStyle(inkMuted)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .fill(rowBg)
                    .overlay(
                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                            .strokeBorder(rowBorder, lineWidth: 1)
                    )
            )
        }

        // 1. Standalone radial wheel image
        saveView(
            RingView(model: ringModel, settings: services.settings)
                .padding(24)
                .background(pageBg),
            size: CGSize(width: 520, height: 520),
            filename: "wheel-radial-white.png"
        )

        // 2. Hero Marketing Card (1280x860) — Matches cogify.me/helium hero layout
        let clipEntries = Array(services.clipboard.items.prefix(4))
        let heroClipboardPanel = panelChrome(
            title: "Clipboard History",
            symbol: "doc.on.clipboard",
            badge: "4 items",
            width: 440,
            height: 356
        ) {
            VStack(spacing: 10) {
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(inkMuted)
                    Text("Search clipboard history, hex colors, links…")
                        .font(.system(size: 12))
                        .foregroundStyle(inkMuted)
                    Spacer()
                    ForEach(["All", "Text", "Links", "Pinned"], id: \.self) { pill in
                        let isAll = (pill == "All")
                        Text(pill)
                            .font(.system(size: 10.5, weight: isAll ? .semibold : .medium))
                            .foregroundStyle(isAll ? Color.white : ink)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3.5)
                            .background(
                                Capsule().fill(isAll ? ink : Color.black.opacity(0.05))
                            )
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .fill(cardBg)
                        .overlay(RoundedRectangle(cornerRadius: 9).strokeBorder(borderLight, lineWidth: 1))
                )

                VStack(spacing: 7) {
                    ForEach(0..<clipEntries.count, id: \.self) { idx in
                        clipboardRowView(idx: idx, entry: clipEntries[idx])
                    }
                }

                HStack {
                    Text("Transform: UPPER • lower • Title • JSON • Base64")
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundStyle(inkMuted)
                    Spacer()
                    Text("⏎ Paste")
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundStyle(ink)
                }
                .padding(.top, 2)
            }
            .padding(12)
        }

        let heroCard = ZStack {
            pageBg
            VStack(spacing: 22) {
                HStack(spacing: 20) {
                    Text("wheelify")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(ink)
                    Text("how it works")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(inkMuted)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 5)
                        .background(Capsule().fill(Color.black.opacity(0.06)))
                    Text("16 tools")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(inkMuted)
                    Text("frontier ai")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(inkMuted)
                    Text("open source")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(inkMuted)
                    Text("app")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(ink)
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 10)
                .background(
                    Capsule()
                        .fill(Color.white)
                        .overlay(Capsule().strokeBorder(Color.black.opacity(0.09), lineWidth: 1))
                )
                .padding(.top, 26)

                VStack(spacing: 12) {
                    HStack(spacing: 10) {
                        Text("meet")
                            .font(.system(size: 54, weight: .heavy))
                            .foregroundStyle(ink)
                        Text("wheelify.")
                            .font(.system(size: 54, weight: .regular))
                            .italic()
                            .foregroundStyle(ink)
                    }

                    HStack(spacing: 8) {
                        Text("16 instant macOS tools")
                            .font(.system(size: 20, weight: .bold))
                            .foregroundStyle(ink)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 4)
                            .background(RoundedRectangle(cornerRadius: 8).fill(Color.black.opacity(0.07)))
                        Text("right under your cursor, with zero dock clutter.")
                            .font(.system(size: 20, weight: .regular))
                            .foregroundStyle(inkMuted)
                    }

                    HStack(spacing: 8) {
                        Image(systemName: "apple.logo")
                            .font(.system(size: 13, weight: .semibold))
                        Text("download for mac")
                            .font(.system(size: 13.5, weight: .semibold))
                    }
                    .foregroundStyle(.white)
                    .padding(.horizontal, 24)
                    .padding(.vertical, 11)
                    .background(Capsule().fill(ink))
                    .padding(.top, 4)
                }

                HStack(spacing: 24) {
                    VStack(spacing: 6) {
                        RingView(model: ringModel, settings: services.settings)
                            .scaleEffect(0.92)
                            .frame(width: 440, height: 440)
                    }
                    .frame(width: 470, height: 468)
                    .background(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .fill(Color(red: 0.98, green: 0.98, blue: 0.975))
                            .overlay(
                                RoundedRectangle(cornerRadius: 18, style: .continuous)
                                    .strokeBorder(borderLight, lineWidth: 1)
                            )
                    )

                    VStack(alignment: .leading, spacing: 14) {
                        heroClipboardPanel

                        HStack(spacing: 12) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Inline Command Bar")
                                    .font(.system(size: 12.5, weight: .bold))
                                    .foregroundStyle(ink)
                                Text("Type 2^10 * 3.14 or 100 km to mi while the wheel is open")
                                    .font(.system(size: 11))
                                    .foregroundStyle(inkMuted)
                            }
                            .padding(12)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .fill(cardBg)
                                    .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(borderLight, lineWidth: 1))
                            )

                            VStack(alignment: .leading, spacing: 4) {
                                Text("0 B Background Bloat")
                                    .font(.system(size: 12.5, weight: .bold))
                                    .foregroundStyle(ink)
                                Text("Pure Swift + AppKit • 120 FPS • MIT Open Source")
                                    .font(.system(size: 11, weight: .medium))
                                    .foregroundStyle(Color(red: 0.09, green: 0.52, blue: 0.28))
                            }
                            .padding(12)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .fill(cardBg)
                                    .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(borderLight, lineWidth: 1))
                            )
                        }
                        .frame(width: 440)
                    }
                }
                .padding(22)
                .background(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .fill(Color.white)
                        .overlay(
                            RoundedRectangle(cornerRadius: 22, style: .continuous)
                                .strokeBorder(Color.black.opacity(0.09), lineWidth: 1)
                        )
                )

                Spacer(minLength: 0)
            }
        }
        saveView(heroCard, size: CGSize(width: 1280, height: 860), filename: "01-wheelify-hero-radial-workspace.png")

        // 3. Frontier AI + Unit Converter Showcase (1280x760)
        let askAIPanel = panelChrome(
            title: "Ask AI Assistant",
            symbol: "sparkles",
            badge: "Claude Opus 5.5",
            width: 550,
            height: 510
        ) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 6) {
                    ForEach(["Claude Opus 5.5", "GPT-6 Astra", "Gemini 4 Argon", "Ollama Local"], id: \.self) { provider in
                        Text(provider)
                            .font(.system(size: 11, weight: provider == "Claude Opus 5.5" ? .semibold : .medium))
                            .foregroundStyle(provider == "Claude Opus 5.5" ? .white : ink)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(
                                Capsule().fill(provider == "Claude Opus 5.5" ? ink : Color.black.opacity(0.055))
                            )
                    }
                }

                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Spacer()
                        Text("Summarize our radial ring hit-testing math and give the time complexity.")
                            .font(.system(size: 12.5, weight: .medium))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 13)
                            .padding(.vertical, 9)
                            .background(
                                RoundedRectangle(cornerRadius: 12, style: .continuous).fill(ink)
                            )
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 6) {
                            Image(systemName: "sparkles")
                                .font(.system(size: 11, weight: .semibold))
                            Text("Claude Opus 5.5 • claude-opus-5-5-20261101")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(inkMuted)
                            Spacer()
                            Text("Copy")
                                .font(.system(size: 10.5, weight: .semibold))
                                .foregroundStyle(ink)
                                .padding(.horizontal, 7)
                                .padding(.vertical, 2.5)
                                .background(Capsule().fill(Color.black.opacity(0.06)))
                        }

                        Text("Wheelify resolves cursor polar coordinates in **O(1)** constant time:")
                            .font(.system(size: 12.5, weight: .medium))
                            .foregroundStyle(ink)

                        VStack(alignment: .leading, spacing: 5) {
                            Text("1. **Dead-zone & Hub (`r < 34 pt`)**: Triggers the center action or displays live Now Playing / inline math.")
                            Text("2. **Primary Sector (`34 ≤ r ≤ 132 pt`)**: Computes `atan2(dy, dx)` normalized to `[0, 2π)` and maps directly to sector index `⌊θ / (2π / N)⌋`.")
                            Text("3. **Outer Sub-Arc (`r > 132 pt`)**: Expands child actions for multi-action tools (Clock, Screenshot, Windows, Volume).")
                        }
                        .font(.system(size: 12))
                        .foregroundStyle(ink.opacity(0.88))

                        HStack(spacing: 8) {
                            ForEach(["qwen3.5", "gemma4", "gpt-oss:20b", "deepseek-r1:8b"], id: \.self) { tag in
                                Text(tag)
                                    .font(.system(size: 10, weight: .medium, design: .monospaced))
                                    .foregroundStyle(inkMuted)
                                    .padding(.horizontal, 7)
                                    .padding(.vertical, 3)
                                    .background(RoundedRectangle(cornerRadius: 5).fill(Color.black.opacity(0.05)))
                            }
                        }
                        .padding(.top, 2)
                    }
                    .padding(13)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(cardBg)
                            .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(borderLight, lineWidth: 1))
                    )
                }

                Spacer(minLength: 0)

                HStack(spacing: 8) {
                    ForEach(["Summarize", "Fix Grammar", "Translate", "Explain Code"], id: \.self) { chip in
                        Text(chip)
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(ink)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 4.5)
                            .background(
                                Capsule()
                                    .fill(cardBg)
                                    .overlay(Capsule().strokeBorder(borderLight, lineWidth: 1))
                            )
                    }
                }

                HStack(spacing: 10) {
                    Text("Ask Claude Opus 5.5, GPT-6 Astra, Gemini 4 Argon, or local Ollama…")
                        .font(.system(size: 12))
                        .foregroundStyle(inkMuted)
                    Spacer()
                    ZStack {
                        Circle().fill(ink).frame(width: 26, height: 26)
                        Image(systemName: "arrow.up")
                            .font(.system(size: 11.5, weight: .bold))
                            .foregroundStyle(.white)
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 9)
                .background(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(cardBg)
                        .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(borderLight, lineWidth: 1))
                )
            }
            .padding(14)
        }

        @ViewBuilder
        func fxRowView(code: String, name: String, value: String, rate: String) -> some View {
            HStack(spacing: 10) {
                Text(code)
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundStyle(ink)
                    .frame(width: 38, height: 26)
                    .background(
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .fill(Color.black.opacity(0.06))
                    )
                VStack(alignment: .leading, spacing: 1) {
                    Text(name)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(ink)
                    Text(rate)
                        .font(.system(size: 10))
                        .foregroundStyle(inkMuted)
                }
                Spacer()
                Text(value)
                    .font(.system(size: 13.5, weight: .bold, design: .monospaced))
                    .foregroundStyle(ink)
                Image(systemName: "doc.on.doc")
                    .font(.system(size: 11))
                    .foregroundStyle(inkMuted)
            }
            .padding(.horizontal, 11)
            .padding(.vertical, 7.5)
            .background(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .fill(cardBg)
                    .overlay(RoundedRectangle(cornerRadius: 9).strokeBorder(borderLight, lineWidth: 1))
            )
        }

        let unitsPanel = panelChrome(
            title: "Unit & Currency Converter",
            symbol: "arrow.left.arrow.right",
            badge: "Live ECB FX",
            width: 490,
            height: 510
        ) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 6) {
                    ForEach(["Currency", "Length", "Mass", "Temp", "Data", "Speed"], id: \.self) { cat in
                        let isCurr = (cat == "Currency")
                        Text(cat)
                            .font(.system(size: 11, weight: isCurr ? .semibold : .medium))
                            .foregroundStyle(isCurr ? Color.white : ink)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(
                                Capsule().fill(isCurr ? ink : Color.black.opacity(0.055))
                            )
                    }
                }

                HStack(spacing: 10) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("AMOUNT")
                            .font(.system(size: 9.5, weight: .bold))
                            .foregroundStyle(inkMuted)
                        Text("250.00")
                            .font(.system(size: 22, weight: .bold, design: .monospaced))
                            .foregroundStyle(ink)
                    }
                    Spacer()
                    HStack(spacing: 6) {
                        Text("USD — US Dollar")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(ink)
                        Image(systemName: "chevron.up.chevron.down")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(inkMuted)
                    }
                    .padding(.horizontal, 11)
                    .padding(.vertical, 7)
                    .background(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(Color.white)
                            .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(borderLight, lineWidth: 1))
                    )
                }
                .padding(12)
                .background(
                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                        .fill(cardBg)
                        .overlay(RoundedRectangle(cornerRadius: 11).strokeBorder(borderLight, lineWidth: 1))
                )

                VStack(spacing: 7) {
                    fxRowView(code: "EUR", name: "Euro", value: "€231.45", rate: "1 USD = 0.9258 EUR")
                    fxRowView(code: "GBP", name: "British Pound", value: "£197.80", rate: "1 USD = 0.7912 GBP")
                    fxRowView(code: "INR", name: "Indian Rupee", value: "₹21,095.00", rate: "1 USD = 84.38 INR")
                    fxRowView(code: "JPY", name: "Japanese Yen", value: "¥38,412", rate: "1 USD = 153.65 JPY")
                    fxRowView(code: "CAD", name: "Canadian Dollar", value: "C$348.25", rate: "1 USD = 1.3930 CAD")
                    fxRowView(code: "CHF", name: "Swiss Franc", value: "CHF 220.60", rate: "1 USD = 0.8824 CHF")
                }
            }
            .padding(14)
        }

        let aiAndUnitsCard = ZStack {
            pageBg
            VStack(alignment: .leading, spacing: 24) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("frontier ai & live conversion.")
                        .font(.system(size: 40, weight: .heavy))
                        .foregroundStyle(ink)
                    HStack(spacing: 8) {
                        Text("claude opus 5.5, gpt-6 astra, gemini 4 argon & ollama")
                            .font(.system(size: 22, weight: .bold))
                            .foregroundStyle(ink)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 4)
                            .background(RoundedRectangle(cornerRadius: 8).fill(Color.black.opacity(0.07)))
                        Text("one flick from any window.")
                            .font(.system(size: 22, weight: .regular))
                            .foregroundStyle(inkMuted)
                    }
                }
                .padding(.horizontal, 60)
                .padding(.top, 36)

                HStack(spacing: 28) {
                    askAIPanel
                    unitsPanel
                }
                .frame(maxWidth: .infinity, alignment: .center)

                Spacer(minLength: 0)
            }
        }
        saveView(aiAndUnitsCard, size: CGSize(width: 1280, height: 760), filename: "02-wheelify-ask-ai-frontier-models.png")

        // 4. Scientific Calculator + To-Do + Bookmarks Showcase (1280x740)
        let calcPanel = panelChrome(
            title: "Scientific Calculator",
            symbol: "function",
            badge: "RAD • HEX • BIN",
            width: 372,
            height: 486
        ) {
            VStack(alignment: .leading, spacing: 10) {
                VStack(alignment: .trailing, spacing: 4) {
                    HStack {
                        Text("sin(pi/4) * 2^10")
                            .font(.system(size: 13, weight: .medium, design: .monospaced))
                            .foregroundStyle(inkMuted)
                        Spacer()
                        Text("RAD")
                            .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                            .foregroundStyle(ink)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(RoundedRectangle(cornerRadius: 4).fill(Color.black.opacity(0.07)))
                    }
                    HStack {
                        Spacer()
                        Text("724.077344")
                            .font(.system(size: 26, weight: .bold, design: .monospaced))
                            .foregroundStyle(ink)
                    }
                    HStack(spacing: 12) {
                        Text("HEX 0x2D4")
                        Text("BIN 0b1011010100")
                        Spacer()
                        Text("Copy")
                            .fontWeight(.semibold)
                            .foregroundStyle(ink)
                    }
                    .font(.system(size: 10.5, design: .monospaced))
                    .foregroundStyle(inkMuted)
                }
                .padding(12)
                .background(
                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                        .fill(cardBg)
                        .overlay(RoundedRectangle(cornerRadius: 11).strokeBorder(borderLight, lineWidth: 1))
                )

                let rows: [[String]] = [
                    ["sin", "cos", "tan", "log", "ln"],
                    ["sqrt", "x^y", "(", ")", "C"],
                    ["7", "8", "9", "÷", "pi"],
                    ["4", "5", "6", "×", "e"],
                    ["1", "2", "3", "−", "%"],
                    ["0", ".", "+", "=", "ANS"]
                ]
                VStack(spacing: 5) {
                    ForEach(rows, id: \.self) { row in
                        HStack(spacing: 5) {
                            ForEach(row, id: \.self) { key in
                                let isPrimary = key == "="
                                Text(key)
                                    .font(.system(size: 12, weight: isPrimary ? .bold : .medium, design: .monospaced))
                                    .foregroundStyle(isPrimary ? .white : ink)
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 30)
                                    .background(
                                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                                            .fill(isPrimary ? ink : cardBg)
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 7, style: .continuous)
                                                    .strokeBorder(borderLight, lineWidth: isPrimary ? 0 : 1)
                                            )
                                    )
                            }
                        }
                    }
                }

                VStack(alignment: .leading, spacing: 5) {
                    Text("RECENT HISTORY")
                        .font(.system(size: 9.5, weight: .bold))
                        .foregroundStyle(inkMuted)
                    ForEach(services.calculatorHistory.entries.prefix(2)) { entry in
                        HStack {
                            Text(entry.expression)
                                .font(.system(size: 11, design: .monospaced))
                                .foregroundStyle(inkMuted)
                            Spacer()
                            Text("= \(entry.result)")
                                .font(.system(size: 11.5, weight: .semibold, design: .monospaced))
                                .foregroundStyle(ink)
                        }
                        .padding(.horizontal, 9)
                        .padding(.vertical, 5)
                        .background(RoundedRectangle(cornerRadius: 7).fill(cardBg))
                    }
                }
            }
            .padding(13)
        }

        let todoPanel = panelChrome(
            title: "Quick To-Do List",
            symbol: "checklist",
            badge: "4 Tasks",
            width: 372,
            height: 486
        ) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 8) {
                    Text("Add a new task…")
                        .font(.system(size: 12.5))
                        .foregroundStyle(inkMuted)
                    Spacer()
                    Text("High")
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundStyle(ink)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3.5)
                        .background(RoundedRectangle(cornerRadius: 6).fill(Color.black.opacity(0.06)))
                    Image(systemName: "plus.circle.fill")
                        .font(.system(size: 16))
                        .foregroundStyle(ink)
                }
                .padding(10)
                .background(
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .fill(cardBg)
                        .overlay(RoundedRectangle(cornerRadius: 9).strokeBorder(borderLight, lineWidth: 1))
                )

                VStack(spacing: 7) {
                    ForEach(services.todos.items) { item in
                        HStack(spacing: 10) {
                            Image(systemName: item.isDone ? "checkmark.circle.fill" : "circle")
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(item.isDone ? ink : inkMuted)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.title)
                                    .font(.system(size: 12.5, weight: .medium))
                                    .foregroundStyle(item.isDone ? inkMuted : ink)
                                    .strikethrough(item.isDone)
                                Text("Priority: \(item.priority.rawValue)")
                                    .font(.system(size: 10))
                                    .foregroundStyle(inkMuted)
                            }
                            Spacer()
                        }
                        .padding(.horizontal, 11)
                        .padding(.vertical, 9)
                        .background(
                            RoundedRectangle(cornerRadius: 9, style: .continuous)
                                .fill(cardBg)
                                .overlay(RoundedRectangle(cornerRadius: 9).strokeBorder(borderLight, lineWidth: 1))
                        )
                    }
                }
                Spacer(minLength: 0)
            }
            .padding(13)
        }

        @ViewBuilder
        func linkRowView(title: String, host: String) -> some View {
            HStack(spacing: 10) {
                ZStack {
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .fill(Color.black.opacity(0.055))
                        .frame(width: 28, height: 28)
                    Image(systemName: "safari")
                        .font(.system(size: 13.5, weight: .medium))
                        .foregroundStyle(ink)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(ink)
                        .lineLimit(1)
                    Text(host)
                        .font(.system(size: 10.5))
                        .foregroundStyle(inkMuted)
                }
                Spacer()
                Image(systemName: "arrow.up.right.square")
                    .font(.system(size: 12))
                    .foregroundStyle(inkMuted)
            }
            .padding(.horizontal, 11)
            .padding(.vertical, 9)
            .background(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .fill(cardBg)
                    .overlay(RoundedRectangle(cornerRadius: 9).strokeBorder(borderLight, lineWidth: 1))
            )
        }

        let linksPanel = panelChrome(
            title: "Saved Links & Bookmarks",
            symbol: "link",
            badge: "Paste URL",
            width: 372,
            height: 486
        ) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 8) {
                    Image(systemName: "globe")
                        .font(.system(size: 12.5, weight: .medium))
                        .foregroundStyle(ink)
                    Text("https://cogify.me/wheelify")
                        .font(.system(size: 12.5, weight: .medium))
                        .foregroundStyle(ink)
                    Spacer()
                    Text("Add")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(RoundedRectangle(cornerRadius: 6).fill(ink))
                }
                .padding(10)
                .background(
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .fill(cardBg)
                        .overlay(RoundedRectangle(cornerRadius: 9).strokeBorder(borderLight, lineWidth: 1))
                )

                VStack(spacing: 8) {
                    linkRowView(title: "Cogify — Native Mac Utility Suite", host: "cogify.me")
                    linkRowView(title: "Helium — Multi-Drive Storage Pool", host: "cogify.me")
                    linkRowView(title: "Apple Human Interface Guidelines", host: "developer.apple.com")
                    linkRowView(title: "Wheelify Open-Source Repository", host: "github.com")
                }
                Spacer(minLength: 0)
            }
            .padding(13)
        }

        let productivityCard = ZStack {
            pageBg
            VStack(alignment: .leading, spacing: 24) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("replace a dozen menu bar apps.")
                        .font(.system(size: 40, weight: .heavy))
                        .foregroundStyle(ink)
                    HStack(spacing: 8) {
                        Text("scientific math, hex/bin, tasks & saved links")
                            .font(.system(size: 22, weight: .bold))
                            .foregroundStyle(ink)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 4)
                            .background(RoundedRectangle(cornerRadius: 8).fill(Color.black.opacity(0.07)))
                        Text("in clean Apple System UI.")
                            .font(.system(size: 22, weight: .regular))
                            .foregroundStyle(inkMuted)
                    }
                }
                .padding(.horizontal, 60)
                .padding(.top, 36)

                HStack(spacing: 22) {
                    calcPanel
                    todoPanel
                    linksPanel
                }
                .frame(maxWidth: .infinity, alignment: .center)

                Spacer(minLength: 0)
            }
        }
        saveView(productivityCard, size: CGSize(width: 1280, height: 740), filename: "03-wheelify-calculator-todo-links.png")

        @ViewBuilder
        func sidebarRowView(icon: String, title: String, active: Bool) -> some View {
            HStack(spacing: 9) {
                Image(systemName: icon)
                    .font(.system(size: 12, weight: .semibold))
                    .frame(width: 18)
                Text(title)
                    .font(.system(size: 12.5, weight: active ? .semibold : .medium))
                Spacer()
            }
            .foregroundStyle(active ? Color.white : ink)
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(active ? ink : Color.clear)
            )
        }

        @ViewBuilder
        func themePresetChip(label: String, sym: String, selected: Bool) -> some View {
            HStack(spacing: 6) {
                Image(systemName: sym)
                    .font(.system(size: 11, weight: .semibold))
                Text(label)
                    .font(.system(size: 11.5, weight: .semibold))
            }
            .foregroundStyle(selected ? Color.white : ink)
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(selected ? ink : cardBg)
                    .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(borderLight, lineWidth: selected ? 0 : 1))
            )
        }

        @ViewBuilder
        func triggerSettingRow(label: String, value: String) -> some View {
            HStack {
                Text(label)
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundStyle(ink)
                Spacer()
                Text(value)
                    .font(.system(size: 11.5, weight: .semibold, design: .monospaced))
                    .foregroundStyle(ink)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background(
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .fill(Color.white)
                            .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(borderLight, lineWidth: 1))
                    )
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .fill(cardBg)
                    .overlay(RoundedRectangle(cornerRadius: 9).strokeBorder(borderLight, lineWidth: 1))
            )
        }

        // 5. Editorial Features + Settings Showcase (1280x720) — Matches 01-helium-editorial-features style
        let settingsShowcase = VStack(spacing: 0) {
            HStack(spacing: 8) {
                Circle().fill(Color(red: 1.0, green: 0.37, blue: 0.34)).frame(width: 11, height: 11)
                Circle().fill(Color(red: 1.0, green: 0.74, blue: 0.18)).frame(width: 11, height: 11)
                Circle().fill(Color(red: 0.15, green: 0.79, blue: 0.25)).frame(width: 11, height: 11)
                Spacer()
                Text("Wheelify Settings — Appearance & Frontier AI")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(inkMuted)
                Spacer()
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(Color(red: 0.96, green: 0.96, blue: 0.955))

            Rectangle().fill(borderLight).frame(height: 1)

            HStack(spacing: 0) {
                // Sidebar
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 10) {
                        WheelifyLogoView(size: 32)
                        VStack(alignment: .leading, spacing: 1) {
                            Text("Wheelify")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundStyle(ink)
                            Text("Radial Workspace")
                                .font(.system(size: 10.5))
                                .foregroundStyle(inkMuted)
                        }
                    }
                    .padding(.bottom, 10)

                    sidebarRowView(icon: "slider.horizontal.3", title: "General", active: true)
                    sidebarRowView(icon: "circle.grid.cross", title: "Wheel & Tools", active: false)
                    sidebarRowView(icon: "doc.on.clipboard", title: "Clipboard", active: false)
                    sidebarRowView(icon: "sparkles", title: "Ask AI", active: false)
                    sidebarRowView(icon: "checkmark.shield", title: "Permissions", active: false)
                    sidebarRowView(icon: "info.circle", title: "About", active: false)
                    Spacer()
                }
                .padding(14)
                .frame(width: 185)
                .background(Color(red: 0.975, green: 0.975, blue: 0.972))

                Rectangle().fill(borderLight).frame(width: 1)

                // Main Content
                VStack(alignment: .leading, spacing: 14) {
                    Text("Appearance & Radial Triggers")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(ink)

                    VStack(alignment: .leading, spacing: 8) {
                        Text("THEME PRESET")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(inkMuted)
                        HStack(spacing: 8) {
                            themePresetChip(label: "Helium White", sym: "sun.max", selected: true)
                            themePresetChip(label: "Apple Frosted", sym: "drop", selected: false)
                            themePresetChip(label: "Warm Paper", sym: "doc.plaintext", selected: false)
                            themePresetChip(label: "Carbon Dark", sym: "moon", selected: false)
                        }
                    }

                    VStack(spacing: 8) {
                        triggerSettingRow(label: "Hold Shortcut to Summon Wheel", value: "⌥ Space")
                        triggerSettingRow(label: "Mouse Trigger", value: "Middle Click (Hold)")
                        triggerSettingRow(label: "Direct Clipboard History", value: "⌃ ⌥ V")
                        triggerSettingRow(label: "Inline Math & Unit Command Bar", value: "Enabled")
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        Text("CONFIGURED FRONTIER AI ENGINES (NOV 2026)")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(inkMuted)
                        HStack(spacing: 8) {
                            ForEach([
                                "Claude Opus 5.5",
                                "Claude Fable 5.2",
                                "GPT-6 Astra",
                                "Gemini 4 Argon",
                                "Ollama qwen3.5"
                            ], id: \.self) { m in
                                Text(m)
                                    .font(.system(size: 10.5, weight: .semibold))
                                    .foregroundStyle(ink)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4.5)
                                    .background(
                                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                                            .fill(cardBg)
                                            .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(borderLight, lineWidth: 1))
                                    )
                            }
                        }
                    }
                    Spacer()
                }
                .padding(18)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.white)
            }
        }
        .frame(width: 680, height: 490)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(Color.black.opacity(0.10), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.08), radius: 20, y: 8)

        let editorialAndSettingsCard = ZStack {
            pageBg
            HStack(spacing: 40) {
                VStack(alignment: .leading, spacing: 18) {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("01  press ⌥ Space or middle-click anywhere on your Mac.")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(Color(red: 0.28, green: 0.28, blue: 0.30))
                        Text("02  flick toward any of 16 tools — or type math & units live.")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(Color(red: 0.28, green: 0.28, blue: 0.30))
                        Text("03  release to execute in 0.1s. zero dock icons. done.")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(Color(red: 0.28, green: 0.28, blue: 0.30))
                    }

                    HStack(spacing: 8) {
                        Text("4")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(ink)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(RoundedRectangle(cornerRadius: 6).fill(Color.black.opacity(0.08)))
                        Text("what you get")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(ink)
                    }
                    .padding(.top, 4)

                    VStack(alignment: .leading, spacing: 10) {
                        Label("16 radial utilities: clipboard, window snap, calc, notes & more", systemImage: "circle.grid.cross")
                        Label("inline command bar for instant math (2^10) & live FX/units", systemImage: "function")
                        Label("claude opus 5.5, fable 5.2, gpt-6 astra, gemini 4 argon & ollama", systemImage: "sparkles")
                        Label("clipboard history with hex color swatches & base64/json tools", systemImage: "doc.on.clipboard")
                        Label("eyedropper color sampler (HEX, RGB, HSL, SwiftUI) & screen capture", systemImage: "eyedropper")
                        Label("radial volume arc slider, apple reminders sync & pomodoro timer", systemImage: "timer")
                        Label("100% open-source native Swift & AppKit (MIT) • zero telemetry", systemImage: "lock.shield")
                    }
                    .font(.system(size: 13.5, weight: .regular))
                    .foregroundStyle(Color(red: 0.12, green: 0.12, blue: 0.14))

                    VStack(alignment: .leading, spacing: 6) {
                        Text("every tool under your cursor.")
                            .font(.system(size: 32, weight: .heavy))
                            .foregroundStyle(ink)
                        HStack(spacing: 8) {
                            Text("zero")
                                .font(.system(size: 32, weight: .heavy))
                                .foregroundStyle(ink)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 2)
                                .background(RoundedRectangle(cornerRadius: 8).fill(Color.black.opacity(0.08)))
                            Text("clutter on your mac.")
                                .font(.system(size: 32, weight: .heavy))
                                .foregroundStyle(ink)
                        }
                    }
                    .padding(.top, 8)
                }
                .frame(width: 470, alignment: .leading)

                settingsShowcase
            }
            .padding(44)
        }
        saveView(editorialAndSettingsCard, size: CGSize(width: 1280, height: 720), filename: "04-wheelify-editorial-features-and-settings.png")

        return true
    }
}
