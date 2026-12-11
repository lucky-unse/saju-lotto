import Combine
import Foundation
import Photos
import UIKit

@MainActor
final class AppState: ObservableObject {

    enum Route: Hashable {
        case cover
        case years
        case scan
        case review
        case album
    }

    @Published var route: Route = .cover
    @Published private(set) var authStatus: PHAuthorizationStatus = .notDetermined
    @Published private(set) var years: [LibraryYear] = []
    @Published var selectedYear: Int = 0
    @Published private(set) var candidates: [PhotoCandidate] = []
    @Published private(set) var progress = ScanProgress()
    @Published private(set) var pages: [AlbumPage] = []
    @Published var mode: SelectionMode = .recommended
    @Published var errorMessage: String?
    @Published private(set) var isPreparing = false
    @Published private(set) var isExportingPDF = false
    @Published var pdfURL: URL?

    private var isAnalyzing = false
    private var recommendedIDs: Set<String> = []

    var pickedCount: Int {
        candidates.reduce(0) { $0 + ($1.isPicked ? 1 : 0) }
    }

    var filteredCount: Int {
        candidates.filter { $0.flag.isFilteredOut }.count
    }

    var yearCount: Int {
        years.first(where: { $0.year == selectedYear })?.count ?? 0
    }

    var isLimitedAccess: Bool {
        authStatus == .limited
    }

    // MARK: - 사진첩 열기

    func bootstrap() async {
        authStatus = PhotoLibraryService.currentStatus()
        if authStatus == .authorized || authStatus == .limited {
            await loadYears()
        }
    }

    func startFlow() async {
        guard !isPreparing else { return }
        isPreparing = true
        defer { isPreparing = false }

        let status = await PhotoLibraryService.requestAccess()
        authStatus = status

        switch status {
        case .authorized, .limited:
            await loadYears()
            if years.isEmpty {
                errorMessage = "사진첩에서 사진을 찾지 못했어요. 사진이 이 기기에 있는지 확인해 주세요."
            } else {
                route = .years
            }
        case .denied, .restricted:
            errorMessage = "사진첩 접근이 꺼져 있어요. 아이폰 설정 > 사진 앨범에서 사진 접근을 허용해 주세요."
        default:
            errorMessage = "사진첩 접근을 허용해 주셔야 앨범을 만들 수 있어요."
        }
    }

    func startAlbum() async {
        if pages.isEmpty {
            await startFlow()
        } else {
            route = .album
        }
    }

    func loadYears() async {
        years = await PhotoLibraryService.years()
        if !years.contains(where: { $0.year == selectedYear }) {
            selectedYear = years.first?.year ?? 0
        }
    }

    // MARK: - 살펴보기

    func analyze(year: Int) async {
        guard !isAnalyzing, year > 0 else { return }
        isAnalyzing = true
        pdfURL = nil
        candidates = []
        pages = []
        route = .scan
        progress = ScanProgress(stage: .reading, done: 0, total: 0, note: "\(year)년 사진을 모으고 있어요")

        let assets = PhotoLibraryService.assets(in: year)
        guard !assets.isEmpty else {
            isAnalyzing = false
            errorMessage = "\(year)년 사진이 없어요."
            route = .years
            return
        }
        PhotoStore.shared.register(assets)

        progress = ScanProgress(
            stage: .analyzing,
            done: 0,
            total: assets.count,
            note: "밝기와 선명도를 보고 캡처·문서를 걸러내고 있어요"
        )

        var results: [PhotoCandidate] = []
        results.reserveCapacity(assets.count)

        // 여섯 장씩 묶어 동시에 살펴봐요. 사진이 수천 장이어도 화면이 멈추지 않게
        // 묶음마다 진행률을 갱신하고 메인 액터에 자리를 내줍니다.
        let batchSize = 6
        var start = 0
        while start < assets.count {
            let end = min(start + batchSize, assets.count)
            let batch = Array(assets[start..<end])

            let batchResults = await withTaskGroup(of: PhotoCandidate.self) { group -> [PhotoCandidate] in
                for asset in batch {
                    group.addTask {
                        await PhotoAnalyzer.candidate(for: asset)
                    }
                }
                var collected: [PhotoCandidate] = []
                for await candidate in group {
                    collected.append(candidate)
                }
                return collected
            }

            results.append(contentsOf: batchResults)
            progress.done = results.count
            start = end
            await Task.yield()
        }

        results.sort { $0.creationDate > $1.creationDate }

        progress.stage = .planning
        progress.note = "겹치는 사진을 정리하고 달마다 고르게 나누고 있어요"
        let marked = PhotoAnalyzer.markDuplicates(results)
        let recommended = SelectionPlanner.recommend(candidates: marked)
        recommendedIDs = Set(recommended.filter { $0.isPicked }.map { $0.id })
        candidates = recommended

        progress.stage = .done
        isAnalyzing = false
        route = .review
    }

    func toggle(id: String) {
        guard let index = candidates.firstIndex(where: { $0.id == id }) else { return }
        candidates[index].isPicked.toggle()
    }

    func applyRecommendation() {
        for index in candidates.indices {
            candidates[index].isPicked = recommendedIDs.contains(candidates[index].id)
        }
    }

    // MARK: - 앨범

    func makeAlbum() {
        let picked = candidates.filter { $0.isPicked }
        guard !picked.isEmpty else {
            errorMessage = "사진을 한 장 이상 담아 주세요."
            return
        }
        pages = SelectionPlanner.buildPages(picked: picked)
        pdfURL = nil
        route = .album
    }

    func exportPDF() async {
        guard !pages.isEmpty, !isExportingPDF else { return }
        isExportingPDF = true
        defer { isExportingPDF = false }

        if let url = await PDFExporter.makePDF(year: selectedYear, pages: pages) {
            pdfURL = url
        } else {
            errorMessage = "PDF를 만들지 못했어요. iCloud에만 있는 사진이 있으면 잠시 뒤 다시 해 보세요."
        }
    }

    func goHome() {
        route = .cover
        pages = []
        pdfURL = nil
    }

    func openSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        UIApplication.shared.open(url)
    }
}
