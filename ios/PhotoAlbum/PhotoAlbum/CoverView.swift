import SwiftUI

/// 표지. 크림 바탕에 폴라로이드를 삐뚤게 붙여 둔 느낌.
struct CoverView: View {
    @EnvironmentObject private var state: AppState

    var body: some View {
        ZStack {
            background

            VStack(spacing: 0) {
                topBadge
                Spacer(minLength: 6)
                titleBlock
                Spacer(minLength: 8)
                polaroidStack
                Spacer(minLength: 10)
                buttonBlock
            }
            .padding(.horizontal, 24)
            .padding(.top, 18)
            .padding(.bottom, 24)
        }
    }

    private var background: some View {
        ZStack {
            LinearGradient(
                colors: [Palette.cream, Palette.creamDeep.opacity(0.6)],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            Circle()
                .fill(Palette.mint.opacity(0.6))
                .frame(width: 280, height: 280)
                .blur(radius: 46)
                .offset(x: -140, y: -300)

            Circle()
                .fill(Palette.butter.opacity(0.8))
                .frame(width: 240, height: 240)
                .blur(radius: 52)
                .offset(x: 150, y: 320)

            Circle()
                .fill(Palette.coral.opacity(0.16))
                .frame(width: 180, height: 180)
                .blur(radius: 40)
                .offset(x: 140, y: -80)
        }
    }

    private var topBadge: some View {
        HStack {
            HStack(spacing: 6) {
                Image(systemName: "camera.aperture")
                    .font(.system(size: 12, weight: .bold))
                Text("한 해 사진첩")
                    .font(AppFont.caption(12))
            }
            .foregroundStyle(Palette.inkSoft)
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(Capsule().fill(Color.white.opacity(0.75)))

            Spacer()

            Text("\(state.years.first?.count ?? 0)장 준비됨")
                .font(AppFont.caption(11))
                .foregroundStyle(Palette.inkSoft.opacity(0.8))
                .opacity(state.years.isEmpty ? 0 : 1)
        }
    }

    private var titleBlock: some View {
        VStack(spacing: 8) {
            Text("사진 앨범")
                .font(AppFont.title(48))
                .foregroundStyle(Palette.ink)

            Text("한 해 사진을 모아 한 권으로")
                .font(AppFont.body(16))
                .foregroundStyle(Palette.inkSoft)
        }
        .frame(maxWidth: .infinity)
    }

    private var polaroidStack: some View {
        ZStack {
            PolaroidCard(
                rotation: -11,
                offset: CGSize(width: -82, height: 26),
                colors: [Palette.mint, Palette.mintDeep.opacity(0.85)],
                symbol: "leaf.fill",
                caption: "5월 · 나들이",
                width: 128
            )

            PolaroidCard(
                rotation: 10,
                offset: CGSize(width: 86, height: 20),
                colors: [Palette.coral.opacity(0.85), Palette.butter],
                symbol: "birthday.cake.fill",
                caption: "12월 · 생일",
                width: 128
            )

            PolaroidCard(
                rotation: -2,
                offset: CGSize(width: 0, height: -24),
                colors: [Palette.sky, Palette.mint],
                symbol: "camera.fill",
                caption: "우리 집",
                width: 152
            )
        }
        .frame(height: 300)
    }

    private var buttonBlock: some View {
        VStack(spacing: 12) {
            BigButton(
                title: state.isPreparing ? "사진첩 여는 중…" : "사진 고르기",
                symbol: "photo.on.rectangle.angled",
                color: Palette.coral,
                isEnabled: !state.isPreparing
            ) {
                Task { await state.startFlow() }
            }

            BigButton(
                title: "앨범 만들기",
                symbol: "book.closed.fill",
                color: Palette.mintDeep
            ) {
                Task { await state.startAlbum() }
            }

            Text("사진은 이 기기 밖으로 나가지 않아요")
                .font(AppFont.caption(12))
                .foregroundStyle(Palette.inkSoft)
                .padding(.top, 2)
        }
    }
}
