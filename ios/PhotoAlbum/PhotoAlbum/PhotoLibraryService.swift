import Foundation
import Photos
import UIKit

/// PhotoKit 읽기 전용 래퍼.
///
/// 사진첩에 쓰지는 않아요. 읽기만 하고, 사진은 이 기기 안에서만 씁니다.
/// (iOS의 PHAccessLevel에는 읽기 전용 단계가 따로 없어서 `.readWrite` 수준으로 권한을
///  요청하지만, 앱은 사진을 추가·수정·삭제하지 않고 `NSPhotoLibraryAddUsageDescription`도
///  두지 않았어요.)
enum PhotoLibraryService {

    static func currentStatus() -> PHAuthorizationStatus {
        PHPhotoLibrary.authorizationStatus(for: .readWrite)
    }

    static func requestAccess() async -> PHAuthorizationStatus {
        let status = PHPhotoLibrary.authorizationStatus(for: .readWrite)
        guard status == .notDetermined else { return status }
        return await withCheckedContinuation { continuation in
            PHPhotoLibrary.requestAuthorization(for: .readWrite) { newStatus in
                continuation.resume(returning: newStatus)
            }
        }
    }

    /// 사진첩에 사진이 있는 연도와 장수. 최근 연도부터.
    static func years() async -> [LibraryYear] {
        let calendar = Calendar.current

        let oldestOptions = PHFetchOptions()
        oldestOptions.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: true)]
        oldestOptions.fetchLimit = 1
        let oldest = PHAsset.fetchAssets(with: .image, options: oldestOptions).firstObject

        let newestOptions = PHFetchOptions()
        newestOptions.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: false)]
        newestOptions.fetchLimit = 1
        let newest = PHAsset.fetchAssets(with: .image, options: newestOptions).firstObject

        guard let oldestDate = oldest?.creationDate,
              let newestDate = newest?.creationDate else {
            return []
        }

        let firstYear = calendar.component(.year, from: oldestDate)
        let lastYear = calendar.component(.year, from: newestDate)
        guard firstYear <= lastYear else { return [] }

        var result: [LibraryYear] = []
        for year in stride(from: lastYear, through: firstYear, by: -1) {
            let range = yearRange(year)
            let options = PHFetchOptions()
            options.predicate = NSPredicate(
                format: "creationDate >= %@ AND creationDate < %@",
                range.start as NSDate,
                range.end as NSDate
            )
            let count = PHAsset.fetchAssets(with: .image, options: options).count
            if count > 0 {
                result.append(LibraryYear(year: year, count: count))
            }
        }
        return result
    }

    static func yearRange(_ year: Int) -> (start: Date, end: Date) {
        let calendar = Calendar.current
        var components = DateComponents()
        components.year = year
        components.month = 1
        components.day = 1
        let start = calendar.date(from: components) ?? Date()
        let end = calendar.date(byAdding: .year, value: 1, to: start) ?? Date()
        return (start, end)
    }

    /// 한 해의 사진 전부. 최신순.
    static func assets(in year: Int) -> [PHAsset] {
        let range = yearRange(year)
        let options = PHFetchOptions()
        options.predicate = NSPredicate(
            format: "creationDate >= %@ AND creationDate < %@",
            range.start as NSDate,
            range.end as NSDate
        )
        options.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: false)]

        let fetched = PHAsset.fetchAssets(with: .image, options: options)
        var assets: [PHAsset] = []
        assets.reserveCapacity(fetched.count)
        fetched.enumerateObjects { asset, _, _ in
            assets.append(asset)
        }
        return assets
    }

    static func originalFilename(_ asset: PHAsset) -> String {
        PHAssetResource.assetResources(for: asset).first?.originalFilename ?? ""
    }

    /// 축소본을 비동기로 받아요. targetSize는 픽셀 단위.
    static func image(for asset: PHAsset, targetSize: CGSize) async -> UIImage? {
        await withCheckedContinuation { (continuation: CheckedContinuation<UIImage?, Never>) in
            let options = PHImageRequestOptions()
            options.deliveryMode = .highQualityFormat
            options.resizeMode = .fast
            options.isNetworkAccessAllowed = true
            var resumed = false

            PHImageManager.default().requestImage(
                for: asset,
                targetSize: targetSize,
                contentMode: .aspectFit,
                options: options
            ) { image, _ in
                guard !resumed else { return }
                resumed = true
                continuation.resume(returning: image)
            }
        }
    }
}

/// 화면과 PDF가 쓰는 사진 캐시.
@MainActor
final class PhotoStore {
    static let shared = PhotoStore()

    private var assets: [String: PHAsset] = [:]
    private let cache = NSCache<NSString, UIImage>()

    private init() {
        cache.countLimit = 400
        cache.totalCostLimit = 220 * 1024 * 1024
    }

    func register(_ list: [PHAsset]) {
        for asset in list {
            assets[asset.localIdentifier] = asset
        }
    }

    func asset(for id: String) -> PHAsset? {
        if let asset = assets[id] { return asset }
        let fetched = PHAsset.fetchAssets(withLocalIdentifiers: [id], options: nil)
        guard let asset = fetched.firstObject else { return nil }
        assets[id] = asset
        return asset
    }

    func cachedImage(for id: String, size: CGFloat) -> UIImage? {
        cache.object(forKey: cacheKey(id, size))
    }

    /// size는 포인트. 화면에서는 2배, PDF에서는 크게 요청해요.
    func image(for id: String, size: CGFloat, upscale: CGFloat = 2) async -> UIImage? {
        let key = cacheKey(id, size)
        if let cached = cache.object(forKey: key) { return cached }
        guard let asset = asset(for: id) else { return nil }

        let pixel = max(160, size * upscale)
        guard let image = await PhotoLibraryService.image(
            for: asset,
            targetSize: CGSize(width: pixel, height: pixel)
        ) else {
            return nil
        }

        let cost = Int(image.size.width * image.size.height * 4)
        cache.setObject(image, forKey: key, cost: max(cost, 1))
        return image
    }

    func clear() {
        cache.removeAllObjects()
    }

    private func cacheKey(_ id: String, _ size: CGFloat) -> NSString {
        "\(id)#\(Int(size))" as NSString
    }
}
