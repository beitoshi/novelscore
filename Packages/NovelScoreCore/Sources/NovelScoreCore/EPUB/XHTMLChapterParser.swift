import Foundation

public enum XHTMLChapterParser {
    public struct ParsedContent: Sendable, Equatable {
        public let extractedTitle: String?
        public let blocks: [ReaderBlock]
        public let plainText: String
        public let wordCount: Int
    }

    public static func parse(html: String) -> ParsedContent {
        let stripped = stripNonContentBlocks(from: html)
        let docTitle = extractFirstTagText(tag: "title", in: html)

        var blocks: [ReaderBlock] = []
        var extractedTitle: String?

        var currentTag: String?
        var currentRuns: [StyledRun] = []
        var isItalic = false
        var isBold = false
        var isQuote = false
        var headingLevel: Int?

        func flushCurrentBlock() {
            let merged = mergeRuns(currentRuns)
            currentRuns.removeAll()
            let text = merged.map(\.text).joined().trimmingCharacters(in: .whitespacesAndNewlines)
            guard !text.isEmpty else {
                headingLevel = nil
                isQuote = false
                currentTag = nil
                return
            }

            if let level = headingLevel {
                if extractedTitle == nil {
                    extractedTitle = text
                }
                blocks.append(ReaderBlock(kind: .heading(level: level, text: text)))
            } else if isQuote {
                blocks.append(ReaderBlock(kind: .quote(runs: merged)))
            } else {
                blocks.append(ReaderBlock(kind: .paragraph(runs: merged)))
            }

            headingLevel = nil
            isQuote = false
            currentTag = nil
        }

        let tokens = tokenize(stripped)
        for token in tokens {
            switch token {
            case .text(let raw):
                let decoded = decodeEntities(raw)
                let collapsed = collapseWhitespace(decoded)
                if !collapsed.isEmpty {
                    if currentTag == nil {
                        currentTag = "p"
                    }
                    currentRuns.append(StyledRun(text: collapsed, isItalic: isItalic, isBold: isBold))
                }

            case .tag(let rawTag):
                let trimmed = rawTag.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !trimmed.isEmpty, !trimmed.hasPrefix("!") else { continue }

                let isClosing = trimmed.hasPrefix("/")
                let tagBody = isClosing ? String(trimmed.dropFirst()) : trimmed
                let tagName = tagBody.split(whereSeparator: { $0.isWhitespace || $0 == "/" }).first.map { String($0).lowercased() } ?? ""

                if isClosing {
                    switch tagName {
                    case "em", "i", "cite":
                        isItalic = false
                    case "strong", "b":
                        isBold = false
                    case "h1", "h2", "h3", "h4", "h5", "h6", "p", "blockquote", "li":
                        flushCurrentBlock()
                    case "div", "section", "article":
                        if !currentRuns.isEmpty {
                            flushCurrentBlock()
                        }
                    default:
                        break
                    }
                } else {
                    switch tagName {
                    case "em", "i", "cite":
                        isItalic = true
                    case "strong", "b":
                        isBold = true
                    case "br":
                        currentRuns.append(StyledRun(text: "\n", isItalic: isItalic, isBold: isBold))
                    case "hr":
                        flushCurrentBlock()
                        blocks.append(ReaderBlock(kind: .sceneBreak))
                    case "h1", "h2", "h3", "h4":
                        flushCurrentBlock()
                        currentTag = tagName
                        headingLevel = Int(tagName.dropFirst()) ?? 2
                    case "blockquote":
                        flushCurrentBlock()
                        currentTag = "blockquote"
                        isQuote = true
                    case "p", "li":
                        flushCurrentBlock()
                        currentTag = tagName
                    default:
                        break
                    }
                }
            }
        }

        flushCurrentBlock()

        let plainText = blocks.compactMap { block -> String? in
            switch block.kind {
            case .heading(_, let text):
                return text
            case .paragraph(let runs), .quote(let runs):
                return runs.map(\.text).joined()
            case .sceneBreak:
                return nil
            }
        }.joined(separator: "\n\n")

        let wordCount = plainText.split(whereSeparator: { $0.isWhitespace || $0.isNewline }).count
        let finalTitle = extractedTitle ?? docTitle?.trimmingCharacters(in: .whitespacesAndNewlines)

        return ParsedContent(
            extractedTitle: finalTitle?.isEmpty == true ? nil : finalTitle,
            blocks: blocks,
            plainText: plainText,
            wordCount: wordCount
        )
    }

