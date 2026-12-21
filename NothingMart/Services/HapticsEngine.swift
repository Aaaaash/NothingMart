import CoreHaptics
import UIKit
import os

@MainActor
public final class HapticsEngine {
    public static let shared = HapticsEngine()

    private let logger = Logger(subsystem: "com.nothingmart.app", category: "Haptics")
    private var engine: CHHapticEngine?

    private init() {
        prepareEngineIfSupported()
    }

    private func prepareEngineIfSupported() {
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else { return }
        do {
            let hapticEngine = try CHHapticEngine()
            hapticEngine.playsHapticsOnly = true
            hapticEngine.resetHandler = { [weak self] in
                Task { @MainActor in
                    try? self?.engine?.start()
                }
            }
            try hapticEngine.start()
            self.engine = hapticEngine
        } catch {
            logger.debug("CoreHaptics unavailable: \(error.localizedDescription, privacy: .public)")
        }
    }

    public func cardStamp(enabled: Bool) {
        guard enabled else { return }
        let impact = UIImpactFeedbackGenerator(style: .light)
        impact.prepare()
        impact.impactOccurred(intensity: 0.72)
    }

    public func buttonTap(enabled: Bool) {
        guard enabled else { return }
        let selection = UISelectionFeedbackGenerator()
        selection.selectionChanged()
    }

    /// Simulates a 0.55s subtle thermal printer paper-feed ratchet.
    public func thermalPaperFeed(enabled: Bool) {
        guard enabled else { return }
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics, let engine else {
            let impact = UIImpactFeedbackGenerator(style: .soft)
            impact.impactOccurred()
            return
        }

        do {
            try engine.start()
            var events: [CHHapticEvent] = []
            // 9 crisp micro-ticks spaced 55ms apart + a clean tear-stop pulse
            for step in 0..<9 {
                let t = TimeInterval(step) * 0.055
                let intensity = CHHapticEventParameter(parameterID: .hapticIntensity, value: Float(0.32 + Double(step % 2) * 0.08))
                let sharpness = CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.78)
                events.append(
                    CHHapticEvent(
                        eventType: .hapticTransient,
                        parameters: [intensity, sharpness],
                        relativeTime: t
                    )
                )
            }
            events.append(
                CHHapticEvent(
                    eventType: .hapticTransient,
                    parameters: [
                        CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.62),
                        CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.52)
                    ],
                    relativeTime: 0.54
                )
            )
            let pattern = try CHHapticPattern(events: events, parameters: [])
            let player = try engine.makePlayer(with: pattern)
            try player.start(atTime: CHHapticTimeImmediate)
        } catch {
            let fallback = UIImpactFeedbackGenerator(style: .medium)
            fallback.impactOccurred(intensity: 0.6)
        }
    }
}
