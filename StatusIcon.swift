import AppKit

/// Both the status item and its menu legend draw the same live state.
struct StatusIcon: Equatable {
    enum Mark: CaseIterable {
        case shield, cup, dot

        var help: String {
            switch self {
            case .shield: return "菜单栏左侧的闪电盾。手动模式下，实心表示已开启自动断开 VPN。"
            case .cup: return "菜单栏右侧的咖啡杯。杯子冒热气时，Mac 正在保持运行。"
            case .dot: return "盾和杯之间出现白点，表示 Codex 自动模式已开启。"
            }
        }
    }

    let disconnect: Bool
    let keepAwake: Bool
    var automatic: Bool = false

    func isActive(_ mark: Mark) -> Bool {
        switch mark {
        case .shield: return disconnect
        case .cup: return keepAwake
        case .dot: return automatic
        }
    }

    func image(description: String, highlighting mark: Mark? = nil) -> NSImage {
        let image = NSImage(size: NSSize(width: 48, height: 24), flipped: true) { bounds in
            let capsule = NSBezierPath(roundedRect: bounds, xRadius: 12, yRadius: 12)
            let dark = NSAppearance.currentDrawing().bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
            if let mark {
                if isActive(mark) {
                    NSColor.systemBlue.withAlphaComponent(dark ? 0.24 : 0.13).setFill()
                } else {
                    NSColor.labelColor.withAlphaComponent(dark ? 0.1 : 0.06).setFill()
                }
                capsule.fill()
                // When both are blue, keep the two manual rows distinguishable.
                if disconnect && keepAwake && mark != .dot {
                    let x: CGFloat = mark == .shield ? 4 : 26
                    NSColor.systemBlue.withAlphaComponent(dark ? 0.16 : 0.13).setFill()
                    NSBezierPath(ovalIn: NSRect(x: x, y: 3, width: 18, height: 18)).fill()
                }
            } else {
                // The menu bar keeps its original white marks on a dark capsule.
                NSColor(white: 0.08, alpha: 0.78).setFill()
                capsule.fill()
                NSColor.white.withAlphaComponent(0.12).setStroke()
                capsule.lineWidth = 0.5
                capsule.stroke()
            }

            // The row controls the background. Each glyph shows its own state in every row.
            func color(for glyph: Mark) -> NSColor {
                guard let mark else { return .white }
                if isActive(glyph) {
                    return dark ? NSColor(srgbRed: 0.32, green: 0.75, blue: 1, alpha: 1)
                                : NSColor(srgbRed: 0, green: 0.4, blue: 0.87, alpha: 1)
                }
                return mark == glyph ? NSColor(white: dark ? 0.8 : 0.36, alpha: 1)
                                     : NSColor.labelColor.withAlphaComponent(0.2)
            }
            color(for: .shield).set()
            drawShield()
            color(for: .cup).set()
            drawCup()
            color(for: .dot).set()
            if mark == .dot {
                // Show where the dot will appear even when automatic mode is off.
                let dot = NSBezierPath(ovalIn: NSRect(x: 21.5, y: 9.5, width: 5, height: 5))
                dot.lineWidth = 1.2
                if automatic { dot.fill() } else { dot.stroke() }
            } else if automatic {
                NSBezierPath(ovalIn: NSRect(x: 22.5, y: 10.5, width: 3, height: 3)).fill()
            }
            return true
        }
        if mark != nil { image.cacheMode = .never }
        image.isTemplate = false
        image.accessibilityDescription = description
        return image
    }

