import SwiftUI

/// 연도 고르기. 사진첩을 스캔해 연도별 장수를 칩으로 보여 줘요.
struct YearPickerView: View {
    @EnvironmentObject private var state: AppState

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Button {
                    state.route = .cover
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundStyle(Palette.ink)
                        .frame(width: 36, height: 36)
                        .background(Circle().fill(Palette.paper))
                }
                Spacer()
                if state.isLimitedAccess {
                    Text("선택한 사진만")
                        .font(AppFont.caption(11))
                        .foregroundStyle(Palette.inkSoft)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Capsule().fill(Palette.butter.opacity(0.7)))
                }
            }

            VStack(alignment: .leading, spacing: 6) {
                Text("몇 년 사진으로\n앨범을 만들까요?")
                    .font(AppFont.title(30))
                    .foregroundStyle(Palette.ink)
                    .lineSpacing(2)

                Text("사진첩에 있는 해를 찾았어요. 한 해씩 골라 주세요.")
                    .font(AppFont.body(13))
                    .foregroundStyle(Palette.inkSoft)
            }

            ScrollView {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 96), spacing: 12)], spacing: 12) {
                    ForEach(state.years) { item in
                        yearChip(item)
                    }
                }
                .padding(.vertical, 4)
            }

            VStack(alignment: .leading, spacing: 10) {
                Picker("고르는 방식", selection: $state.mode) {
                    ForEach(SelectionMode.allCases) { mode in
                        Text(mode.rawValue).tag(mode)
                    }
                }
                .pickerStyle(.segmented)

                Text(state.mode.hint)
                    .font(AppFont.caption(12))
                    .foregroundStyle(Palette.inkSoft)
                    .fixedSize(horizontal: false, vertical: true)

                BigButton(
                    title: "이 해 사진 살펴보기",
                    symbol: "sparkles",
                    color: Palette.coral,
                    isEnabled: state.selectedYear > 0
                ) {
                    Task { await state.analyze(year: state.selectedYear) }
                }
            }
        }
        .padding(.horizontal, 22)
        .padding(.top, 14)
        .padding(.bottom, 20)
    }

    private func yearChip(_ item: LibraryYear) -> some View {
        let selected = item.year == state.selectedYear
        return Button {
            state.selectedYear = item.year
        } label: {
            VStack(alignment: .leading, spacing: 4) {
                Text(String(item.year))
                    .font(.system(size: 28, weight: .heavy, design: .rounded))
                Text("\(item.count)장")
                    .font(AppFont.caption(12))
            }
            .foregroundStyle(selected ? Palette.coralDeep : Palette.ink)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(selected ? Palette.mint.opacity(0.55) : Palette.paper)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(selected ? Palette.coral : Color.black.opacity(0.05), lineWidth: selected ? 2 : 1)
            )
        }
        .buttonStyle(.plain)
    }
}
