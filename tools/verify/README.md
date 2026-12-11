# 검증 도구 (리눅스)

이 상자에는 Xcode·iOS SDK가 없어서 앱 전체를 빌드할 수 없습니다. 대신 **순수 로직**인
`Models.swift` + `SelectionPlanner.swift`를 리눅스 Swift 6 툴체인으로 실제 타입 검사하고 실행해
장수 배분·월별 균형·페이지 나누기를 수치로 확인합니다.

```bash
# Swift 6.0.3 리눅스 툴체인이 PATH에 있다고 가정
SWIFTC=swiftc SWIFT=swift ./tools/verify/run.sh
```

동작 방식:

1. `Shims.swift` (Foundation의 `Date`·`UUID` 대신 쓰는 최소 타입)
2. `Models.swift` 에서 `import Foundation` 한 줄만 제거
3. `SelectionPlanner.swift` 에서 `import Foundation` 한 줄만 제거
4. `PlannerTests.swift` 를 붙여 하나의 스크립트로 만듦
5. `swiftc -typecheck` 로 타입 검사 → `swift` 로 실행 (42개 검사)

## 이 검사가 보장하는 것

- 권장 장수 경계(99/100/399/400장)
- 570장 해에서 정확히 40장, 12개 달 모두 최소 1장, 달별 사진 수를 넘지 않음
- 캡처·문서·중복 분류가 추천에서 빠짐
- 사진별 추천 이유가 비어 있지 않음, 달마다 대표 표시
- 표지 1장 + 본문 페이지 1~4장, 사진 중복 없음, 월 순서, 표지 = 최고 품질
- 작은 달(4장 이하)은 한 페이지로 묶임

## 보장하지 않는 것

- SwiftUI 화면이 실제로 그려지는지
- PhotoKit 권한·썸네일 요청·iCloud 다운로드의 실동작
- PDF 렌더링 결과
- 위 API들의 시그니처는 Apple 문서로 대조했지만, 컴파일러가 확인한 것은 아닙니다.
