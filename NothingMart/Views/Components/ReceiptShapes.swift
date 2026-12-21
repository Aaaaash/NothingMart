import CoreImage
import CoreImage.CIFilterBuiltins
import SwiftUI
import UIKit

/// Receipt shape with flat top and crisp zig-zag serrated tear edge at the bottom.
public struct SerratedReceiptShape: Shape {
    public var toothWidth: CGFloat = 10
    public var toothHeight: CGFloat = 5

    public init(toothWidth: CGFloat = 10, toothHeight: CGFloat = 5) {
        self.toothWidth = toothWidth
        self.toothHeight = toothHeight
    }

    public func path(in rect: CGRect) -> Path {
        guard rect.width > 0, rect.height > 0 else { return Path() }
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - toothHeight))

        let count = max(1, Int(floor(rect.width / toothWidth)))
        let actualToothWidth = rect.width / CGFloat(count)

        var currentX = rect.maxX
        for _ in 0..<count {
            let midX = currentX - actualToothWidth / 2
            let nextX = currentX - actualToothWidth
            path.addLine(to: CGPoint(x: midX, y: rect.maxY))
            path.addLine(to: CGPoint(x: nextX, y: rect.maxY - toothHeight))
            currentX = nextX
        }

        path.closeSubpath()
        return path
    }
}

/// Sharp architectural ticket bar with semicircular side tear-notches (Direction A primary CTA).
public struct TicketNotchButtonShape: Shape {
    public var cornerRadius: CGFloat = 2
    public var notchRadius: CGFloat = 5.5

    public init(cornerRadius: CGFloat = 2, notchRadius: CGFloat = 5.5) {
        self.cornerRadius = cornerRadius
        self.notchRadius = notchRadius
    }

    public func path(in rect: CGRect) -> Path {
        guard rect.width > 0, rect.height > 0 else { return Path() }
        let r = min(cornerRadius, rect.height / 4)
        let nr = min(notchRadius, rect.height / 3)
        let midY = rect.midY

        var p = Path()
        p.move(to: CGPoint(x: rect.minX + r, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX - r, y: rect.minY))
        p.addQuadCurve(to: CGPoint(x: rect.maxX, y: rect.minY + r), control: CGPoint(x: rect.maxX, y: rect.minY))

        // Right edge with inward semicircle notch
        p.addLine(to: CGPoint(x: rect.maxX, y: midY - nr))
        p.addArc(
            center: CGPoint(x: rect.maxX, y: midY),
            radius: nr,
            startAngle: .degrees(-90),
            endAngle: .degrees(90),
            clockwise: true
        )
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - r))
        p.addQuadCurve(to: CGPoint(x: rect.maxX - r, y: rect.maxY), control: CGPoint(x: rect.maxX, y: rect.maxY))

        p.addLine(to: CGPoint(x: rect.minX + r, y: rect.maxY))
        p.addQuadCurve(to: CGPoint(x: rect.minX, y: rect.maxY - r), control: CGPoint(x: rect.minX, y: rect.maxY))

        // Left edge with inward semicircle notch
        p.addLine(to: CGPoint(x: rect.minX, y: midY + nr))
        p.addArc(
            center: CGPoint(x: rect.minX, y: midY),
            radius: nr,
            startAngle: .degrees(90),
            endAngle: .degrees(270),
            clockwise: true
        )
        p.addLine(to: CGPoint(x: rect.minX, y: rect.minY + r))
        p.addQuadCurve(to: CGPoint(x: rect.minX + r, y: rect.minY), control: CGPoint(x: rect.minX, y: rect.minY))

        p.closeSubpath()
        return p
    }
}

public struct DashedRule: View {
    public let color: Color

    public init(color: Color = NothingTokens.hairline) {
        self.color = color
    }

    public var body: some View {
        Line()
            .stroke(style: StrokeStyle(lineWidth: 1, dash: [4, 3]))
            .foregroundStyle(color)
            .frame(height: 1)
    }

    private struct Line: Shape {
        func path(in rect: CGRect) -> Path {
            var p = Path()
            p.move(to: CGPoint(x: rect.minX, y: rect.midY))
            p.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
            return p
        }
    }
}

/// Real scannable Code 128 barcode encoding a deadpan ASCII easter egg (deterministic per receipt number).
public enum BarcodeEasterEgg {
    public static let payloads: [String] = [
        "YOU ACTUALLY SCANNED THIS",
        "STILL NOTHING $0.00",
        "NOTHING HAPPENED TODAY",
        "0 DONE / $0.00 PAID",
        "NICE TRY STILL NOTHING"
    ]

    public static func payload(for seed: String) -> String {
        var hash: UInt64 = 5381
        for byte in seed.utf8 {
            hash = ((hash << 5) &+ hash) &+ UInt64(byte)
        }
        return payloads[Int(hash % UInt64(payloads.count))]
    }

