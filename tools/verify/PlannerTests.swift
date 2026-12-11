// SelectionPlanner 실제 실행 검증.
// ios/PhotoAlbum/PhotoAlbum/Models.swift + SelectionPlanner.swift 를 그대로 합쳐서
// swiftc -typecheck 로 타입 검사하고, swift 로 실행해 수치를 확인한다.

var failures = 0
var checks = 0

func check(_ condition: Bool, _ label: String) {
    checks += 1
    if condition {
        print("PASS  \(label)")
    } else {
        print("FAIL  \(label)")
        failures += 1
    }
}

func makeYear(_ counts: [Int], filtered: Int = 0, duplicates: Int = 0, year: Int = 2026) -> [PhotoCandidate] {
    var list: [PhotoCandidate] = []
    var index = 0
    for (monthIndex, count) in counts.enumerated() {
        let month = monthIndex + 1
        for dayIndex in 0..<count {
            let quality = Double((index * 37 + month * 13) % 100) / 100.0
            list.append(
                PhotoCandidate(
                    id: "ph-\(index)",
                    creationDate: Date(time: Double(month) * 1_000_000 + Double(dayIndex)),
                    year: year,
                    month: month,
                    pixelWidth: 3024,
                    pixelHeight: 4032,
                    burstID: nil,
                    flag: .photo,
                    quality: quality,
                    sharpness: quality,
                    brightness: 0.55,
                    contrast: 0.3,
                    saturation: 0.3,
                    whiteRatio: 0.1,
                    hash: UInt64(index + 1),
                    reason: "",
                    isPicked: false
                )
            )
            index += 1
        }
    }

    for offset in 0..<filtered {
        let flag: PhotoFlag = offset % 2 == 0 ? .screenshot : .document
        list.append(
            PhotoCandidate(
                id: "ex-\(offset)",
                creationDate: Date(time: 2_000_000 + Double(offset)),
                year: year,
                month: 6,
                pixelWidth: 1179,
                pixelHeight: 2556,
                burstID: nil,
                flag: flag,
                quality: 0.95,
                sharpness: 0.9,
                brightness: 0.9,
                contrast: 0.12,
                saturation: 0.02,
                whiteRatio: 0.82,
                hash: UInt64(90_000 + offset),
                reason: "",
                isPicked: false
            )
        )
    }

    for offset in 0..<duplicates {
        list.append(
            PhotoCandidate(
                id: "dup-\(offset)",
                creationDate: Date(time: 3_000_000 + Double(offset)),
                year: year,
                month: 7,
                pixelWidth: 3024,
                pixelHeight: 4032,
                burstID: nil,
                flag: .duplicate,
                quality: 0.8,
                sharpness: 0.8,
                brightness: 0.55,
                contrast: 0.3,
                saturation: 0.3,
                whiteRatio: 0.1,
                hash: UInt64(80_000 + offset),
                reason: "",
                isPicked: false
            )
        )
    }

    return list
}

// 1) 권장 장수 경계
check(SelectionPlanner.quota(for: 0) == 20, "quota(0) = 20")
check(SelectionPlanner.quota(for: 99) == 20, "quota(99) = 20")
check(SelectionPlanner.quota(for: 100) == 30, "quota(100) = 30")
check(SelectionPlanner.quota(for: 399) == 30, "quota(399) = 30")
check(SelectionPlanner.quota(for: 400) == 40, "quota(400) = 40")
check(SelectionPlanner.quota(for: 570) == 40, "quota(570) = 40")

// 2) 2026년 570장 (월별 40~60장) + 캡처/문서 30장 + 중복 10장
let counts570 = [40, 45, 50, 55, 60, 55, 50, 45, 40, 45, 45, 40]
check(counts570.reduce(0, +) == 570, "테스트 데이터 합계 570장")

let year570 = makeYear(counts570, filtered: 30, duplicates: 10)
let result570 = SelectionPlanner.recommend(candidates: year570)
let picked570 = result570.filter { $0.isPicked }

check(picked570.count == 40, "570장 → 40장 추천 (실제 \(picked570.count))")
check(!picked570.contains { $0.flag.isFilteredOut }, "캡처·문서·중복은 추천에서 빠짐")

var perMonth: [Int: Int] = [:]
for item in picked570 { perMonth[item.month, default: 0] += 1 }
check(perMonth.keys.count == 12, "12개 달 모두에서 골랐음")
check(perMonth.values.allSatisfy { $0 >= 1 }, "달마다 최소 1장")
for month in 1...12 {
    let taken = perMonth[month] ?? 0
    if taken > counts570[month - 1] {
        check(false, "\(month)월 배분이 그 달 사진 수를 넘음 (\(taken) > \(counts570[month - 1]))")
    }
}
check(perMonth.values.reduce(0, +) == picked570.count, "달별 합계 = 추천 총수")
check((perMonth[6] ?? 0) >= (perMonth[1] ?? 0), "사진 많은 6월이 적은 1월보다 많이 담김")
check(picked570.allSatisfy { !$0.reason.isEmpty && $0.reason.contains("월") }, "추천 이유가 사진마다 한 줄씩 있음")
check(picked570.contains { $0.reason.contains("대표") }, "달마다 대표 사진 표시가 있음")

