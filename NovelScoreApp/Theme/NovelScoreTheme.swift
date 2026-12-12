import SwiftUI
import UIKit

enum NovelScorePalette {
    static func adaptive(light: UInt32, dark: UInt32) -> Color {
        Color(uiColor: UIColor { traits in
            let hex = traits.userInterfaceStyle == .dark ? dark : light
            return UIColor(
                red: CGFloat((hex >> 16) & 0xFF) / 255.0,
                green: CGFloat((hex >> 8) & 0xFF) / 255.0,
                blue: CGFloat(hex & 0xFF) / 255.0,
                alpha: 1.0
            )
        })
    }

    // Brand Accents
    static let brandBlue = adaptive(light: 0x1A73E8, dark: 0x8AB4F8)
    static let brandDeepBlue = adaptive(light: 0x1557B0, dark: 0x669DF6)
    static let brandSky = adaptive(light: 0xD2E3FC, dark: 0x39557E)
    static let brandAmber = adaptive(light: 0xF9AB00, dark: 0xFDD663)
    static let brandGreen = adaptive(light: 0x34A853, dark: 0x81C995)

    // Tonal Containers
    static let blueContainer = adaptive(light: 0xE8F0FE, dark: 0x1B2D48)
    static let onBlueContainer = adaptive(light: 0x1967D2, dark: 0xD2E3FC)

    static let amberContainer = adaptive(light: 0xFEF7E0, dark: 0x3B2E12)
    static let onAmberContainer = adaptive(light: 0xB06000, dark: 0xFDE293)

    static let greenContainer = adaptive(light: 0xE6F4EA, dark: 0x163622)
    static let onGreenContainer = adaptive(light: 0x137333, dark: 0xA8DAB5)

    // Surfaces & Ink
    static let surfaceBackground = adaptive(light: 0xFAF8F3, dark: 0x131417)
    static let surfaceCard = adaptive(light: 0xFFFFFF, dark: 0x1E2025)
    static let surfaceSubtle = adaptive(light: 0xF1F3F4, dark: 0x282A30)
    static let surfaceBorder = adaptive(light: 0xE8EAED, dark: 0x2F323A)

    static let inkPrimary = adaptive(light: 0x202124, dark: 0xE8EAED)
    static let inkSecondary = adaptive(light: 0x5F6368, dark: 0x9AA0A6)
}

struct BookmarkWaveformMark: View {
    var size: CGFloat = 64

    private let bookmarkBlue = Color(red: 0.102, green: 0.451, blue: 0.910)
    private let spineBlue = Color(red: 0.082, green: 0.341, blue: 0.690)
    private let skyBar = Color(red: 0.824, green: 0.890, blue: 0.988)
    private let amberBar = Color(red: 0.976, green: 0.671, blue: 0.0)

    var body: some View {
        let s = size / 100.0
        ZStack {
            BookmarkShape()
                .fill(bookmarkBlue)
                .overlay(alignment: .leading) {
                    Rectangle()
                        .fill(spineBlue)
                        .frame(width: 11 * s)
                }
                .clipShape(BookmarkShape())

            HStack(spacing: 3.4 * s) {
                Capsule().fill(skyBar).frame(width: 5.5 * s, height: 18 * s)
                Capsule().fill(Color.white).frame(width: 5.5 * s, height: 32 * s)
                Capsule().fill(amberBar).frame(width: 5.5 * s, height: 44 * s)
                Capsule().fill(Color.white).frame(width: 5.5 * s, height: 30 * s)
                Capsule().fill(skyBar).frame(width: 5.5 * s, height: 17 * s)
            }
            .offset(x: 3.5 * s, y: -5 * s)
        }
        .frame(width: size * 0.78, height: size)
    }
}

private struct BookmarkShape: Shape {
    func path(in rect: CGRect) -> Path {
        let r = min(rect.width, rect.height) * 0.16
        let notchDepth = rect.height * 0.20
        var path = Path()
        path.move(to: CGPoint(x: rect.minX + r, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX - r, y: rect.minY))
        path.addQuadCurve(
            to: CGPoint(x: rect.maxX, y: rect.minY + r),
            control: CGPoint(x: rect.maxX, y: rect.minY)
        )
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - 2))
        path.addQuadCurve(
            to: CGPoint(x: rect.maxX - 4, y: rect.maxY - 1),
            control: CGPoint(x: rect.maxX, y: rect.maxY)
        )
        path.addLine(to: CGPoint(x: rect.midX, y: rect.maxY - notchDepth))
        path.addLine(to: CGPoint(x: rect.minX + 4, y: rect.maxY - 1))
        path.addQuadCurve(
            to: CGPoint(x: rect.minX, y: rect.maxY - 2),
            control: CGPoint(x: rect.minX, y: rect.maxY)
        )
        path.addLine(to: CGPoint(x: rect.minX, y: rect.minY + r))
        path.addQuadCurve(
            to: CGPoint(x: rect.minX + r, y: rect.minY),
            control: CGPoint(x: rect.minX, y: rect.minY)
        )
        path.closeSubpath()
        return path
    }
}

struct MaterialTonalPill: View {
    let title: String
    var systemImage: String? = nil
    var dotColor: Color? = nil
    var backgroundColor: Color = NovelScorePalette.blueContainer
    var foregroundColor: Color = NovelScorePalette.onBlueContainer

    var body: some View {
        HStack(spacing: 6) {
            if let dotColor {
                Circle()
                    .fill(dotColor)
                    .frame(width: 7, height: 7)
            } else if let systemImage {
                Image(systemName: systemImage)
                    .font(.caption2.weight(.semibold))
            }
            Text(title)
                .font(.caption.weight(.semibold))
                .lineLimit(1)
        }
        .foregroundStyle(foregroundColor)
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(backgroundColor, in: Capsule())
    }
}

struct MaterialWaveformBars: View {
    var isAnimating: Bool = false
    var barCount: Int = 5

    private let heights: [CGFloat] = [8, 14, 19, 13, 9]
    private let idleHeights: [CGFloat] = [7, 11, 15, 11, 7]

    var body: some View {
        HStack(spacing: 2.5) {
            ForEach(0..<min(barCount, heights.count), id: \.self) { index in
                Capsule()
                    .fill(index == 2 ? NovelScorePalette.brandAmber : NovelScorePalette.brandBlue)
                    .frame(
                        width: 3,
                        height: isAnimating ? heights[index] : idleHeights[index]
                    )
            }
        }
        .animation(.easeInOut(duration: 0.45), value: isAnimating)
    }
}
