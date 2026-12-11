// Linux 검증 전용 최소 셰임.
// iOS 소스는 Foundation의 Date/UUID를 쓰지만, 이 리눅스 상자에는 Foundation 헤더가 없어
// 이름과 쓰임만 같은 최소 타입을 대신 넣어 SelectionPlanner 로직을 실제로 컴파일·실행한다.
// (Models.swift / SelectionPlanner.swift 본문은 import 두 줄만 지우고 그대로 쓴다.)

struct Date: Hashable, Comparable {
    var time: Double

    init(time: Double = 0) {
        self.time = time
    }

    static func < (lhs: Date, rhs: Date) -> Bool {
        lhs.time < rhs.time
    }

    func timeIntervalSince(_ other: Date) -> Double {
        time - other.time
    }
}

struct UUID: Hashable {
    let raw: Int

    init() {
        raw = UUID.next
        UUID.next += 1
    }

    private static var next = 0
}