// 3) 작은 해 / 한 달 몰림 / 빈 해
let year95 = makeYear([8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 7])
let picked95 = SelectionPlanner.recommend(candidates: year95).filter { $0.isPicked }
check(picked95.count == 20, "95장(100장 미만) → 20장 (실제 \(picked95.count))")

let year12 = makeYear(Array(repeating: 1, count: 12))
let picked12 = SelectionPlanner.recommend(candidates: year12).filter { $0.isPicked }
check(picked12.count == 12, "달마다 1장뿐인 해 → 있는 12장 전부")
check(Set(picked12.map { $0.month }).count == 12, "12개 달 모두 포함")

let yearOneMonth = makeYear([0, 0, 30, 0, 0, 0, 0, 0, 0, 0, 0, 0])
let pickedOneMonth = SelectionPlanner.recommend(candidates: yearOneMonth).filter { $0.isPicked }
check(pickedOneMonth.count == 20, "한 달에만 30장 → 20장 (실제 \(pickedOneMonth.count))")
check(pickedOneMonth.allSatisfy { $0.month == 3 }, "그 달에서만 골랐음")

let empty = SelectionPlanner.recommend(candidates: [])
check(empty.isEmpty, "빈 사진 목록에서도 죽지 않음")

let allScreens = SelectionPlanner.recommend(candidates: makeYear([0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0], filtered: 25))
check(allScreens.filter { $0.isPicked }.isEmpty, "전부 캡처·문서면 추천 0장")

let picked400 = SelectionPlanner.recommend(candidates: makeYear(Array(repeating: 34, count: 12), year: 2025)).filter { $0.isPicked }
check(picked400.count == 40, "400장 이상(408장) → 40장 (실제 \(picked400.count))")

// 4) 페이지 나누기 (570장 추천 결과)
let pages570 = SelectionPlanner.buildPages(picked: picked570)
check(pages570.first?.isCover == true, "첫 페이지는 표지")
check(pages570.first?.ids.count == 1, "표지는 1장")
check(pages570.dropFirst().allSatisfy { $0.ids.count >= 1 && $0.ids.count <= 4 }, "본문 페이지는 1~4장")
check(pages570.dropFirst().allSatisfy { !$0.isCover }, "본문에 표지 플래그 없음")

let bodyIDs = pages570.dropFirst().flatMap { $0.ids }
check(bodyIDs.count == picked570.count - 1, "표지 1장을 뺀 나머지가 모두 페이지에 들어감 (\(bodyIDs.count) / \(picked570.count - 1))")
check(Set(bodyIDs).count == bodyIDs.count, "같은 사진이 두 페이지에 나오지 않음")
check(Set(bodyIDs).union(Set(pages570[0].ids)) == Set(picked570.map { $0.id }), "고른 사진 id 집합과 페이지 id 집합이 일치")

var monthsInOrder = true
var previousMonth = 0
for page in pages570.dropFirst() {
    if page.month < previousMonth { monthsInOrder = false }
    previousMonth = page.month
}
check(monthsInOrder, "페이지가 월 순서대로")

let best = picked570.max { $0.quality < $1.quality }
check(best != nil && pages570[0].ids[0] == best!.id, "표지 사진은 가장 잘 나온 사진")

// 5) 1장 / 4장 경계
let single = SelectionPlanner.buildPages(picked: Array(picked570.prefix(1)))
check(single.count == 1, "1장이면 표지 한 장만")

let sameMonth = SelectionPlanner.recommend(candidates: makeYear([4, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0])).filter { $0.isPicked }
check(sameMonth.count == 4, "한 달 4장이면 4장 모두 추천")
let four = SelectionPlanner.buildPages(picked: sameMonth)
check(four.count == 2, "한 달 4장이면 표지 + 3장 한 페이지 (실제 \(four.count)페이지)")
check(four[1].ids.count == 3, "4장 중 표지 1장을 뺀 3장이 한 페이지")

let sameMonth14 = SelectionPlanner.recommend(candidates: makeYear([14, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0])).filter { $0.isPicked }
let pageOf14 = SelectionPlanner.buildPages(picked: sameMonth14)
let body14 = pageOf14.dropFirst()
check(sameMonth14.count == 14, "한 달 14장이면 14장 모두 추천")
check(body14.flatMap { $0.ids }.count == 13, "표지 1장을 뺀 13장이 본문에 (\(body14.flatMap { $0.ids }.count))")
check(body14.allSatisfy { $0.ids.count >= 1 && $0.ids.count <= 4 }, "14장 달도 페이지 1~4장")
check(body14.count == 5, "14장 달은 5페이지 (실제 \(body14.count))")

// 6) 다른 해에서도 같은 규칙
let pages2025 = SelectionPlanner.buildPages(picked: picked400)
check(pages2025.dropFirst().allSatisfy { $0.ids.count <= 4 }, "2025년 앨범도 페이지 4장 이하")
check(pages2025.count >= 2, "2025년 앨범에 본문 페이지가 있음")

print("")
print("검사 \(checks)개 · 실패 \(failures)개")
print(failures == 0 ? "RESULT=PASS" : "RESULT=FAIL")
