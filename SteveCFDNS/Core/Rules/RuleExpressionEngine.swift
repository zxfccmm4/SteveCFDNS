import Foundation

/// Pure expression builder/parser for Cloudflare Ruleset conditions.
/// Kept free of SwiftUI so the round-trip behavior is unit-testable.
nonisolated enum RuleExpressionEngine {

    /// Builds a Cloudflare expression string from condition rows.
    /// Rows with an empty value are ignored; empty input yields an empty string.
    static func buildExpression(from rows: [RuleConditionRow]) -> String {
        let validRows = rows.filter { !$0.value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        guard !validRows.isEmpty else { return "" }

        var chunks: [String] = []
        for (index, row) in validRows.enumerated() {
            let value = row.value.trimmingCharacters(in: .whitespacesAndNewlines)
            let field = RuleConditionField(rawValue: row.field) ?? .host
            let op = RuleConditionOperator(rawValue: row.op) ?? .eq

            let clause = "\(field.expressionField) \(op.rawValue) \(literal(for: field, op: op, value: value))"
            if index == 0 {
                chunks.append(clause)
            } else {
                chunks.append("\(row.join.lowercased() == "or" ? "or" : "and") \(clause)")
            }
        }

        return chunks.joined(separator: " ")
    }

    /// Parses an expression into condition rows. Returns nil for malformed input.
    static func parseExpression(_ expression: String) -> [RuleConditionRow]? {
        let trimmed = expression.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return [RuleConditionRow()] }

        let parts = splitTopLevel(trimmed)
        guard !parts.isEmpty else { return nil }

        var rows: [RuleConditionRow] = []
        for (index, part) in parts.enumerated() {
            guard let clause = parseClause(part.clause) else { return nil }
            let join = index == 0 ? "and" : part.join
            rows.append(
                RuleConditionRow(
                    join: join,
                    field: clause.field.rawValue,
                    op: clause.op.rawValue,
                    value: clause.value
                )
            )
        }

        return rows.isEmpty ? nil : rows
    }

    // MARK: - Splitting

    private static func splitTopLevel(_ expression: String) -> [(join: String, clause: String)] {
        var results: [(join: String, clause: String)] = []
        var current = ""
        var inQuotes = false
        var escape = false
        var level = 0
        var pendingJoin = "and"
        let characters = Array(expression)
        var index = 0

        while index < characters.count {
            let char = characters[index]

            if escape {
                current.append(char)
                escape = false
                index += 1
                continue
            }

            if char == "\\" {
                current.append(char)
                escape = true
                index += 1
                continue
            }

            if char == "\"" {
                inQuotes.toggle()
                current.append(char)
                index += 1
                continue
            }

            if !inQuotes {
                if char == "(" {
                    level += 1
                } else if char == ")" {
                    level = max(0, level - 1)
                }

                if level == 0 {
                    if hasKeyword(characters, start: index, keyword: " and ") {
                        appendClause(&results, current: &current, join: &pendingJoin, joinWord: "and")
                        index += 5
                        continue
                    }

                    if hasKeyword(characters, start: index, keyword: " or ") {
                        appendClause(&results, current: &current, join: &pendingJoin, joinWord: "or")
                        index += 4
                        continue
                    }
                }
            }

            current.append(char)
            index += 1
        }

        let tail = current.trimmingCharacters(in: .whitespacesAndNewlines)
        if !tail.isEmpty {
            results.append((join: pendingJoin, clause: tail))
        }

        return results
    }

    private static func appendClause(
        _ results: inout [(join: String, clause: String)],
        current: inout String,
        join: inout String,
        joinWord: String
    ) {
        let clause = current.trimmingCharacters(in: .whitespacesAndNewlines)
        if !clause.isEmpty {
            results.append((join: join, clause: clause))
        }
        current = ""
        join = joinWord
    }

    private static func hasKeyword(_ chars: [Character], start: Int, keyword: String) -> Bool {
        let keywordChars = Array(keyword)
        guard start + keywordChars.count <= chars.count else { return false }
        for offset in 0..<keywordChars.count {
            if chars[start + offset] != keywordChars[offset] {
                return false
            }
        }
        return true
    }

    // MARK: - Clause parsing

    private static func parseClause(_ rawClause: String) -> (field: RuleConditionField, op: RuleConditionOperator, value: String)? {
        var clause = rawClause.trimmingCharacters(in: .whitespacesAndNewlines)
        if clause.hasPrefix("(") && clause.hasSuffix(")") {
            clause.removeFirst()
            clause.removeLast()
            clause = clause.trimmingCharacters(in: .whitespacesAndNewlines)
        }

        let components = clause.split(separator: " ", maxSplits: 2, omittingEmptySubsequences: true)
        guard components.count == 3 else { return nil }

        let fieldRaw = String(components[0])
        let opRaw = String(components[1])
        var valueRaw = String(components[2]).trimmingCharacters(in: .whitespacesAndNewlines)

        guard let field = RuleConditionField(rawValue: fieldRaw),
              let op = RuleConditionOperator(rawValue: opRaw),
              RuleConditionOperator.options(for: fieldRaw).contains(op)
        else {
            return nil
        }

        if op == .in {
            guard valueRaw.hasPrefix("{"), valueRaw.hasSuffix("}") else { return nil }
            valueRaw.removeFirst()
            valueRaw.removeLast()
            valueRaw = valueRaw.trimmingCharacters(in: .whitespacesAndNewlines)
            if field == .sourceIP {
                return (field, op, valueRaw)
            }
            let values = valueRaw
                .split(separator: "\"")
                .map(String.init)
                .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                .filter { !$0.isEmpty }
            return (field, op, values.joined(separator: " "))
        }

        if field == .sourceIP {
            return (field, op, valueRaw)
        }

        if valueRaw.hasPrefix("\"") && valueRaw.hasSuffix("\"") && valueRaw.count >= 2 {
            valueRaw.removeFirst()
            valueRaw.removeLast()
            valueRaw = valueRaw
                .replacingOccurrences(of: "\\\"", with: "\"")
                .replacingOccurrences(of: "\\\\", with: "\\")
        }

        return (field, op, valueRaw)
    }

    // MARK: - Literals

    private static func literal(for field: RuleConditionField, op: RuleConditionOperator, value: String) -> String {
        if op == .in {
            if value.hasPrefix("{") && value.hasSuffix("}") {
                return value
            }

            if field == .sourceIP {
                let tokens = sourceIPListTokens(from: value)
                guard !tokens.isEmpty else { return "{}" }
                return "{\(tokens.joined(separator: " "))}"
            }

            return "{\"\(escaped(value))\"}"
        }

        if field == .sourceIP && (op == .eq || op == .ne) {
            return value
        }

        return "\"\(escaped(value))\""
    }

    private static func escaped(_ raw: String) -> String {
        raw
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")
    }

    static func sourceIPListTokens(from raw: String) -> [String] {
        let normalized = raw
            .replacingOccurrences(of: "{", with: "")
            .replacingOccurrences(of: "}", with: "")
            .replacingOccurrences(of: ",", with: " ")

        return normalized
            .split(whereSeparator: { $0.isWhitespace })
            .map(String.init)
            .filter { !$0.isEmpty }
    }
}
