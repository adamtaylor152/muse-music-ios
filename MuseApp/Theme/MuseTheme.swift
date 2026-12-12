import Foundation
import MuseCore
import SwiftUI

enum MuseTheme {
    // 3-tier cool obsidian surface ladder matching Muse 360
    static let background = Color(red: 5 / 255, green: 5 / 255, blue: 9 / 255)            // #050509
    static let surface = Color(red: 12 / 255, green: 12 / 255, blue: 20 / 255)           // #0C0C14
    static let surfaceElevated = Color(red: 19 / 255, green: 19 / 255, blue: 31 / 255)   // #13131F
    static let surfaceHighlight = Color(red: 27 / 255, green: 27 / 255, blue: 43 / 255)  // #1B1B2B

    // Tri-Media Lens brand spectrum
    static let brandCyan = Color(red: 100 / 255, green: 210 / 255, blue: 255 / 255)      // #64D2FF
    static let brandIndigo = Color(red: 125 / 255, green: 122 / 255, blue: 255 / 255)    // #7D7AFF
    static let brandViolet = Color(red: 191 / 255, green: 90 / 255, blue: 242 / 255)     // #BF5AF2
    static let brand = brandIndigo

    static let brandGradient = LinearGradient(
        colors: [brandCyan, brandIndigo, brandViolet],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let brandGradientHorizontal = LinearGradient(
        colors: [brandCyan, brandIndigo, brandViolet],
        startPoint: .leading,
        endPoint: .trailing
    )

    // Semantic status & audio badges
    static let hiResGold = Color(red: 255 / 255, green: 214 / 255, blue: 10 / 255)       // #FFD60A
    static let sweetFadeCyan = brandCyan
    static let connectedGreen = Color(red: 48 / 255, green: 209 / 255, blue: 88 / 255)   // #30D158
    static let primaryText = Color(red: 245 / 255, green: 245 / 255, blue: 247 / 255)    // #F5F5F7
    static let secondaryText = Color(red: 156 / 255, green: 156 / 255, blue: 168 / 255)  // #9C9CA8
    static let hairline = Color.white.opacity(0.10)
    static let hairlineStrong = Color.white.opacity(0.18)

    /// Deterministic rich ambient accent color derived from a track/album seed for OLED gradients.
    static func accentColor(for seed: String) -> Color {
        var hash: UInt64 = 5381
        for byte in seed.utf8 {
            hash = ((hash << 5) &+ hash) &+ UInt64(byte)
        }
        let palette: [Color] = [
            brandViolet,
            brandIndigo,
            brandCyan,
            Color(red: 168 / 255, green: 85 / 255, blue: 247 / 255),
            Color(red: 99 / 255, green: 102 / 255, blue: 241 / 255),
            Color(red: 56 / 255, green: 189 / 255, blue: 248 / 255),
            Color(red: 236 / 255, green: 72 / 255, blue: 153 / 255),
        ]
        return palette[Int(hash % UInt64(palette.count))]
    }

    static func formatClock(_ seconds: Double) -> String {
        guard seconds.isFinite, seconds >= 0 else { return "0:00" }
        let total = Int(seconds)
        return String(format: "%d:%02d", total / 60, total % 60)
    }
}

/// Official Muse 360 Tri-Media Lens mark (Cyan / Indigo / Violet arcs around a rounded play core).
struct MuseLogoMark: View {
    var size: CGFloat = 28
    var showTileBackground: Bool = false

