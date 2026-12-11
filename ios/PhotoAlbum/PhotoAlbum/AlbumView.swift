import SwiftUI

/// 완성된 앨범을 넘겨 보는 화면.
struct AlbumView: View {
    @EnvironmentObject private var state: AppState
    @State private var index = 0

    var body: some View {
        VStack(spacing: 0) {
            header

            TabView(selection: $index) {
                ForEach(state.pages.indices, id: \.self) { pageIndex in
                    AlbumPageView(page: state.pages[pageIndex], year: state.selectedYear)
                        .padding(.horizontal, 22)
                        .padding(.vertical, 8)
                        .tag(pageIndex)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))

            footer
        }
        .onChange(of: state.pages.count) { _, _ in
            index = 0
        }
    }

    private var header: some View {
        HStack {
            Button {
                state.route = .review
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "chevron.left")
                    Text("사진 고르기")
                }
                .font(AppFont.caption(12))
                .foregroundStyle(Palette.inkSoft)
            }

            Spacer()

            Text("\(state.selectedYear)년 앨범")
                .font(AppFont.headline(16))
                .foregroundStyle(Palette.ink)

            Spacer()

            Text("\(min(index + 1, max(state.pages.count, 1))) / \(max(state.pages.count, 1))")
                .font(AppFont.caption(12))
                .foregroundStyle(Palette.inkSoft)
                .monospacedDigit()
        }
        .padding(.horizontal, 20)
        .padding(.top, 12)
        .padding(.bottom, 2)
    }

    private var footer: some View {
        VStack(spacing: 8) {
            if let url = state.pdfURL {
                ShareLink(item: url) {
                    HStack(spacing: 10) {
                        Image(systemName: "square.and.arrow.up")
                            .font(.system(size: 18, weight: .bold))
                        Text("PDF 공유하기")
                            .font(AppFont.headline(18))
                    }
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 56)
                    .background(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .fill(Palette.mintDeep)
                    )
                    .shadow(color: Palette.mintDeep.opacity(0.3), radius: 10, x: 0, y: 6)
                }
            } else {
                BigButton(
                    title: state.isExportingPDF ? "PDF 만드는 중…" : "PDF로 내보내기",
                    symbol: "doc.richtext",
                    color: Palette.mintDeep,
                    isEnabled: !state.isExportingPDF
                ) {
                    Task { await state.exportPDF() }
                }
            }

            Button("처음으로") {
                state.goHome()
            }
            .font(AppFont.caption(12))
            .foregroundStyle(Palette.inkSoft)
        }
        .padding(.horizontal, 20)
        .padding(.top, 6)
        .padding(.bottom, 12)
    }
}

/// 앨범 한 페이지. 표지와 1~4장 페이지를 그려요.
struct AlbumPageView: View {
    let page: AlbumPage
    let year: Int

    var body: some View {
        GeometryReader { geometry in
            let side = min(geometry.size.width, geometry.size.height)

            content(side: side)
                .frame(width: side, height: side)
                .background(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(Palette.paper)
                        .shadow(color: Palette.ink.opacity(0.16), radius: 20, x: 0, y: 12)
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .aspectRatio(1, contentMode: .fit)
    }

    @ViewBuilder
    private func content(side: CGFloat) -> some View {
        if page.isCover {
            coverContent(side: side)
        } else {
            bodyContent(side: side)
        }
    }

    private func coverContent(side: CGFloat) -> some View {
        VStack(spacing: side * 0.012) {
            Text(String(year))
                .font(.system(size: side * 0.15, weight: .heavy, design: .rounded))
                .foregroundStyle(Palette.ink)

            Text("우리 집 사진 앨범")
                .font(AppFont.headline(side * 0.036))
                .foregroundStyle(Palette.inkSoft)

            ZStack {
                Rectangle()
                    .fill(Color.white)
                    .frame(width: side * 0.54, height: side * 0.56)
                    .shadow(color: .black.opacity(0.12), radius: 8, x: 0, y: 5)

                PhotoFill(id: page.ids.first ?? "", pixel: 700)
                    .frame(width: side * 0.47, height: side * 0.43)
                    .padding(.bottom, side * 0.07)
            }
            .rotationEffect(.degrees(-2))
            .padding(.top, side * 0.02)

            Text("\(page.ids.count)장의 순간")
                .font(AppFont.caption(side * 0.026))
                .foregroundStyle(Palette.inkSoft)
        }
        .frame(width: side, height: side)
    }

    private func bodyContent(side: CGFloat) -> some View {
        let inset = side * 0.055
        let captionHeight = side * 0.055
        let contentRect = CGRect(
            x: inset,
            y: inset,
            width: side - inset * 2,
            height: side - inset * 2 - captionHeight
        )
        let frames = pageRects(count: page.ids.count, in: contentRect, gap: side * 0.014)

        return ZStack(alignment: .topLeading) {
            ForEach(page.ids.indices, id: \.self) { photoIndex in
                if photoIndex < frames.count {
                    PhotoFill(id: page.ids[photoIndex], pixel: 700)
                        .frame(width: frames[photoIndex].width, height: frames[photoIndex].height)
                        .offset(x: frames[photoIndex].minX, y: frames[photoIndex].minY)
                }
            }

            HStack {
                Text("\(page.month)월")
                Spacer()
                Text(String(year))
            }
            .font(AppFont.caption(side * 0.024))
            .foregroundStyle(Palette.inkSoft)
            .frame(width: side - inset * 2)
            .offset(x: inset, y: side - inset - captionHeight + side * 0.014)
        }
        .frame(width: side, height: side, alignment: .topLeading)
    }

    private func pageRects(count: Int, in rect: CGRect, gap: CGFloat) -> [CGRect] {
        switch count {
        case 1:
            return [rect]
        case 2:
            let height = (rect.height - gap) / 2
            return [
                CGRect(x: rect.minX, y: rect.minY, width: rect.width, height: height),
                CGRect(x: rect.minX, y: rect.minY + height + gap, width: rect.width, height: height)
            ]
        case 3:
            let topHeight = (rect.height - gap) * 0.56
            let bottomHeight = rect.height - gap - topHeight
            let halfWidth = (rect.width - gap) / 2
            return [
                CGRect(x: rect.minX, y: rect.minY, width: rect.width, height: topHeight),
                CGRect(x: rect.minX, y: rect.minY + topHeight + gap, width: halfWidth, height: bottomHeight),
                CGRect(x: rect.minX + halfWidth + gap, y: rect.minY + topHeight + gap, width: halfWidth, height: bottomHeight)
            ]
        default:
            let halfWidth = (rect.width - gap) / 2
            let halfHeight = (rect.height - gap) / 2
            return [
                CGRect(x: rect.minX, y: rect.minY, width: halfWidth, height: halfHeight),
                CGRect(x: rect.minX + halfWidth + gap, y: rect.minY, width: halfWidth, height: halfHeight),
                CGRect(x: rect.minX, y: rect.minY + halfHeight + gap, width: halfWidth, height: halfHeight),
                CGRect(x: rect.minX + halfWidth + gap, y: rect.minY + halfHeight + gap, width: halfWidth, height: halfHeight)
            ]
        }
    }
}
