import Foundation

/// 사진첩에 있는 연도 한 칸.
struct LibraryYear: Identifiable, Hashable, Sendable {
    let year: Int
    let count: Int

    var id: Int { year }
}

/// 자동 분류 결과.
enum PhotoFlag: String, CaseIterable, Sendable {
    case photo = "사진"
    case screenshot = "캡처"
    case document = "문서"
    case duplicate = "비슷한 사진"

    /// 자동 추천에서 기본으로 빼는 분류인지.
    var isFilteredOut: Bool { self != .photo }
}

/// 한 장을 살펴본 결과.
struct PhotoCandidate: Identifiable, Hashable, Sendable {
    let id: String
    var creationDate: Date
    var year: Int
    var month: Int
    var pixelWidth: Int
    var pixelHeight: Int
    var burstID: String?
    var flag: PhotoFlag
    var quality: Double
    var sharpness: Double
    var brightness: Double
    var contrast: Double
    var saturation: Double
    var whiteRatio: Double
    var hash: UInt64
    var reason: String
    var isPicked: Bool

    var aspect: Double {
        pixelWidth > 0 ? Double(pixelHeight) / Double(pixelWidth) : 1
    }
}

/// 앨범 한 페이지. 1~4장을 담아요.
struct AlbumPage: Identifiable, Hashable, Sendable {
    let id: UUID
    let month: Int
    let ids: [String]
    let isCover: Bool

    init(id: UUID = UUID(), month: Int, ids: [String], isCover: Bool = false) {
        self.id = id
        self.month = month
        self.ids = ids
        self.isCover = isCover
    }
}

enum SelectionMode: String, CaseIterable, Identifiable, Sendable {
    case recommended = "추천대로"
    case manual = "직접 고르기"

    var id: String { rawValue }

    var hint: String {
        switch self {
        case .recommended: return "밝고 선명한 사진만 달마다 고르게 담아 드려요."
        case .manual: return "사진첩 전체를 보여 드릴게요. 눌러서 직접 담으세요."
        }
    }
}

enum ScanStage: Equatable, Sendable {
    case idle
    case reading
    case analyzing
    case planning
    case done

    var title: String {
        switch self {
        case .idle: return "준비하고 있어요"
        case .reading: return "사진첩을 펼쳐 보고 있어요"
        case .analyzing: return "사진 한 장씩 살펴보고 있어요"
        case .planning: return "앨범 구성을 정리하고 있어요"
        case .done: return "다 됐어요"
        }
    }
}

struct ScanProgress: Equatable, Sendable {
    var stage: ScanStage = .idle
    var done: Int = 0
    var total: Int = 0
    var note: String = ""

    var fraction: Double {
        guard total > 0 else { return 0 }
        return min(1, Double(done) / Double(total))
    }
}
