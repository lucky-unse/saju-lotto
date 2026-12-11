import SwiftUI
import UIKit

/// 사진 한 장을 칸에 꽉 차게 그려요. PhotoKit에서 축소본만 받아요.
struct PhotoFill: View {
    let id: String
    var pixel: CGFloat = 320

    @State private var image: UIImage? = nil

    var body: some View {
        ZStack {
            Rectangle().fill(Palette.creamDeep)

            if let image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                Image(systemName: "photo")
                    .font(.system(size: 20, weight: .medium))
                    .foregroundStyle(Palette.inkSoft.opacity(0.3))
            }
        }
        .clipped()
        .task(id: id) {
            if image == nil {
                image = await PhotoStore.shared.image(for: id, size: pixel)
            }
        }
    }
}

/// 리뷰 화면의 사진 카드.
struct PhotoTile: View {
    let candidate: PhotoCandidate
    var showsReason: Bool = false
    var onTap: () -> Void = {}

    var body: some View {
        Button(action: onTap) {
            VStack(alignment: .leading, spacing: 6) {
                PhotoFill(id: candidate.id, pixel: showsReason ? 360 : 240)
                    .frame(height: showsReason ? 148 : 116)
                    .frame(maxWidth: .infinity)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .stroke(
                                candidate.isPicked ? Palette.coral : Color.black.opacity(0.06),
                                lineWidth: candidate.isPicked ? 2 : 1
                            )
                    )
                    .overlay(alignment: .topTrailing) {
                        if candidate.flag.isFilteredOut {
                            Text(candidate.flag.rawValue)
                                .font(AppFont.caption(10))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 7)
                                .padding(.vertical, 3)
                                .background(Capsule().fill(Palette.ink.opacity(0.62)))
                                .padding(6)
                        }
                    }
                    .overlay(alignment: .bottomTrailing) {
                        Image(systemName: candidate.isPicked ? "checkmark.circle.fill" : "circle")
                            .font(.system(size: 20, weight: .bold))
                            .foregroundStyle(candidate.isPicked ? Palette.coral : Color.white.opacity(0.9))
                            .background(Circle().fill(Color.white.opacity(0.55)).padding(2))
                            .padding(6)
                    }

                if showsReason {
                    Text(candidate.reason)
                        .font(AppFont.caption(10))
                        .foregroundStyle(Palette.inkSoft)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                        .frame(maxWidth: .infinity, alignment: .leading)
                } else {
                    HStack(spacing: 4) {
                        Text("\(candidate.month)월")
                            .font(AppFont.caption(10))
                            .foregroundStyle(Palette.inkSoft)
                        Spacer(minLength: 0)
                        if candidate.flag == .photo && candidate.isPicked {
                            Text("담김")
                                .font(AppFont.caption(10))
                                .foregroundStyle(Palette.coralDeep)
                        }
                    }
                }
            }
        }
        .buttonStyle(.plain)
    }
}
