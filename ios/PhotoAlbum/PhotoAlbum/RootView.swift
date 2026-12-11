import SwiftUI

struct RootView: View {
    @EnvironmentObject private var state: AppState

    var body: some View {
        ZStack {
            Palette.cream.ignoresSafeArea()

            switch state.route {
            case .cover:
                CoverView()
                    .transition(.opacity)
            case .years:
                YearPickerView()
                    .transition(.opacity)
            case .scan:
                ScanView()
                    .transition(.opacity)
            case .review:
                ReviewView()
                    .transition(.opacity)
            case .album:
                AlbumView()
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.22), value: state.route)
        .task {
            await state.bootstrap()
        }
        .alert(
            "잠깐만요",
            isPresented: Binding(
                get: { state.errorMessage != nil },
                set: { newValue in
                    if !newValue { state.errorMessage = nil }
                }
            )
        ) {
            Button("확인", role: .cancel) {
                state.errorMessage = nil
            }
        } message: {
            Text(state.errorMessage ?? "")
        }
    }
}
