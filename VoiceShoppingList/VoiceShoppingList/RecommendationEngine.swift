import Foundation

/// 구매 이력([항목 이름: 구매 날짜들])을 바탕으로 추천 목록을 만든다.
///
/// 우선순위:
/// 1. 주기적으로 구매하는 항목 중 재구매 시점이 돌아온 것 (계란, 기저귀처럼
///    일정 간격으로 다시 사는 소모품) — 항상 맨 위에 노출
/// 2. 나머지는 구매 횟수가 많은 순 → 최근에 산 순
enum RecommendationEngine {

    /// 평균 주기의 이 비율만큼 지났으면 "다시 살 때"로 판단한다.
    /// (주기가 완전히 지나기 조금 전부터 미리 추천해 주는 게 실용적이다.)
    private static let dueThreshold = 0.8

    static func recommendations(
        history: [String: [Date]],
        excluding currentNames: [String],
        now: Date = Date(),
        limit: Int = 10
    ) -> [Recommendation] {
        let excluded = Set(currentNames.map(normalize))

        var results: [Recommendation] = []
        for (name, dates) in history {
            guard !dates.isEmpty, !excluded.contains(normalize(name)) else { continue }
            let sorted = dates.sorted()
            let count = sorted.count

            var averageInterval: Double?
            var isDue = false
            if count >= 2 {
                let totalSpan = sorted.last!.timeIntervalSince(sorted.first!)
                let avg = totalSpan / Double(count - 1)
                // 하루 미만 간격만 있는 경우(같은 날 여러 번 기록)는 주기로 보지 않는다.
                if avg >= 24 * 60 * 60 {
                    averageInterval = avg / (24 * 60 * 60)
                    let elapsed = now.timeIntervalSince(sorted.last!)
                    isDue = elapsed >= avg * dueThreshold
                }
            }

            results.append(Recommendation(
                name: name,
                purchaseCount: count,
                averageIntervalDays: averageInterval,
                isDue: isDue
            ))
        }

        let lastPurchase: (Recommendation) -> Date = { rec in
            history[rec.name]?.max() ?? .distantPast
        }

        return Array(
            results.sorted { a, b in
                // 1순위: 주기가 돌아온 항목
                if a.isDue != b.isDue { return a.isDue }
                // 2순위: 구매 횟수
                if a.purchaseCount != b.purchaseCount { return a.purchaseCount > b.purchaseCount }
                // 3순위: 최근 구매일
                return lastPurchase(a) > lastPurchase(b)
            }
            .prefix(limit)
        )
    }

    static func normalize(_ name: String) -> String {
        name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }
}
