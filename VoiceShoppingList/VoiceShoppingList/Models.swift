import Foundation

/// 쇼핑 목록의 한 항목.
struct ShoppingItem: Identifiable, Codable, Equatable {
    var id = UUID()
    var name: String
    var quantity: String?
    var isChecked = false
    var createdAt = Date()

    var displayName: String {
        if let quantity, !quantity.isEmpty {
            return "\(name) \(quantity)"
        }
        return name
    }
}

/// 추천 목록의 한 항목. 구매 이력에서 계산된다.
struct Recommendation: Identifiable, Equatable {
    var id: String { name }
    let name: String
    /// 지금까지 구매한 횟수.
    let purchaseCount: Int
    /// 평균 재구매 주기(일). 2회 이상 구매한 항목에만 존재.
    let averageIntervalDays: Double?
    /// 주기상 다시 살 때가 됐는지 여부. true인 항목이 최우선으로 노출된다.
    let isDue: Bool

    var reason: String {
        if let days = averageIntervalDays, isDue {
            return "보통 \(Int(days.rounded()))일마다 구매 · 다시 살 때가 됐어요"
        }
        if let days = averageIntervalDays {
            return "보통 \(Int(days.rounded()))일마다 구매"
        }
        return "지금까지 \(purchaseCount)번 구매"
    }
}