    private func drawShield() {
        let outline = NSBezierPath()
        outline.move(to: .init(x: 13, y: 5.75))
        outline.curve(to: .init(x: 17.4, y: 7), controlPoint1: .init(x: 13.8, y: 5.75), controlPoint2: .init(x: 16.2, y: 6.54))
        outline.curve(to: .init(x: 18.25, y: 8.3), controlPoint1: .init(x: 18, y: 7.23), controlPoint2: .init(x: 18.25, y: 7.55))
        outline.line(to: .init(x: 18.25, y: 11.2))
        outline.curve(to: .init(x: 13.72, y: 17.74), controlPoint1: .init(x: 18.25, y: 14.34), controlPoint2: .init(x: 16.33, y: 16.45))
        outline.curve(to: .init(x: 12.28, y: 17.74), controlPoint1: .init(x: 13.16, y: 18.02), controlPoint2: .init(x: 12.84, y: 18.02))
        outline.curve(to: .init(x: 7.75, y: 11.2), controlPoint1: .init(x: 9.67, y: 16.45), controlPoint2: .init(x: 7.75, y: 14.34))
        outline.line(to: .init(x: 7.75, y: 8.3))
        outline.curve(to: .init(x: 8.6, y: 7), controlPoint1: .init(x: 7.75, y: 7.55), controlPoint2: .init(x: 8, y: 7.23))
        outline.curve(to: .init(x: 13, y: 5.75), controlPoint1: .init(x: 9.8, y: 6.54), controlPoint2: .init(x: 12.2, y: 5.75))
        outline.close()
        outline.lineWidth = 1.2
        outline.stroke()

        let bolt = NSBezierPath()
        bolt.move(to: .init(x: 14.2, y: 8.1))
        bolt.line(to: .init(x: 10.55, y: 11.9))
        bolt.curve(to: .init(x: 10.8, y: 12.53), controlPoint1: .init(x: 10.3, y: 12.15), controlPoint2: .init(x: 10.45, y: 12.53))
        bolt.line(to: .init(x: 12.57, y: 12.53))
        bolt.line(to: .init(x: 11.7, y: 15))
        bolt.curve(to: .init(x: 12.2, y: 15.28), controlPoint1: .init(x: 11.57, y: 15.38), controlPoint2: .init(x: 11.95, y: 15.55))
        bolt.line(to: .init(x: 15.7, y: 11.42))
        bolt.curve(to: .init(x: 15.45, y: 10.79), controlPoint1: .init(x: 15.95, y: 11.13), controlPoint2: .init(x: 15.8, y: 10.79))
        bolt.line(to: .init(x: 13.62, y: 10.79))
        bolt.line(to: .init(x: 14.65, y: 8.4))
        bolt.curve(to: .init(x: 14.2, y: 8.1), controlPoint1: .init(x: 14.8, y: 8.02), controlPoint2: .init(x: 14.45, y: 7.84))
        bolt.close()
        if disconnect {
            outline.append(bolt)
            outline.windingRule = .evenOdd
            outline.fill()
        } else {
            bolt.fill()
        }
    }

    private func drawCup() {
        let top: CGFloat = keepAwake ? 10.5 : 7.5
        let cup = NSBezierPath()
        cup.move(to: .init(x: 29.5, y: top))
        cup.line(to: .init(x: 38.5, y: top))
        cup.line(to: .init(x: 38.5, y: top + 3))
        cup.curve(to: .init(x: 35, y: top + 6.5), controlPoint1: .init(x: 38.5, y: top + 5.1), controlPoint2: .init(x: 37.15, y: top + 6.5))
        cup.line(to: .init(x: 33, y: top + 6.5))
        cup.curve(to: .init(x: 29.5, y: top + 3), controlPoint1: .init(x: 30.85, y: top + 6.5), controlPoint2: .init(x: 29.5, y: top + 5.1))
        cup.close()
        cup.lineJoinStyle = .round
        cup.lineWidth = 1.2
        cup.stroke()
        let handle = NSBezierPath()
        handle.move(to: .init(x: 38.5, y: top + 0.3))
        handle.line(to: .init(x: 39.5, y: top + 0.3))
        handle.curve(to: .init(x: 38.4, y: top + 4.3), controlPoint1: .init(x: 42.6, y: top + 0.3), controlPoint2: .init(x: 42, y: top + 4.3))
        handle.lineWidth = cup.lineWidth
        handle.lineCapStyle = .round
        handle.stroke()
        if keepAwake {
            cup.fill()
            for x: CGFloat in [32.25, 35.75] {
                let steam = NSBezierPath()
                steam.move(to: .init(x: x - 0.25, y: 5.75))
                steam.curve(to: .init(x: x + 0.25, y: 8.3), controlPoint1: .init(x: x - 1, y: 6.74), controlPoint2: .init(x: x + 1, y: 7.31))
                steam.lineWidth = 1.1
                steam.lineCapStyle = .round
                steam.stroke()
            }
        } else {
            let saucer = NSRect(x: 28.5, y: 16, width: 11, height: 1.1)
            NSBezierPath(roundedRect: saucer, xRadius: 0.55, yRadius: 0.55).fill()
        }
    }
}
