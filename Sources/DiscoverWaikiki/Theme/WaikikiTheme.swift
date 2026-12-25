import SwiftUI

enum WaikikiTheme {
    static let abyss = Color(red: 0.025, green: 0.070, blue: 0.145)
    static let navy = Color(red: 0.055, green: 0.125, blue: 0.215)
    static let navyElevated = Color(red: 0.085, green: 0.175, blue: 0.285)
    static let teal = Color(red: 0.165, green: 0.549, blue: 0.514)
    static let tealLight = Color(red: 0.125, green: 0.643, blue: 0.784)
    static let gold = Color(red: 0.761, green: 0.541, blue: 0.161)
    static let goldLight = Color(red: 0.961, green: 0.769, blue: 0.431)
    static let emerald = Color(red: 0.306, green: 0.545, blue: 0.353)
    static let emeraldLight = Color(red: 0.533, green: 0.831, blue: 0.620)
    static let coral = Color(red: 0.788, green: 0.353, blue: 0.255)
    static let ivory = Color(red: 0.957, green: 0.925, blue: 0.878)
    static let mist = Color(red: 0.745, green: 0.804, blue: 0.863)

    static let backgroundGradient = LinearGradient(
        colors: [
            Color(red: 0.022, green: 0.062, blue: 0.128),
            Color(red: 0.042, green: 0.112, blue: 0.205),
            Color(red: 0.028, green: 0.080, blue: 0.155)
        ],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static func colorFromHex(_ hex: String) -> Color {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&int)
        let r = Double((int >> 16) & 0xFF) / 255.0
        let g = Double((int >> 8) & 0xFF) / 255.0
        let b = Double(int & 0xFF) / 255.0
        return Color(red: r, green: g, blue: b)
    }
}

struct GlassCardModifier: ViewModifier {
    var cornerRadius: CGFloat = 18
    var highlight: Color = WaikikiTheme.tealLight.opacity(0.22)

    func body(content: Content) -> some View {
        content
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(WaikikiTheme.navy.opacity(0.76))
                    .overlay(
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .strokeBorder(
                                LinearGradient(
                                    colors: [Color.white.opacity(0.18), highlight, Color.white.opacity(0.05)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 1
                            )
                    )
            )
            .shadow(color: Color.black.opacity(0.28), radius: 16, x: 0, y: 10)
    }
}

extension View {
    func waikikiGlass(cornerRadius: CGFloat = 18, highlight: Color = WaikikiTheme.tealLight.opacity(0.22)) -> some View {
        modifier(GlassCardModifier(cornerRadius: cornerRadius, highlight: highlight))
    }
}

struct SectionHeaderView: View {
    let eyebrow: String
    let title: String
    let subtitle: String
    var badgeText: String? = nil

    var body: some View {
        HStack(alignment: .top, spacing: 16) {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 8) {
                    Capsule()
                        .fill(WaikikiTheme.goldLight)
                        .frame(width: 24, height: 2)
                    Text(eyebrow.uppercased())
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .tracking(2.0)
                        .foregroundStyle(WaikikiTheme.goldLight)
                }
                Text(title)
                    .font(.system(size: 32, weight: .light, design: .serif))
                    .foregroundStyle(WaikikiTheme.ivory)
                Text(subtitle)
                    .font(.system(size: 14))
                    .foregroundStyle(WaikikiTheme.mist)
                    .lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer()
            if let badge = badgeText {
                Text(badge)
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundStyle(WaikikiTheme.goldLight)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(WaikikiTheme.gold.opacity(0.18)))
                    .overlay(Capsule().stroke(WaikikiTheme.goldLight.opacity(0.35), lineWidth: 1))
            }
        }
    }
}
