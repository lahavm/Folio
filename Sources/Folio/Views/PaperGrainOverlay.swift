import SwiftUI

/// Animated analog paper grain overlay inspired by minimal-notebook (Trace).
struct PaperGrainOverlay: View {
    let intensity: Double // 0...100

    var body: some View {
        if intensity > 0 {
            TimelineView(.animation(minimumInterval: 1.0 / 10.0, paused: false)) { timeline in
                Canvas(rendersAsynchronously: true) { context, size in
                    let opacity = (intensity / 100.0) * 0.08
                    let frameTick = UInt64(timeline.date.timeIntervalSinceReferenceDate * 10)
                    var seed: UInt64 = 0x5DEECE66D ^ (frameTick &* 0x9E3779B97F4A7C15)
                    let step: CGFloat = 4
                    var y: CGFloat = 0
                    while y < size.height {
                        var x: CGFloat = 0
                        while x < size.width {
                            seed = seed &* 6364136223846793005 &+ 1442695040888963407
                            let val = Double((seed >> 33) & 0xFF) / 255.0
                            if val > 0.65 {
                                let rect = CGRect(x: x, y: y, width: 1.5, height: 1.5)
                                context.fill(
                                    Path(rect),
                                    with: .color(Color.primary.opacity(opacity * val))
                                )
                            }
                            x += step
                        }
                        y += step
                    }
                }
            }
            .allowsHitTesting(false)
            .ignoresSafeArea()
        }
    }
}
