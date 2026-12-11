import SwiftUI

/// 크림 · 민트 · 코랄 파스텔 팔레트.
enum Palette {
    static let cream = Color(red: 1.000, green: 0.973, blue: 0.929)
    static let creamDeep = Color(red: 0.976, green: 0.925, blue: 0.839)
    static let mint = Color(red: 0.796, green: 0.925, blue: 0.875)
    static let mintDeep = Color(red: 0.431, green: 0.741, blue: 0.639)
    static let coral = Color(red: 0.965, green: 0.494, blue: 0.416)
    static let coralDeep = Color(red: 0.878, green: 0.353, blue: 0.271)
    static let ink = Color(red: 0.227, green: 0.196, blue: 0.173)
    static let inkSoft = Color(red: 0.467, green: 0.420, blue: 0.376)
    static let paper = Color(red: 1.000, green: 0.996, blue: 0.984)
    static let tape = Color(red: 1.000, green: 0.910, blue: 0.741)
    static let butter = Color(red: 0.996, green: 0.910, blue: 0.769)
    static let sky = Color(red: 0.749, green: 0.851, blue: 0.945)
}

enum AppFont {
    static func title(_ size: CGFloat) -> Font {
        .system(size: size, weight: .heavy, design: .rounded)
    }

    static func headline(_ size: CGFloat = 18) -> Font {
        .system(size: size, weight: .bold, design: .rounded)
    }

    static func body(_ size: CGFloat = 15) -> Font {
        .system(size: size, weight: .medium, design: .rounded)
    }

    static func caption(_ size: CGFloat = 12) -> Font {
        .system(size: size, weight: .semibold, design: .rounded)
    }
}

/// 크림 바탕에 살짝 떠 있는 카드.
struct SoftCardModifier: ViewModifier {
    var radius: CGFloat = 20

    func body(content: Content) -> some View {
        content
            .background(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .fill(Palette.paper)
                    .shadow(color: Palette.ink.opacity(0.08), radius: 14, x: 0, y: 8)
            )
    }
}

extension View {
    func softCard(radius: CGFloat = 20) -> some View {
        modifier(SoftCardModifier(radius: radius))
    }
}

/// 화면 아래에 붙는 큼직한 버튼.
struct BigButton: View {
    let title: String
    var symbol: String = "sparkles"
    var color: Color = Palette.coral
    var isEnabled: Bool = true
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: symbol)
                    .font(.system(size: 18, weight: .bold))
                Text(title)
                    .font(AppFont.headline(19))
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .frame(height: 58)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(isEnabled ? color : Palette.inkSoft.opacity(0.35))
            )
            .shadow(color: color.opacity(isEnabled ? 0.32 : 0), radius: 12, x: 0, y: 8)
        }
        .buttonStyle(.plain)
        .disabled(!isEnabled)
    }
}

/// 작은 둥근 칩 버튼.
struct RoundChip: View {
    let title: String
    var isOn: Bool = false
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(AppFont.caption(13))
                .foregroundStyle(isOn ? Color.white : Palette.inkSoft)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(
                    Capsule()
                        .fill(isOn ? Palette.coral : Palette.paper)
                        .shadow(color: Palette.ink.opacity(isOn ? 0.12 : 0.06), radius: 6, x: 0, y: 3)
                )
        }
        .buttonStyle(.plain)
    }
}

/// 테이프 한 조각.
struct TapeStrip: View {
    var angle: Double = -6
    var width: CGFloat = 54

    var body: some View {
        Rectangle()
            .fill(Palette.tape.opacity(0.85))
            .frame(width: width, height: 16)
            .overlay(
                Rectangle()
                    .stroke(Palette.butter.opacity(0.7), lineWidth: 0.5)
            )
            .rotationEffect(.degrees(angle))
            .shadow(color: .black.opacity(0.05), radius: 2, x: 0, y: 1)
    }
}

/// 표지의 폴라로이드 한 장.
struct PolaroidCard: View {
    var rotation: Double = -6
    var offset: CGSize = .zero
    var colors: [Color] = [Palette.mint, Palette.sky]
    var symbol: String = "sun.max.fill"
    var caption: String = "우리 집"
    var width: CGFloat = 148

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ZStack {
                LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing)
                Image(systemName: symbol)
                    .font(.system(size: width * 0.26, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.9))
            }
            .frame(width: width, height: width * 0.94)
            .clipped()

            Text(caption)
                .font(AppFont.caption(11))
                .foregroundStyle(Palette.inkSoft)
        }
        .padding(9)
        .padding(.bottom, 10)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 4, style: .continuous))
        .overlay(alignment: .top) {
            TapeStrip(width: width * 0.42)
                .offset(y: -6)
        }
        .shadow(color: .black.opacity(0.13), radius: 12, x: 0, y: 7)
        .rotationEffect(.degrees(rotation))
        .offset(offset)
    }
}

/// 사진이 아직 로드되지 않았을 때 보여 주는 바탕.
struct PhotoPlaceholder: View {
    var body: some View {
        ZStack {
            Rectangle().fill(Palette.creamDeep)
            Image(systemName: "photo")
                .font(.system(size: 22, weight: .medium))
                .foregroundStyle(Palette.inkSoft.opacity(0.35))
        }
    }
}