    private enum Token {
        case tag(String)
        case text(String)
    }

    private static func tokenize(_ input: String) -> [Token] {
        var tokens: [Token] = []
        var current = ""
        var inTag = false

        for ch in input {
            if ch == "<" {
                if !current.isEmpty {
                    tokens.append(.text(current))
                    current = ""
                }
                inTag = true
            } else if ch == ">" && inTag {
                tokens.append(.tag(current))
                current = ""
                inTag = false
            } else {
                current.append(ch)
            }
        }
        if !current.isEmpty {
            tokens.append(inTag ? .tag(current) : .text(current))
        }
        return tokens
    }

    private static func stripNonContentBlocks(from html: String) -> String {
        var result = html
        for tag in ["head", "style", "script"] {
            while let startRange = result.range(of: "<\(tag)", options: [.caseInsensitive]),
                  let endRange = result.range(of: "</\(tag)>", options: [.caseInsensitive], range: startRange.lowerBound..<result.endIndex) {
                result.removeSubrange(startRange.lowerBound..<endRange.upperBound)
            }
        }
        return result
    }

    private static func extractFirstTagText(tag: String, in html: String) -> String? {
        guard let openRange = html.range(of: "<\(tag)[^>]*>", options: [.regularExpression, .caseInsensitive]),
              let closeRange = html.range(of: "</\(tag)>", options: [.caseInsensitive], range: openRange.upperBound..<html.endIndex) else {
            return nil
        }
        return decodeEntities(String(html[openRange.upperBound..<closeRange.lowerBound]))
    }

    private static func mergeRuns(_ runs: [StyledRun]) -> [StyledRun] {
        var merged: [StyledRun] = []
        for run in runs {
            guard !run.text.isEmpty else { continue }
            if let last = merged.last, last.isItalic == run.isItalic, last.isBold == run.isBold {
                merged[merged.count - 1].text += run.text
            } else {
                merged.append(run)
            }
        }
        if !merged.isEmpty {
            merged[0].text = merged[0].text.replacingOccurrences(of: "^\\s+", with: "", options: .regularExpression)
            let lastIdx = merged.count - 1
            merged[lastIdx].text = merged[lastIdx].text.replacingOccurrences(of: "\\s+$", with: "", options: .regularExpression)
        }
        return merged.filter { !$0.text.isEmpty }
    }

    private static func collapseWhitespace(_ text: String) -> String {
        let replaced = text.replacingOccurrences(of: "[\\t\\r\\n ]+", with: " ", options: .regularExpression)
        return replaced
    }

    static func decodeEntities(_ text: String) -> String {
        var result = text
        let named: [(String, String)] = [
            ("&nbsp;", " "),
            ("&amp;", "&"),
            ("&lt;", "<"),
            ("&gt;", ">"),
            ("&quot;", "\""),
            ("&apos;", "'"),
            ("&mdash;", "—"),
            ("&ndash;", "–"),
            ("&hellip;", "…"),
            ("&ldquo;", "“"),
            ("&rdquo;", "”"),
            ("&lsquo;", "‘"),
            ("&rsquo;", "’")
        ]
        for (entity, replacement) in named {
            result = result.replacingOccurrences(of: entity, with: replacement)
        }

        // Numeric entities &#123; and &#x1F;
        if let regex = try? NSRegularExpression(pattern: "&#(x[0-9A-Fa-f]+|[0-9]+);") {
            let ns = result as NSString
            let matches = regex.matches(in: result, range: NSRange(location: 0, length: ns.length))
            for match in matches.reversed() {
                let codeStr = ns.substring(with: match.range(at: 1))
                let scalarValue: UInt32? = codeStr.lowercased().hasPrefix("x")
                    ? UInt32(codeStr.dropFirst(), radix: 16)
                    : UInt32(codeStr, radix: 10)
                if let scalarValue, let scalar = UnicodeScalar(scalarValue) {
                    result = (result as NSString).replacingCharacters(in: match.range, with: String(scalar))
                }
            }
        }
        return result
    }
}
