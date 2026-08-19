import Foundation
import Combine

/// 쇼핑 목록 + 구매 이력을 관리하고 JSON 파일로 저장한다.
@MainActor
final class ShoppingStore: ObservableObject {
    @Published private(set) var items: [ShoppingItem] = []
    /// 항목 이름 → 구매(체크 후 "구매 완료")한 날짜들
    @Published private(set) var purchaseHistory: [String: [Date]] = [:]

    private let itemsURL: URL
    private let historyURL: URL

    init() {
        let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        itemsURL = dir.appendingPathComponent("shopping-items.json")
        historyURL = dir.appendingPathComponent("purchase-history.json")
        load()
    }

    var recommendations: [Recommendation] {
        RecommendationEngine.recommendations(
            history: purchaseHistory,
            excluding: items.map(\.name)
        )
    }

    var checkedCount: Int { items.filter(\.isChecked).count }

    // MARK: - 목록 조작

    func add(name: String, quantity: String? = nil) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        let key = RecommendationEngine.normalize(trimmed)
        if let existing = items.firstIndex(where: { RecommendationEngine.normalize($0.name) == key }) {
            // 이미 있으면 수량만 갱신
            if let quantity { items[existing].quantity = quantity }
            return
        }
        items.append(ShoppingItem(name: trimmed, quantity: quantity))
        save()
    }

    func add(parsed: [VoiceInputParser.ParsedItem]) {
        for item in parsed {
            add(name: item.name, quantity: item.quantity)
        }
    }

    func toggle(_ item: ShoppingItem) {
        guard let index = items.firstIndex(where: { $0.id == item.id }) else { return }
        items[index].isChecked.toggle()
        save()
    }

    func remove(_ item: ShoppingItem) {
        items.removeAll { $0.id == item.id }
        save()
    }

    /// 체크된 항목들을 구매 이력에 기록하고 목록에서 제거한다.
    /// 이 이력이 추천 목록(특히 재구매 주기 계산)의 재료가 된다.
    func completePurchase() {
        let bought = items.filter(\.isChecked)
        guard !bought.isEmpty else { return }
        let now = Date()
        for item in bought {
            purchaseHistory[item.name, default: []].append(now)
        }
        items.removeAll(where: \.isChecked)
        save()
    }

    /// 추천 항목에서 이력 자체를 지우고 싶을 때 (더 이상 안 사는 물건 등)
    func removeFromHistory(_ name: String) {
        purchaseHistory.removeValue(forKey: name)
        save()
    }

    // MARK: - 저장/불러오기

    private func load() {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        if let data = try? Data(contentsOf: itemsURL),
           let decoded = try? decoder.decode([ShoppingItem].self, from: data) {
            items = decoded
        }
        if let data = try? Data(contentsOf: historyURL),
           let decoded = try? decoder.decode([String: [Date]].self, from: data) {
            purchaseHistory = decoded
        }
    }

    private func save() {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        if let data = try? encoder.encode(items) {
            try? data.write(to: itemsURL, options: .atomic)
        }
        if let data = try? encoder.encode(purchaseHistory) {
            try? data.write(to: historyURL, options: .atomic)
        }
    }
}
