import SwiftUI
import AppKit

struct CharacterView: View {
    @Binding var animationState: AnimationState
    var celebrationMode: Bool

    @State private var bounceOffset: CGFloat = 0
    @State private var rotation: Double = 0
    @State private var scale: CGFloat = 1.0

    var body: some View {
        ZStack {
            // Background gradient
            LinearGradient(
                colors: celebrationMode
                    ? [Color.smolYellow.opacity(0.3), Color.smolCream]
                    : [Color.smolBeige, Color.smolCream],
                startPoint: .top,
                endPoint: .bottom
            )

            // Plushie character
            PlushieView(
                animationState: animationState,
                celebrationMode: celebrationMode
            )

            // Thinking sparkles
            if animationState == .thinking && !celebrationMode {
                ThinkingSparkles()
            }

            // Celebration effects
            if celebrationMode {
                CelebrationSparkles()
            }
        }
    }
}

struct PlushieView: View {
    let animationState: AnimationState
    let celebrationMode: Bool

    @State private var animationPhase: Double = 0

    var body: some View {
        TimelineView(.animation) { timeline in
            let time = timeline.date.timeIntervalSinceReferenceDate

            plushieImage
                .offset(y: calculateBounce(time: time))
                .rotationEffect(.degrees(calculateRotation(time: time)))
                .scaleEffect(calculateScale(time: time))
        }
    }

    var plushieImage: some View {
        Group {
            if let image = loadImage() {
                Image(nsImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(height: 160)
            } else {
                // Fallback to emoji
                Text("🧡")
                    .font(.system(size: 80))
            }
        }
    }

    func loadImage() -> NSImage? {
        // Try to load from Resources folder
        let resourcePath = "/Users/johnpatten/Downloads/SmolClaudeMac/Resources/face_pic.png"
        if let image = NSImage(contentsOfFile: resourcePath) {
            return image
        }

        // Try bundle
        if let bundlePath = Bundle.main.path(forResource: "face_pic", ofType: "png"),
           let image = NSImage(contentsOfFile: bundlePath) {
            return image
        }

        return nil
    }

    func calculateBounce(time: TimeInterval) -> CGFloat {
        if celebrationMode {
            return CGFloat(abs(sin(time * 8))) * -30
        }

        switch animationState {
        case .idle:
            return CGFloat(sin(time * 1.5)) * 3
        case .thinking:
            return CGFloat(sin(time * 4)) * 8
        case .speaking:
            return CGFloat(sin(time * 6)) * 10 + CGFloat(sin(time * 12)) * 3
        }
    }

    func calculateRotation(time: TimeInterval) -> Double {
        if celebrationMode {
            return sin(time * 6) * 15
        }

        switch animationState {
        case .idle:
            return sin(time * 0.5) * 2
        case .thinking:
            return sin(time * 1) * 5
        case .speaking:
            return sin(time * 4) * 8
        }
    }

    func calculateScale(time: TimeInterval) -> CGFloat {
        if celebrationMode {
            return 1.0 + CGFloat(abs(sin(time * 6))) * 0.1
        }

        switch animationState {
        case .idle:
            return 1.0 + CGFloat(sin(time * 2)) * 0.02
        case .thinking:
            return 1.0 + CGFloat(sin(time * 3)) * 0.03
        case .speaking:
            return 1.0 + CGFloat(abs(sin(time * 8))) * 0.05
        }
    }
}

struct ThinkingSparkles: View {
    @State private var animate = false

    var body: some View {
        GeometryReader { geometry in
            ForEach(0..<4, id: \.self) { index in
                Circle()
                    .fill(Color.smolYellow)
                    .frame(width: 8, height: 8)
                    .position(
                        x: geometry.size.width * (0.25 + CGFloat(index) * 0.15),
                        y: geometry.size.height * (animate ? 0.25 : 0.35)
                    )
                    .opacity(0.6)
            }
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 1.5).repeatForever(autoreverses: true)) {
                animate = true
            }
        }
    }
}

struct CelebrationSparkles: View {
    let emojis = ["🎉", "⭐", "✨", "🎊"]
    @State private var animate = false

    var body: some View {
        GeometryReader { geometry in
            ForEach(0..<8, id: \.self) { index in
                Text(emojis[index % emojis.count])
                    .font(.system(size: 20))
                    .position(
                        x: geometry.size.width * (0.1 + CGFloat(index) * 0.1),
                        y: geometry.size.height * (animate ? 0.1 : 0.3)
                    )
            }
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 0.8).repeatForever(autoreverses: true)) {
                animate = true
            }
        }
    }
}

#Preview {
    CharacterView(animationState: .constant(.idle), celebrationMode: false)
        .frame(width: 380, height: 200)
}
