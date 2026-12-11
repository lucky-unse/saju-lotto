import Foundation
import Photos
import UIKit

/// 사진 한 장을 읽어 수치를 뽑고, 겹치는 사진을 걸러요.
enum PhotoAnalyzer {

    static func candidate(for asset: PHAsset) async -> PhotoCandidate {
        let date = asset.creationDate ?? Date()
        let calendar = Calendar.current
        let year = calendar.component(.year, from: date)
        let month = calendar.component(.month, from: date)
        let width = asset.pixelWidth
        let height = asset.pixelHeight
        let filename = PhotoLibraryService.originalFilename(asset)
        let burstID = asset.burstIdentifier

        guard let image = await PhotoLibraryService.image(
            for: asset,
            targetSize: CGSize(width: 256, height: 256)
        ), let cgImage = image.cgImage else {
            return PhotoCandidate(
                id: asset.localIdentifier,
                creationDate: date,
                year: year,
                month: month,
                pixelWidth: width,
                pixelHeight: height,
                burstID: burstID,
                flag: .photo,
                quality: 0,
                sharpness: 0,
                brightness: 0,
                contrast: 0,
                saturation: 0,
                whiteRatio: 0,
                hash: 0,
                reason: "사진을 불러오지 못했어요",
                isPicked: false
            )
        }

        let metrics = ImageAnalyzer.metrics(of: cgImage)
        let flag = PhotoClassifier.flag(
            subtypes: asset.mediaSubtypes,
            filename: filename,
            width: width,
            height: height,
            metrics: metrics
        )

        return PhotoCandidate(
            id: asset.localIdentifier,
            creationDate: date,
            year: year,
            month: month,
            pixelWidth: width,
            pixelHeight: height,
            burstID: burstID,
            flag: flag,
            quality: ImageAnalyzer.quality(metrics),
            sharpness: metrics.sharpness,
            brightness: metrics.brightness,
            contrast: metrics.contrast,
            saturation: metrics.saturation,
            whiteRatio: metrics.whiteRatio,
            hash: metrics.hash,
            reason: "",
            isPicked: false
        )
    }

    /// 8초 안에 찍혔고 그림이 거의 같으면 겹치는 사진으로 봐요.
    /// 연사(burst)는 한 장만 남겨요.
    static func markDuplicates(_ input: [PhotoCandidate]) -> [PhotoCandidate] {
        var list = input
        let order = list.indices.sorted { list[$0].creationDate < list[$1].creationDate }
        var kept: [Int] = []
        var burstBest: [String: Int] = [:]

        for index in order {
            guard !list[index].flag.isFilteredOut, list[index].hash != 0 else { continue }
            var isDuplicate = false

            if let burst = list[index].burstID, !burst.isEmpty {
                if let best = burstBest[burst] {
                    if list[index].quality > list[best].quality {
                        list[best].flag = .duplicate
                        list[best].reason = "연사에서 더 나은 컷이 있어요"
                        kept.removeAll { $0 == best }
                        burstBest[burst] = index
                    } else {
                        list[index].flag = .duplicate
                        list[index].reason = "연사에서 더 나은 컷이 있어요"
                        isDuplicate = true
                    }
                } else {
                    burstBest[burst] = index
                }
            }

            if !isDuplicate {
                for other in kept.reversed() {
                    let gap = abs(list[index].creationDate.timeIntervalSince(list[other].creationDate))
                    if gap > 8 { break }
                    if ImageAnalyzer.hamming(list[index].hash, list[other].hash) <= 8 {
                        if list[index].quality > list[other].quality {
                            list[other].flag = .duplicate
                            list[other].reason = "거의 같은 사진이 또 있어요"
                            kept.removeAll { $0 == other }
                            break
                        } else {
                            list[index].flag = .duplicate
                            list[index].reason = "거의 같은 사진이 또 있어요"
                            isDuplicate = true
                            break
                        }
                    }
                }
            }

            if !isDuplicate {
                kept.append(index)
            }
        }

        return list
    }
}
