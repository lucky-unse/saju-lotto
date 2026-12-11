import CoreGraphics
import Foundation
import Photos
import UIKit

/// 사진 한 장에서 뽑아 낸 수치.
struct ImageMetrics {
    var brightness: Double = 0
    var contrast: Double = 0
    var sharpness: Double = 0
    var saturation: Double = 0
    var whiteRatio: Double = 0
    var hash: UInt64 = 0
}

enum ImageAnalyzer {
    private static let side = 48

    /// 48x48로 줄여서 밝기·대비·선명도·채도·흰 비율·평균 해시를 한 번에 계산해요.
    static func metrics(of image: CGImage) -> ImageMetrics {
        let grid = side
        var pixels = [UInt8](repeating: 0, count: grid * grid * 4)
        let colorSpace = CGColorSpaceCreateDeviceRGB()

        let drawn = pixels.withUnsafeMutableBytes { buffer -> Bool in
            guard let context = CGContext(
                data: buffer.baseAddress,
                width: grid,
                height: grid,
                bitsPerComponent: 8,
                bytesPerRow: grid * 4,
                space: colorSpace,
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
            ) else {
                return false
            }
            context.interpolationQuality = .medium
            context.draw(image, in: CGRect(x: 0, y: 0, width: grid, height: grid))
            return true
        }
        guard drawn else { return ImageMetrics() }

        var gray = [Double](repeating: 0, count: grid * grid)
        var total = 0.0
        var totalSquares = 0.0
        var saturationTotal = 0.0
        var whiteCount = 0

        for index in 0..<(grid * grid) {
            let offset = index * 4
            let r = Double(pixels[offset]) / 255.0
            let g = Double(pixels[offset + 1]) / 255.0
            let b = Double(pixels[offset + 2]) / 255.0

            let luma = 0.299 * r + 0.587 * g + 0.114 * b
            gray[index] = luma
            total += luma
            totalSquares += luma * luma

            let maxValue = max(r, max(g, b))
            let minValue = min(r, min(g, b))
            saturationTotal += maxValue <= 0.001 ? 0 : (maxValue - minValue) / maxValue

            if r > 0.92 && g > 0.92 && b > 0.92 {
                whiteCount += 1
            }
        }

        let count = Double(grid * grid)
        let mean = total / count
        let variance = max(0, totalSquares / count - mean * mean)

        var laplacianTotal = 0.0
        var laplacianCount = 0.0
        if grid > 2 {
            for y in 1..<(grid - 1) {
                for x in 1..<(grid - 1) {
                    let i = y * grid + x
                    let value = 4 * gray[i] - gray[i - 1] - gray[i + 1] - gray[i - grid] - gray[i + grid]
                    laplacianTotal += abs(value)
                    laplacianCount += 1
                }
            }
        }
        let edgeStrength = laplacianCount > 0 ? laplacianTotal / laplacianCount : 0

        return ImageMetrics(
            brightness: mean,
            contrast: sqrt(variance),
            sharpness: min(1, edgeStrength / 0.06),
            saturation: saturationTotal / count,
            whiteRatio: Double(whiteCount) / count,
            hash: averageHash(gray: gray, grid: grid)
        )
    }

    /// 사진 한 장의 추천 점수(0~1). 선명도에 가장 큰 무게를 줘요.
    static func quality(_ metrics: ImageMetrics) -> Double {
        let contrastScore = min(1, metrics.contrast / 0.28)
        let brightnessScore = 1 - min(1, abs(metrics.brightness - 0.55) / 0.45)
        let saturationScore = min(1, metrics.saturation / 0.42)
        let score = 0.46 * metrics.sharpness
            + 0.18 * contrastScore
            + 0.20 * brightnessScore
            + 0.16 * saturationScore
        return min(1, max(0, score))
    }

    /// 8x8 평균 해시. 비슷한 사진을 찾는 데 써요.
    private static func averageHash(gray: [Double], grid: Int) -> UInt64 {
        let block = max(1, grid / 8)
        var small = [Double](repeating: 0, count: 64)
        for by in 0..<8 {
            for bx in 0..<8 {
                var sum = 0.0
                var samples = 0
                for y in 0..<block {
                    for x in 0..<block {
                        let row = by * block + y
                        let column = bx * block + x
                        let index = row * grid + column
                        if index < gray.count {
                            sum += gray[index]
                            samples += 1
                        }
                    }
                }
                small[by * 8 + bx] = samples > 0 ? sum / Double(samples) : 0
            }
        }
        let mean = small.reduce(0, +) / 64
        var hash: UInt64 = 0
        for index in 0..<64 where small[index] >= mean {
            hash |= (UInt64(1) << UInt64(index))
        }
        return hash
    }

    static func hamming(_ a: UInt64, _ b: UInt64) -> Int {
        var value = a ^ b
        var count = 0
        while value != 0 {
            count += 1
            value &= (value - 1)
        }
        return count
    }
}

/// 캡처·문서를 보수적으로 가려내요. 잘못 빼는 것보다 놓치는 쪽을 택했어요.
enum PhotoClassifier {

    static func flag(
        subtypes: PHAssetMediaSubtype,
        filename: String,
        width: Int,
        height: Int,
        metrics: ImageMetrics
    ) -> PhotoFlag {
        if subtypes.contains(.photoScreenshot) { return .screenshot }

        let lower = filename.lowercased()
        if lower.contains("screenshot")
            || lower.contains("screen shot")
            || lower.contains("screencap")
            || lower.contains("스크린샷") {
            return .screenshot
        }

        let aspect = width > 0 ? Double(height) / Double(width) : 1

        // 아이폰 캡처는 세로로 아주 길어요(약 2.1:1). 사진(3:4=1.33)과 확실히 달라요.
        if aspect >= 1.9 && (metrics.whiteRatio > 0.28 || metrics.saturation < 0.14) {
            return .screenshot
        }

        // 흰 종이를 찍은 문서·영수증. 흰 비율이 아주 높고 색이 거의 없을 때만 뺐어요.
        let paperLike = metrics.whiteRatio >= 0.55
            && metrics.saturation <= 0.10
            && metrics.brightness >= 0.68
            && metrics.contrast >= 0.06
            && metrics.contrast <= 0.30
        let paperShape = aspect >= 1.15 && aspect <= 1.75
        if paperLike && paperShape {
            return .document
        }

        return .photo
    }
}