    var body: some View {
        ZStack {
            if showTileBackground {
                RoundedRectangle(cornerRadius: size * 0.23, style: .continuous)
                    .fill(Color(red: 8 / 255, green: 8 / 255, blue: 14 / 255))
                    .overlay(
                        RoundedRectangle(cornerRadius: size * 0.23, style: .continuous)
                            .stroke(Color.white.opacity(0.14), lineWidth: max(1, size * 0.016))
                    )
            }

            Canvas { ctx, canvasSize in
                let s = min(canvasSize.width, canvasSize.height) / 96.0
                let center = CGPoint(x: 48 * s, y: 48 * s)

                // Subtle inner orbital ring
                let innerRect = CGRect(x: (48 - 22) * s, y: (48 - 22) * s, width: 44 * s, height: 44 * s)
                ctx.stroke(
                    Path(ellipseIn: innerRect),
                    with: .color(.white.opacity(0.14)),
                    lineWidth: max(1, 2.4 * s)
                )

                // 3 Tri-Media arcs (exact geometry matching apps/web/public/icon.svg)
                let arcs: [(Double, Double, Color)] = [
                    (atan2(25.08 - 48, 24.26 - 48), atan2(25.08 - 48, 71.74 - 48), MuseTheme.brandCyan),
                    (atan2(38.90 - 48, 79.72 - 48), atan2(80.02 - 48, 55.98 - 48), MuseTheme.brandIndigo),
                    (atan2(80.02 - 48, 40.02 - 48), atan2(38.90 - 48, 16.28 - 48), MuseTheme.brandViolet),
                ]

                let strokeStyle = StrokeStyle(lineWidth: max(1.6, 6.2 * s), lineCap: .round)
                for (startRad, endRad, color) in arcs {
                    var arcPath = Path()
                    arcPath.addArc(
                        center: center,
                        radius: 33 * s,
                        startAngle: .radians(startRad),
                        endAngle: .radians(endRad),
                        clockwise: false
                    )
                    ctx.stroke(arcPath, with: .color(color), style: strokeStyle)
                }

                // Rounded play triangle core
                var tri = Path()
                tri.move(to: CGPoint(x: 41.5 * s, y: 36.8 * s))
                tri.addCurve(
                    to: CGPoint(x: 45.4 * s, y: 34.7 * s),
                    control1: CGPoint(x: 41.5 * s, y: 34.8 * s),
                    control2: CGPoint(x: 43.7 * s, y: 33.6 * s)
                )
                tri.addLine(to: CGPoint(x: 62.6 * s, y: 45.9 * s))
                tri.addCurve(
                    to: CGPoint(x: 62.6 * s, y: 50.1 * s),
                    control1: CGPoint(x: 64.1 * s, y: 46.9 * s),
                    control2: CGPoint(x: 64.1 * s, y: 49.1 * s)
                )
                tri.addLine(to: CGPoint(x: 45.4 * s, y: 61.3 * s))
                tri.addCurve(
                    to: CGPoint(x: 41.5 * s, y: 59.2 * s),
                    control1: CGPoint(x: 43.7 * s, y: 62.4 * s),
                    control2: CGPoint(x: 41.5 * s, y: 61.2 * s)
                )
                tri.closeSubpath()
                ctx.fill(tri, with: .color(MuseTheme.primaryText))
            }
            .padding(showTileBackground ? size * 0.06 : 0)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

/// Branded horizontal lockup: Tri-Media Lens mark + "muse" + spectrum-tinted "music".
struct MuseBrandLockup: View {
    var iconSize: CGFloat = 28
    var titleSize: CGFloat = 22
    var showIcon: Bool = true

    var body: some View {
        HStack(spacing: 9) {
            if showIcon {
                MuseLogoMark(size: iconSize)
            }
            HStack(spacing: 5) {
                Text("muse")
                    .font(.system(size: titleSize, weight: .bold, design: .rounded))
                    .foregroundStyle(MuseTheme.primaryText)
                Text("music")
                    .font(.system(size: titleSize, weight: .semibold, design: .rounded))
                    .foregroundStyle(MuseTheme.brandGradientHorizontal)
            }
        }
    }
}

/// Ambient obsidian backdrop with a subtle top radial wash keyed to Muse's Music Violet/Indigo spectrum.
struct MuseAmbientBackdrop: View {
    var tint: Color = MuseTheme.brandViolet
    var secondaryTint: Color = MuseTheme.brandIndigo
    var intensity: Double = 0.22

    var body: some View {
        ZStack(alignment: .top) {
            MuseTheme.background
            RadialGradient(
                colors: [tint.opacity(intensity), secondaryTint.opacity(intensity * 0.45), .clear],
                center: .init(x: 0.22, y: 0.0),
                startRadius: 10,
                endRadius: 380
            )
            .frame(height: 420)
            .allowsHitTesting(false)
        }
        .ignoresSafeArea()
    }
}

struct MusePrimaryButtonStyle: ButtonStyle {
    var cornerRadius: CGFloat = 14

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(.white)
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(MuseTheme.brandGradient)
                    .overlay(
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .stroke(.white.opacity(0.22), lineWidth: 1)
                    )
            )
            .shadow(color: MuseTheme.brandIndigo.opacity(0.32), radius: 14, y: 6)
            .scaleEffect(configuration.isPressed ? 0.97 : 1.0)
            .opacity(configuration.isPressed ? 0.9 : 1.0)
            .animation(.spring(duration: 0.18), value: configuration.isPressed)
    }
}

struct MuseGlassButtonStyle: ButtonStyle {
    var cornerRadius: CGFloat = 14

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(MuseTheme.primaryText)
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(MuseTheme.surfaceElevated)
                    .overlay(
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .stroke(MuseTheme.hairlineStrong, lineWidth: 1)
                    )
            )
            .scaleEffect(configuration.isPressed ? 0.97 : 1.0)
            .opacity(configuration.isPressed ? 0.88 : 1.0)
            .animation(.spring(duration: 0.18), value: configuration.isPressed)
    }
}

struct ArtworkView: View {
    let urlString: String?
    let seed: String
    let size: CGFloat
    var cornerRadius: CGFloat = 10

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [MuseTheme.accentColor(for: seed).opacity(0.75), MuseTheme.surfaceElevated],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            Image(systemName: "music.note")
                .font(.system(size: size * 0.34, weight: .semibold))
                .foregroundStyle(.white.opacity(0.72))

            if let urlString, let url = URL(string: urlString) {
                AsyncImage(url: url) { phase in
                    if case .success(let image) = phase {
                        image
                            .resizable()
                            .scaledToFill()
                            .transition(.opacity)
                    }
                }
            }
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .stroke(.white.opacity(0.10), lineWidth: 0.75)
        )
    }
}

struct QualityBadgePill: View {
    let text: String
    var isHiRes: Bool = false
    var isLossless: Bool = false
    var isConnected: Bool = false

    private var tint: Color {
        if isHiRes { return MuseTheme.hiResGold }
        if isConnected { return MuseTheme.connectedGreen }
        if isLossless { return MuseTheme.brandCyan }
        return MuseTheme.secondaryText
    }

    var body: some View {
        Text(text)
            .font(.system(size: 10, weight: .bold, design: .rounded))
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .foregroundStyle(tint)
            .background(
                Capsule()
                    .fill(tint.opacity(0.14))
                    .overlay(Capsule().stroke(tint.opacity(0.28), lineWidth: 0.75))
            )
    }
}
