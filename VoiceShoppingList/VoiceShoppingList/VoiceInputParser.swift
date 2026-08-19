import Foundation

/// 음성 인식 결과 문장에서 쇼핑 항목들을 뽑아낸다.
///
/// 예: "우유하고 계란이랑 아기 기저귀 2팩 사줘"
///  → [우유, 계란, 아기, 기저귀(2팩)] 가 아니라 연결어 기준으로
///  → [우유, 계란, 아기 기저귀(2팩)]
enum VoiceInputParser {

    struct ParsedItem: Equatable {
        var name: String
        var quantity: String?
    }

    /// 단어 끝에 붙어 항목 경계를 만드는 연결어 (우유"하고", 계란"이랑")
    private static let connectorSuffixes = ["하고", "이랑", "랑"]

    /// 단독으로 쓰였을 때 경계가 되는 단어
    private static let separatorWords: Set<String> = ["그리고", "및", "또", "또한", "또는", ","]

    /// 목록에 넣지 않는 명령/군더더기 단어
    private static let commandWords: Set<String> = [
        "사줘", "사야지", "사야해", "사야돼", "사야", "사자", "살래", "살게", "살거야",
        "추가", "추가해", "추가해줘", "넣어줘", "넣어", "담아줘", "담아",
        "필요해", "필요", "좀", "장바구니에", "쇼핑목록에", "목록에", "해줘", "주세요"
    ]

    private static let numeralWords: Set<String> = [
        "한", "두", "세", "네", "다섯", "여섯", "일곱", "여덟", "아홉", "열"
    ]

    private static let unitWords: Set<String> = [
        "개", "병", "팩", "봉지", "봉", "묶음", "통", "캔", "판", "박스", "상자",
        "리터", "킬로", "kg", "g", "ml", "l", "포기", "단", "마리", "장", "줄"
    ]

    static func parse(_ transcript: String) -> [ParsedItem] {
        // 쉼표를 독립 토큰으로 분리
        let prepared = transcript
            .replacingOccurrences(of: ",", with: " , ")
            .replacingOccurrences(of: "、", with: " , ")
        var tokens = prepared
            .split(whereSeparator: { $0.isWhitespace })
            .map(String.init)

        var items: [ParsedItem] = []
        var currentWords: [String] = []

        func closeCurrent() {
            let name = currentWords.joined(separator: " ")
                .trimmingCharacters(in: .whitespacesAndNewlines)
            currentWords = []
            guard !name.isEmpty else { return }
            items.append(ParsedItem(name: stripObjectParticle(name)))
        }

        var index = 0
        while index < tokens.count {
            let token = tokens[index]
            defer { index += 1 }

            if separatorWords.contains(token) {
                closeCurrent()
                continue
            }
            if commandWords.contains(token) {
                closeCurrent()
                continue
            }

            // 수량: "2개", "두 개", "1 리터" 등 → 직전 항목에 붙인다
            if let quantity = quantityToken(token) {
                attachQuantity(quantity, to: &items, current: &currentWords)
                continue
            }
            if isNumeral(token), index + 1 < tokens.count, unitWords.contains(tokens[index + 1]) {
                attachQuantity(token + tokens[index + 1], to: &items, current: &currentWords)
                index += 1
                continue
            }

            // 연결어 접미사: "우유하고" → "우유" + 경계
            var handled = false
            for suffix in connectorSuffixes {
                if token.count > suffix.count, token.hasSuffix(suffix) {
                    currentWords.append(String(token.dropLast(suffix.count)))
                    closeCurrent()
                    handled = true
                    break
                }
            }
            if handled { continue }

            currentWords.append(token)
        }
        closeCurrent()

        // 빈 이름·중복 제거
        var seen = Set<String>()
        return items.filter { item in
            let key = RecommendationEngine.normalize(item.name)
            guard !key.isEmpty, !seen.contains(key) else { return false }
            seen.insert(key)
            return true
        }
    }

    /// "우유를" → "우유", "계란을" → "계란"
    private static func stripObjectParticle(_ name: String) -> String {
        guard name.count >= 2 else { return name }
        if name.hasSuffix("을") || name.hasSuffix("를") {
            return String(name.dropLast())
        }
        return name
    }

    private static func isNumeral(_ token: String) -> Bool {
        numeralWords.contains(token) || Int(token) != nil
    }

    /// "2개", "3팩", "500ml"처럼 숫자+단위가 붙은 토큰인지 판별
    private static func quantityToken(_ token: String) -> String? {
        let digits = token.prefix(while: { $0.isNumber })
        guard !digits.isEmpty else {
            // "두개"처럼 우리말 수사+단위가 붙은 경우
            for numeral in numeralWords {
                if token.hasPrefix(numeral), unitWords.contains(String(token.dropFirst(numeral.count))) {
                    return token
                }
            }
            return nil
        }
        let rest = String(token.dropFirst(digits.count)).lowercased()
        if rest.isEmpty || unitWords.contains(rest) {
            return token
        }
        return nil
    }

    private static func attachQuantity(
        _ quantity: String,
        to items: inout [ParsedItem],
        current: inout [String]
    ) {
        if !current.isEmpty {
            // 아직 진행 중인 항목의 수량 → 항목을 닫으면서 수량 지정
            let name = current.joined(separator: " ")
            current = []
            items.append(ParsedItem(name: stripObjectParticle(name), quantity: quantity))
        } else if !items.isEmpty {
            items[items.count - 1].quantity = quantity
        }
        // 항목 없이 수량만 나온 경우는 무시
    }
}
