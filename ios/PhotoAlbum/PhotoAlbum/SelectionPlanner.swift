import Foundation

/// 어떤 사진을 담을지 정하고, 페이지로 나눠요.
enum SelectionPlanner {

    /// 한 해 사진 수에 따른 권장 장수.
    static func quota(for count: Int) -> Int {
        if count < 100 { return 20 }
        if count < 400 { return 30 }
        return 40
    }

    /// 달마다 고르게 나눠 담아요. 달별 사진 수에 비례해서 자리를 배분하고,
    /// 달마다 최소 한 장은 들어가게 해요.
    static func recommend(candidates: [PhotoCandidate]) -> [PhotoCandidate] {
        var list = candidates
        for index in list.indices {
            list[index].isPicked = false
            list[index].reason = ""
        }

        var byMonth: [Int: [Int]] = [:]
        for index in list.indices where !list[index].flag.isFilteredOut {
            byMonth[list[index].month, default: []].append(index)
        }
        let months = byMonth.keys.sorted()
        guard !months.isEmpty else { return list }

        let eligibleCount = byMonth.values.reduce(0) { $0 + $1.count }
        let target = min(quota(for: eligibleCount), eligibleCount)
        var allocation: [Int: Int] = [:]

        if target >= months.count {
            let total = Double(eligibleCount)
            var ideals: [Int: Double] = [:]
            for month in months {
                allocation[month] = 1
                ideals[month] = Double(target) * Double(byMonth[month]?.count ?? 0) / total
            }

            var current = months.count
            while current < target {
                var bestMonth: Int?
                var bestGap = -Double.infinity
                for month in months {
                    let available = byMonth[month]?.count ?? 0
                    let taken = allocation[month] ?? 0
                    guard taken < available else { continue }
                    let gap = (ideals[month] ?? 0) - Double(taken)
                    if gap > bestGap {
                        bestGap = gap
                        bestMonth = month
                    }
                }
                guard let month = bestMonth else { break }
                allocation[month] = (allocation[month] ?? 0) + 1
                current += 1
            }

            while current > target {
                var worstMonth: Int?
                var worstExcess = -Double.infinity
                for month in months {
                    let taken = allocation[month] ?? 0
                    guard taken > 1 else { continue }
                    let excess = Double(taken) - (ideals[month] ?? 0)
                    if excess > worstExcess {
                        worstExcess = excess
                        worstMonth = month
                    }
                }
                guard let month = worstMonth else { break }
                allocation[month] = (allocation[month] ?? 0) - 1
                current -= 1
            }
        } else {
            for month in months {
                allocation[month] = byMonth[month]?.count ?? 0
            }
        }

        for month in months {
            let indices = (byMonth[month] ?? []).sorted { list[$0].quality > list[$1].quality }
            let take = min(allocation[month] ?? 0, indices.count)
            for (rank, index) in indices.prefix(take).enumerated() {
                list[index].isPicked = true
                list[index].reason = reason(for: list[index], rank: rank)
            }
        }

        return list
    }

    /// 사진별 추천 이유 한 줄.
    static func reason(for candidate: PhotoCandidate, rank: Int) -> String {
        let phrase: String
        if candidate.sharpness >= 0.5 {
            phrase = "아주 선명한 사진이에요"
        } else if candidate.saturation >= 0.34 {
            phrase = "색이 살아 있는 사진이에요"
        } else if candidate.brightness >= 0.40 && candidate.brightness <= 0.72 {
            phrase = "밝고 포근한 사진이에요"
        } else if candidate.contrast >= 0.26 {
            phrase = "또렷하게 잘 나왔어요"
        } else {
            phrase = "그 달을 담기 좋은 사진이에요"
        }

        if rank == 0 {
            return "\(candidate.month)월 대표 · \(phrase)"
        }
        return "\(candidate.month)월 · \(phrase)"
    }

    /// 고른 사진을 표지 + 1·2·3·4장 페이지로 나눠요.
    static func buildPages(picked: [PhotoCandidate]) -> [AlbumPage] {
        guard !picked.isEmpty else { return [] }
        let sorted = picked.sorted { $0.creationDate < $1.creationDate }
        let cover = sorted.max { $0.quality < $1.quality } ?? sorted[0]

        var pages: [AlbumPage] = [AlbumPage(month: cover.month, ids: [cover.id], isCover: true)]
        let body = sorted.filter { $0.id != cover.id }

        var grouped: [Int: [PhotoCandidate]] = [:]
        for candidate in body {
            grouped[candidate.month, default: []].append(candidate)
        }

        let pattern = [1, 2, 3, 4, 2, 3]
        for month in grouped.keys.sorted() {
            let list = (grouped[month] ?? []).sorted { $0.creationDate < $1.creationDate }
            guard !list.isEmpty else { continue }

            // 그 달에 4장 이하로 남으면 한 페이지에 모아 담아요.
            if list.count <= 4 {
                pages.append(AlbumPage(month: month, ids: list.map { $0.id }, isCover: false))
                continue
            }

            var cursor = 0
            var step = 0
            while cursor < list.count {
                let remaining = list.count - cursor
                var size = pattern[step % pattern.count]
                if remaining - size == 1 { size += 1 }
                if size > 4 { size = 4 }
                if size > remaining { size = remaining }
                let ids = list[cursor..<(cursor + size)].map { $0.id }
                pages.append(AlbumPage(month: month, ids: Array(ids), isCover: false))
                cursor += size
                step += 1
            }
        }

        return pages
    }
}
