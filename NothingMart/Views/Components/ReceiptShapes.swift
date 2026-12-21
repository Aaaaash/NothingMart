import SwiftUI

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

/// Perforated ticket border used on the Pro Pass card in Settings (strictly monochrome).
public struct PerforatedTicketShape: Shape {
    public var toothWidth: CGFloat = 10
    public var toothDepth: CGFloat = 3

    public func path(in rect: CGRect) -> Path {
        guard rect.width > 0, rect.height > 0 else { return Path() }
        var path = Path()
        let topCount = max(2, Int(floor(rect.width / toothWidth)))
        let stepX = rect.width / CGFloat(topCount)

        path.move(to: CGPoint(x: rect.minX, y: rect.minY + toothDepth))
        for i in 0..<topCount {
            let x1 = rect.minX + CGFloat(i) * stepX + stepX / 2
            let x2 = rect.minX + CGFloat(i + 1) * stepX
            path.addLine(to: CGPoint(x: x1, y: rect.minY))
            path.addLine(to: CGPoint(x: x2, y: rect.minY + toothDepth))
        }

        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - toothDepth))

        for i in stride(from: topCount - 1, through: 0, by: -1) {
            let x1 = rect.minX + CGFloat(i) * stepX + stepX / 2
            let x2 = rect.minX + CGFloat(i) * stepX
            path.addLine(to: CGPoint(x: x1, y: rect.maxY))
            path.addLine(to: CGPoint(x: x2, y: rect.maxY - toothDepth))
        }

        path.closeSubpath()
        return path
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

/// Purely decorative monochrome barcode seeded deterministically from the receipt number (scannable data: none).
public struct DecorativeBarcodeView: View {
    public let seed: String
    public let inkColor: Color
    public var height: CGFloat = 34

    private var barPattern: [CGFloat] {
        var value: UInt64 = 5381
        for byte in seed.utf8 {
            value = ((value << 5) &+ value) &+ UInt64(byte)
        }
        var bars: [CGFloat] = []
        for idx in 0..<44 {
            let mixed = (value >> (idx % 24)) ^ UInt64(idx &* 31)
            let width: CGFloat
            switch mixed % 4 {
            case 0: width = 1.2
            case 1: width = 2.4
            case 2: width = 3.2
            default: width = 1.6
            }
            bars.append(width)
        }
        return bars
    }

    public var body: some View {
        HStack(spacing: 1.8) {
            ForEach(Array(barPattern.enumerated()), id: \.offset) { idx, width in
                Rectangle()
                    .fill(inkColor.opacity(idx % 5 == 0 ? 0.92 : 0.85))
                    .frame(width: width, height: height)
            }
        }
        .accessibilityHidden(true)
    }
}

/// Recessed dark thermal printer slot at top of the Receipt screen.
public struct PrinterSlotView: View {
    public let isDarkBackdrop: Bool

    public var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .fill(isDarkBackdrop ? Color(hex: 0x0B0B0A) : NothingTokens.slotDark)
                .frame(height: 16)
                .overlay(
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .stroke(isDarkBackdrop ? Color.white.opacity(0.12) : NothingTokens.slotRim.opacity(0.6), lineWidth: 1)
                )
            Rectangle()
                .fill(Color.black.opacity(0.65))
                .frame(height: 4)
                .padding(.horizontal, 8)
        }
    }
}

/// Monochrome charcoal toggle matching the editorial paper aesthetic (zero bright green).
public struct InkToggleStyle: ToggleStyle {
    public func makeBody(configuration: Configuration) -> some View {
        HStack {
            configuration.label
            Spacer()
            Button {
                withAnimation(.easeInOut(duration: 0.16)) {
                    configuration.isOn.toggle()
                }
            } label: {
                ZStack(alignment: configuration.isOn ? .trailing : .leading) {
                    Capsule()
                        .fill(configuration.isOn ? NothingTokens.ink : NothingTokens.hairline.opacity(0.75))
                        .frame(width: 46, height: 26)
                    Circle()
                        .fill(NothingTokens.paper)
                        .frame(width: 20, height: 20)
                        .padding(3)
                        .shadow(color: Color.black.opacity(0.12), radius: 1, y: 1)
                }
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Toggle")
            .accessibilityValue(configuration.isOn ? "On" : "Off")
        }
    }
}
