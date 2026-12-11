import Foundation
import UIKit

/// 앨범 구성을 그대로 PDF로 내보내요. 사진은 기기 안에서만 그려지고,
/// 만들어진 PDF만 공유·저장할 수 있어요.
enum PDFExporter {

    /// 정방형 21cm 포토북 규격(595.28pt).
    static let pageSide: CGFloat = 595.28

    @MainActor
    static func makePDF(year: Int, pages: [AlbumPage]) async -> URL? {
        guard !pages.isEmpty else { return nil }

        // 페이지마다 필요한 사진을 미리 받아 둬요. 큰 원본 대신 1200px 축소본을 써서 메모리를 아껴요.
        var images: [String: UIImage] = [:]
        for page in pages {
            for id in page.ids where images[id] == nil {
                if let image = await PhotoStore.shared.image(for: id, size: 1200, upscale: 1) {
                    images[id] = image
                }
            }
        }

        let bounds = CGRect(x: 0, y: 0, width: pageSide, height: pageSide)
        let format = UIGraphicsPDFRendererFormat()
        format.documentInfo = [
            kCGPDFContextTitle as String: "\(year)년 사진 앨범",
            kCGPDFContextCreator as String: "사진 앨범"
        ] as [String: Any]
        let renderer = UIGraphicsPDFRenderer(bounds: bounds, format: format)

        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("사진앨범-\(year).pdf")
        try? FileManager.default.removeItem(at: url)

        do {
            try renderer.writePDF(to: url) { context in
                for page in pages {
                    context.beginPage()
                    drawPage(page, year: year, images: images)
                }
            }
            return url
        } catch {
            return nil
        }
    }

    // MARK: - 그리기

    private static func drawPage(_ page: AlbumPage, year: Int, images: [String: UIImage]) {
        guard let context = UIGraphicsGetCurrentContext() else { return }
        let ink = UIColor(red: 0.227, green: 0.196, blue: 0.173, alpha: 1)
        let soft = UIColor(red: 0.467, green: 0.420, blue: 0.376, alpha: 1)

        context.setFillColor(UIColor(red: 1.000, green: 0.996, blue: 0.984, alpha: 1).cgColor)
        context.fill(CGRect(x: 0, y: 0, width: pageSide, height: pageSide))

        if page.isCover {
            let yearRect = CGRect(x: 0, y: 36, width: pageSide, height: 112)
            drawText("\(year)", in: yearRect, font: .systemFont(ofSize: 96, weight: .heavy), color: ink, alignment: .center)
            let titleRect = CGRect(x: 0, y: 146, width: pageSide, height: 28)
            drawText("우리 집 사진 앨범", in: titleRect, font: .systemFont(ofSize: 20, weight: .semibold), color: soft, alignment: .center)

            let card = CGRect(x: pageSide / 2 - 150, y: 196, width: 300, height: 326)
            context.setFillColor(UIColor(white: 0.82, alpha: 1).cgColor)
            context.fill(card.offsetBy(dx: 0, dy: 5))
            context.setFillColor(UIColor.white.cgColor)
            context.fill(card)

            let photoRect = card.insetBy(dx: 12, dy: 12)
            let photoFrame = CGRect(x: photoRect.minX, y: photoRect.minY, width: photoRect.width, height: 270)
            if let image = images[page.ids.first ?? ""] {
                drawImageFill(image, in: photoFrame, context: context)
            } else {
                context.setFillColor(UIColor(red: 0.976, green: 0.925, blue: 0.839, alpha: 1).cgColor)
                context.fill(photoFrame)
            }

            let countRect = CGRect(x: 0, y: 540, width: pageSide, height: 24)
            drawText("\(year)년의 순간들", in: countRect, font: .systemFont(ofSize: 14, weight: .semibold), color: soft, alignment: .center)
            return
        }

        let inset: CGFloat = 26
        let captionTop = pageSide - inset - 18
        let content = CGRect(
            x: inset,
            y: inset,
            width: pageSide - inset * 2,
            height: captionTop - inset - 10
        )

        let frames = rects(count: page.ids.count, in: content, gap: 8)
        for (index, id) in page.ids.enumerated() where index < frames.count {
            let frame = frames[index]
            if let image = images[id] {
                drawImageFill(image, in: frame, context: context)
            } else {
                context.setFillColor(UIColor(red: 0.976, green: 0.925, blue: 0.839, alpha: 1).cgColor)
                context.fill(frame)
            }
        }

        let captionRect = CGRect(x: inset, y: captionTop, width: 160, height: 18)
        drawText("\(page.month)월", in: captionRect, font: .systemFont(ofSize: 11, weight: .semibold), color: soft, alignment: .left)

        let yearRect = CGRect(x: pageSide - inset - 160, y: captionTop, width: 160, height: 18)
        drawText("\(year)", in: yearRect, font: .systemFont(ofSize: 11, weight: .semibold), color: soft, alignment: .right)
    }

    private static func rects(count: Int, in rect: CGRect, gap: CGFloat) -> [CGRect] {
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

    private static func drawImageFill(_ image: UIImage, in rect: CGRect, context: CGContext) {
        guard image.size.width > 0, image.size.height > 0 else { return }
        let scale = max(rect.width / image.size.width, rect.height / image.size.height)
        let size = CGSize(width: image.size.width * scale, height: image.size.height * scale)
        let origin = CGPoint(x: rect.midX - size.width / 2, y: rect.midY - size.height / 2)

        context.saveGState()
        context.clip(to: rect)
        image.draw(in: CGRect(origin: origin, size: size))
        context.restoreGState()
    }

    private static func drawText(_ text: String, in rect: CGRect, font: UIFont, color: UIColor, alignment: NSTextAlignment) {
        let style = NSMutableParagraphStyle()
        style.alignment = alignment
        let attributes: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: color,
            .paragraphStyle: style
        ]
        NSAttributedString(string: text, attributes: attributes)
            .draw(with: rect, options: [.usesLineFragmentOrigin, .usesFontLeading], context: nil)
    }
}