    public static func generateCGImage(payload: String, ink: UIColor, background: UIColor = .clear) -> CGImage? {
        guard let data = payload.data(using: .ascii) else { return nil }
        let generator = CIFilter.code128BarcodeGenerator()
        generator.message = data
        generator.quietSpace = 10
        generator.barcodeHeight = 44

        guard let rawOutput = generator.outputImage else { return nil }

        let colorFilter = CIFilter.falseColor()
        colorFilter.inputImage = rawOutput
        colorFilter.color0 = CIColor(color: ink)
        colorFilter.color1 = CIColor(color: background)

        guard let colored = colorFilter.outputImage else { return nil }
        // Scale 3x cleanly in integer pixels so bars stay razor-sharp for scanners and ImageRenderer export.
        let scaled = colored.transformed(by: CGAffineTransform(scaleX: 3, y: 3))
        let context = CIContext(options: [.useSoftwareRenderer: false])
        return context.createCGImage(scaled, from: scaled.extent)
    }
}

public struct DecorativeBarcodeView: View {
    public let seed: String
    public let inkColor: Color
    public var height: CGFloat = 38

    public init(seed: String, inkColor: Color, height: CGFloat = 38) {
        self.seed = seed
        self.inkColor = inkColor
        self.height = height
    }

    public var body: some View {
        let payload = BarcodeEasterEgg.payload(for: seed)
        if let cgImage = BarcodeEasterEgg.generateCGImage(payload: payload, ink: UIColor(inkColor)) {
            Image(decorative: cgImage, scale: 3.0)
                .interpolation(.none)
                .resizable()
                .scaledToFit()
                .frame(maxWidth: .infinity)
                .frame(height: height)
                .accessibilityLabel("Barcode")
        } else {
            Rectangle()
                .fill(inkColor.opacity(0.2))
                .frame(height: height)
        }
    }
}

/// Razor-thin recessed metal printer slit (replaces thick cartoonish slot).
public struct PrinterSlotView: View {
    public let isDarkBackdrop: Bool

    public var body: some View {
        VStack(spacing: 0) {
            Rectangle()
                .fill(isDarkBackdrop ? Color.white.opacity(0.14) : Color.black.opacity(0.14))
                .frame(height: 1)
            Rectangle()
                .fill(isDarkBackdrop ? Color.black : Color(hex: 0x1A1713))
                .frame(height: 4)
            Rectangle()
                .fill(
                    LinearGradient(
                        colors: [Color.black.opacity(isDarkBackdrop ? 0.45 : 0.16), Color.clear],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .frame(height: 6)
        }
    }
}

/// Sharp square architectural checkbox toggle (zero generic iOS oval toggle).
public struct SquareCheckboxToggle: View {
    @Binding public var isOn: Bool
    public let onLabel: String
    public let offLabel: String

    public init(isOn: Binding<Bool>, onLabel: String = "ON", offLabel: String = "OFF") {
        self._isOn = isOn
        self.onLabel = onLabel
        self.offLabel = offLabel
    }

    public var body: some View {
        Button {
            withAnimation(.easeInOut(duration: 0.12)) {
                isOn.toggle()
            }
        } label: {
            HStack(spacing: 8) {
                Text(isOn ? onLabel : offLabel)
                    .font(NothingTokens.mono(11.5, weight: .semibold))
                    .foregroundStyle(isOn ? NothingTokens.ink : NothingTokens.inkSecondary)

                ZStack {
                    Rectangle()
                        .fill(isOn ? NothingTokens.ink : Color.clear)
                        .frame(width: 18, height: 18)
                        .overlay(
                            Rectangle()
                                .stroke(NothingTokens.ink, lineWidth: 1.2)
                        )
                    if isOn {
                        Rectangle()
                            .fill(NothingTokens.canvasBg)
                            .frame(width: 6, height: 6)
                    }
                }
            }
            .contentShape(Rectangle())
            .frame(minHeight: 44)
        }
        .buttonStyle(.plain)
        .accessibilityValue(isOn ? onLabel : offLabel)
    }
}

/// Crisp vector dot-leader line for Swiss index rows (zero text-truncation ellipsis artifacts).
public struct DotLeader: View {
    public var color: Color = NothingTokens.inkSecondary.opacity(0.55)

    public init(color: Color = NothingTokens.inkSecondary.opacity(0.55)) {
        self.color = color
    }

    public var body: some View {
        BaselineLine()
            .stroke(
                color,
                style: StrokeStyle(lineWidth: 1.3, lineCap: .round, dash: [0.2, 5.5])
            )
            .frame(height: 14)
    }

    private struct BaselineLine: Shape {
        func path(in rect: CGRect) -> Path {
            var p = Path()
            let y = rect.maxY - 3
            p.move(to: CGPoint(x: rect.minX + 2, y: y))
            p.addLine(to: CGPoint(x: rect.maxX - 2, y: y))
            return p
        }
    }
}
