import SwiftUI

/// 사진을 한 장씩 살펴보는 동안의 진행 화면.
struct ScanView: View {
    @EnvironmentObject private var state: AppState

    private var percent: Int {
        Int((state.progress.fraction * 100).rounded())
    }

    var body: some View {
        VStack(spacing: 20) {
            Spacer()

            ZStack {
                Circle()
                    .stroke(Palette.mint.opacity(0.5), lineWidth: 16)

                Circle()
                    .trim(from: 0, to: max(0.02, state.progress.fraction))
                    .stroke(
                        Palette.coral,
                        style: StrokeStyle(lineWidth: 16, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))

                VStack(spacing: 2) {
                    Text("\(percent)%")
                        .font(AppFont.title(36))
                        .foregroundStyle(Palette.ink)
                    Text("\(state.progress.done) / \(state.progress.total)")
                        .font(AppFont.caption(12))
                        .foregroundStyle(Palette.inkSoft)
                }
            }
            .frame(width: 176, height: 176)
            .animation(.easeOut(duration: 0.2), value: state.progress.fraction)

            VStack(spacing: 6) {
                Text(state.progress.stage.title)
                    .font(AppFont.headline(20))
                    .foregroundStyle(Palette.ink)
                Text(state.progress.note)
                    .font(AppFont.body(14))
                    .foregroundStyle(Palette.inkSoft)
                    .multilineTextAlignment(.center)
            }
            .padding(.horizontal, 30)

            Spacer()

            HStack(spacing: 8) {
                Image(systemName: "lock.fill")
                    .font(.system(size: 11, weight: .bold))
                Text("사진은 기기 안에서만 읽고, 어디에도 올리지 않아요.")
                    .font(AppFont.caption(11))
            }
            .foregroundStyle(Palette.inkSoft)
            .padding(.bottom, 12)
        }
        .padding(24)
    }
}
