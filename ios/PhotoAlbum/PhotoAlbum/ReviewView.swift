import SwiftUI

/// 골라진 사진을 확인하고 조정하는 화면.
struct ReviewView: View {
    @EnvironmentObject private var state: AppState
    @State private var showFilteredOnly = false

    private var items: [PhotoCandidate] {
        switch state.mode {
        case .recommended:
            return state.candidates.filter { $0.isPicked }
        case .manual:
            return showFilteredOnly
                ? state.candidates.filter { $0.flag.isFilteredOut }
                : state.candidates
        }
    }

    private var columns: [GridItem] {
        if state.mode == .recommended {
            return [
                GridItem(.flexible(), spacing: 12),
                GridItem(.flexible(), spacing: 12)
            ]
        }
        return [GridItem(.adaptive(minimum: 104), spacing: 10)]
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            modeBar

            ScrollView {
                LazyVGrid(columns: columns, spacing: 12) {
                    ForEach(items) { item in
                        PhotoTile(
                            candidate: item,
                            showsReason: state.mode == .recommended
                        ) {
                            state.toggle(id: item.id)
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 10)
                .padding(.bottom, 150)
            }
            .overlay(alignment: .bottom) {
                bottomBar
            }
        }
    }

    private var header: some View {
        VStack(spacing: 8) {
            HStack(spacing: 10) {
                Button {
                    state.route = .years
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundStyle(Palette.ink)
                        .frame(width: 36, height: 36)
                        .background(Circle().fill(Palette.paper))
                }

                VStack(alignment: .leading, spacing: 1) {
                    Text("\(state.selectedYear)년 사진")
                        .font(AppFont.title(25))
                        .foregroundStyle(Palette.ink)
                    Text("사진 \(state.candidates.count)장 살펴봤어요 · \(state.pickedCount)장 담김")
                        .font(AppFont.caption(11))
                        .foregroundStyle(Palette.inkSoft)
                }

                Spacer()

                Text("\(state.pickedCount)")
                    .font(AppFont.title(30))
                    .foregroundStyle(Palette.coral)
            }
            .padding(.horizontal, 16)

            if state.isLimitedAccess {
                limitedBanner
            }
        }
        .padding(.top, 10)
        .padding(.bottom, 4)
    }

    private var modeBar: some View {
        VStack(spacing: 8) {
            Picker("고르는 방식", selection: $state.mode) {
                ForEach(SelectionMode.allCases) { mode in
                    Text(mode.rawValue).tag(mode)
                }
            }
            .pickerStyle(.segmented)
            .padding(.horizontal, 16)

            HStack(alignment: .top, spacing: 8) {
                Text(state.mode.hint)
                    .font(AppFont.caption(11))
                    .foregroundStyle(Palette.inkSoft)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 18)

            HStack(spacing: 8) {
                if state.mode == .manual {
                    RoundChip(title: "전체 \(state.candidates.count)", isOn: !showFilteredOnly) {
                        showFilteredOnly = false
                    }
                    RoundChip(title: "빠진 사진 \(state.filteredCount)", isOn: showFilteredOnly) {
                        showFilteredOnly = true
                    }
                } else {
                    RoundChip(title: "추천 다시 채우기", isOn: false) {
                        state.applyRecommendation()
                    }
                }
                Spacer()
            }
            .padding(.horizontal, 16)
        }
        .padding(.bottom, 2)
    }

    private var bottomBar: some View {
        VStack(spacing: 6) {
            BigButton(
                title: "이렇게 \(state.pickedCount)장으로 앨범 만들기",
                symbol: "book.closed.fill",
                color: Palette.coral,
                isEnabled: state.pickedCount > 0
            ) {
                state.makeAlbum()
            }

            Text("캡처·문서로 보이는 사진은 기본으로 뺐어요. 직접 고르기에서 넣을 수 있어요.")
                .font(AppFont.caption(10))
                .foregroundStyle(Palette.inkSoft)
                .multilineTextAlignment(.center)
        }
        .padding(.horizontal, 16)
        .padding(.top, 16)
        .padding(.bottom, 10)
        .background(
            LinearGradient(
                colors: [Palette.cream.opacity(0), Palette.cream, Palette.cream],
                startPoint: .top,
                endPoint: .bottom
            )
        )
    }

    private var limitedBanner: some View {
        HStack(spacing: 8) {
            Image(systemName: "exclamationmark.circle.fill")
                .font(.system(size: 13, weight: .bold))
            Text("선택한 사진만 보여요. 모든 사진을 보려면 설정에서 허용해 주세요.")
                .font(AppFont.caption(11))
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            Button("설정") {
                state.openSettings()
            }
            .font(AppFont.caption(11))
            .fontWeight(.bold)
        }
        .foregroundStyle(Palette.coralDeep)
        .padding(10)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Palette.butter.opacity(0.6))
        )
        .padding(.horizontal, 16)
    }
}
