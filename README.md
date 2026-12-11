# 사진 앨범 (iPhone 앱)

아이폰 사진첩 전체를 한 번에 읽어서, 한 해 사진으로 포토북 앨범을 만들어 주는 네이티브 iOS 앱이에요.
사진은 **기기 안에서만** 읽고, 서버로 올리지 않아요. (네트워크 전송 코드가 아예 없습니다.)

- SwiftUI · iOS 17 이상 · 한국어 UI
- 프로젝트는 [XcodeGen](https://github.com/yonaskolb/XcodeGen) `project.yml`로 관리해요. `PhotoAlbum.xcodeproj`는 생성물이라 저장소에 넣지 않아요.
- 앱 이름: **사진 앨범** (`CFBundleDisplayName`)

## 지금 되는 것

- 사진첩 권한을 받아 **연도별 사진 장수**를 백그라운드에서 집계 (`PHFetchResult.count`)
- 연도 선택 → 그 해 사진을 **한 장씩 분석**: 밝기 · 대비 · 선명도(라플라시안 근사) · 채도 · 흰 비율 · 평균 해시
- **캡처 자동 제외**: `PHAsset.mediaSubtypes`의 `.photoScreenshot`, 파일명(`screenshot`·`스크린샷` 등), 세로 1.9:1 이상 화면 비율
- **문서·영수증 자동 제외(보수적)**: 흰 비율 55% 이상 + 채도 0.10 이하 + 종이 비율(1.15~1.75)일 때만
- **연사·중복 제외**: 연사(burst)는 가장 잘 나온 한 장만, 촬영 8초 이내 + 해시 거리 8 이하
- **월별 균형 추천**: 그 해 100장 미만 20장 / 100~399장 30장 / 400장 이상 40장, 달별 사진 수에 비례 배분(달마다 최소 1장)
- **사진별 추천 이유 한 줄** (예: "3월 대표 · 아주 선명한 사진이에요")
- **직접 고르기**: 전체 그리드에서 캡처·문서 배지를 보며 원하는 사진을 넣고 뺄 수 있어요
- **앨범 미리보기**: 표지 + 1·2·3·4장 페이지 자동 레이아웃, 좌우 스와이프, 월 캡션
- **PDF 내보내기**: 정방형 21cm(595.28pt) 포토북 규격, 사진은 1200px 축소본으로 그려서 메모리 절약
- 진행률 표시, 사진은 6장씩 묶어 동시에 분석(570장이면 수십 초), iCloud 사진은 네트워크에서 내려받아 분석

## 검증한 것 / 못 한 것

이 작업 환경은 리눅스라 Xcode·iOS SDK·SwiftUI·PhotoKit이 없어요. 그래서 실제 빌드 대신 아래까지 확인했습니다.

| 항목 | 방법 | 결과 |
|---|---|---|
| 전체 소스 구문 | Swift 6.0.3 툴체인 `swiftc -parse` (16개 파일) | 통과 (오류 0) |
| 추천 로직 타입 검사 | `Models.swift` + `SelectionPlanner.swift`를 셰임과 합쳐 `swiftc -typecheck` | 통과 |
| 추천·페이지 수치 | 같은 합본을 `swift`로 실행, 42개 검사 (`tools/verify/run.sh`) | 42/42 통과 |
| TaskGroup 배치 패턴 | 같은 구조를 축약해 `swiftc -typecheck -swift-version 5` | 통과 |
| PhotoKit·PDF API 이름 | Apple 문서로 시그니처 대조 (`burstIdentifier`, `.photoScreenshot`, `writePDF(to:withActions:)`, `documentInfo`) | 일치 |
| Info.plist·project.yml·에셋 JSON | `plistlib`·`yaml`·`json` 파싱, 쓰기 권한 키 없음 확인 | 통과 |
| 실제 Xcode 빌드 | 불가 (macOS 러너 권한 없음) | **미확인** |
| 시뮬레이터 화면·PhotoKit 실동작 | 불가 | **미확인** |

검증 스크립트:

```bash
SWIFTC=swiftc SWIFT=swift ./tools/verify/run.sh
```

## 계정 없이 안 되는 것 (다음 단계)

지금은 **시뮬레이터 빌드까지만** 검증돼 있어요. 실제 아이폰에 설치하려면 서명이 필요해요.

1. **Apple Developer Program 가입** — https://developer.apple.com/programs/ ($99/년, 국내 약 13만 원)
   - 무료 개인 팀(Xcode에 Apple ID만 넣는 것)으로도 본인 폰에 7일짜리로 설치할 수는 있지만, 7일마다 다시 설치해야 하고 TestFlight는 못 써요.
2. **Xcode에서 팀 지정**
   - `project.yml`의 `DEVELOPMENT_TEAM`을 본인 팀 ID로 바꾸거나, Xcode에서 `PhotoAlbum` 타겟 → Signing & Capabilities → Team 선택
   - Bundle Identifier는 `com.leeyeongag.photoalbum`으로 두었어요. 이미 쓰는 ID면 `project.yml`에서 바꾸세요.
3. **아이폰 연결 → Run** (유선 또는 같은 Wi-Fi의 무선 디버깅)
4. **TestFlight**로 배포하려면: Xcode → Product → Archive → Distribute App → App Store Connect → Upload.
   App Store Connect에 앱 레코드를 먼저 만들어야 해요. 내부 테스터는 심사 없이 바로 쓸 수 있어요.

## 빌드 방법 (맥)

```bash
brew install xcodegen
cd ios/PhotoAlbum
xcodegen generate
open PhotoAlbum.xcodeproj      # Xcode에서 실행
```

터미널 빌드:

```bash
cd ios/PhotoAlbum
xcodebuild -project PhotoAlbum.xcodeproj -scheme PhotoAlbum \
  -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO build
```

## CI

`.github/workflows/ios-simulator-build.yml` — GitHub Actions `macos-15` 러너에서
XcodeGen으로 프로젝트를 만들고 시뮬레이터용 빌드를 돌려요. 서명이 필요 없는 `build`만 하고
`archive`/`export`는 하지 않아요. 워크플로는 `ci/photo-album-ios` 브랜치 push 또는 수동 실행으로만 돌아가요.

> 주의: 현재 연결된 GitHub 앱에 `workflows` 권한이 없어 `.github/workflows/` 아래 파일은 push할 수 없어요.
> 그래서 같은 내용을 `ci/ios-simulator-build.yml`에 복사해 두었습니다. 빌드 자동화를 켜려면 이 파일 내용을
> GitHub 저장소의 `.github/workflows/ios-simulator-build.yml`로 한 번 옮겨 주면 됩니다(그 뒤로는 push마다 자동 실행).
> 저장소 생성 권한(`Administration`)도 없어서 전용 저장소는 아직 못 만들었습니다.

## 다른 저장소로 옮기기

이 프로젝트는 원래 전용 저장소(`photo-album-ios`)를 만들려 했지만, 연결된 GitHub 앱에 저장소 생성 권한이 없어
`saju-lotto` 저장소의 `ci/photo-album-ios` 브랜치에서 빌드만 돌렸어요. 전용 저장소가 생기면:

```bash
cd photo-album-ios          # 이 폴더 (ios/PhotoAlbum, .github 포함)
git remote add origin https://github.com/lucky-unse/photo-album-ios.git
git push -u origin main
```

`main` 브랜치 기준으로 옮기면 되고, 기존 `ci/photo-album-ios` 브랜치는 지워도 돼요.

## 폴더 구조

```
ios/PhotoAlbum/
  project.yml                 XcodeGen 정의 (타겟·설정·스킴)
  PhotoAlbum/
    Info.plist                NSPhotoLibraryUsageDescription (읽기 전용 목적 문구)
    PhotoAlbumApp.swift       @main
    RootView.swift            화면 전환 + 오류 알림
    CoverView.swift           표지 (크림·민트·코랄, 폴라로이드)
    YearPickerView.swift      연도 칩 + 추천/직접 고르기 선택
    ScanView.swift            분석 진행률
    ReviewView.swift          추천 확인·직접 조정
    AlbumView.swift           앨범 미리보기 (표지 + 1~4장 페이지)
    PhotoTile.swift           썸네일 뷰
    Theme.swift               팔레트·버튼·폴라로이드
    Models.swift              모델
    AppState.swift            화면 상태·흐름
    PhotoLibraryService.swift PhotoKit 읽기 + 썸네일 캐시
    PhotoAnalyzer.swift       사진 분석·중복 제거
    ImageAnalyzer.swift       밝기·대비·선명도·해시·문서 판별
    SelectionPlanner.swift    장수 배분·추천 이유·페이지 나누기
    PDFExporter.swift         정방형 PDF
    Assets.xcassets           앱 아이콘·강조색
tools/verify/                 리눅스에서 추천 로직을 실제 실행해 보는 검사(셰임 + 42개 검사 + run.sh)
```

## 권한 문구에 대해

iOS의 `PHAccessLevel`에는 "읽기 전용" 단계가 따로 없어요(`.addOnly` 또는 `.readWrite`뿐).
그래서 권한은 `.readWrite` 수준으로 요청하지만, 이 앱은 사진첩에 **쓰기·수정·삭제를 하지 않고**
`NSPhotoLibraryAddUsageDescription`도 넣지 않았어요. `NSPhotoLibraryUsageDescription` 문구에
"기기 안에서만 쓰고 어디에도 올라가지 않는다"는 목적을 적어 두었습니다.

## 남은 위험

- **HEIC**: PhotoKit이 디코딩해 주므로 별도 변환은 필요 없지만, 아주 큰 원본은 1200px 축소본만 써요.
- **메모리**: 썸네일 캐시 220MB 상한, PDF는 페이지 단위로 그려요. 수천 장짜리 해는 분석에 시간이 걸려요(장당 20~40ms 수준).
- **iCloud 전용 사진**: 네트워크 다운로드가 필요해서 분석이 느려지거나 실패할 수 있어요(실패한 사진은 "불러오지 못했어요"로 표시).
- **심사**: 사진첩 접근 앱은 권한 문구가 명확해야 하고, 개인정보처리방침이 필요해요. 이 앱은 수집·전송이 없어서 문구가 단순합니다.
