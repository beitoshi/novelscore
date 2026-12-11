import NovelScoreCore
import SwiftUI
import UIKit

@MainActor
enum ChapterPaginator {
    static func buildAttributedChapter(
        chapter: Chapter,
        fontChoice: ReaderFontChoice,
        fontSize: CGFloat,
        lineSpacing: CGFloat,
        theme: ReaderTheme
    ) -> NSAttributedString {
        let result = NSMutableAttributedString()

        let titleStyle = NSMutableParagraphStyle()
        titleStyle.lineSpacing = lineSpacing * 0.6
        titleStyle.paragraphSpacing = 18

        let titleAttrs: [NSAttributedString.Key: Any] = [
            .font: fontChoice.uiFont(size: fontSize + 7, isBold: true),
            .foregroundColor: theme.uiTextColor,
            .paragraphStyle: titleStyle
        ]
        result.append(NSAttributedString(string: chapter.title + "\n", attributes: titleAttrs))

        let blocksToRender = filteredBlocks(for: chapter)
        let bodyStyle = NSMutableParagraphStyle()
        bodyStyle.lineSpacing = lineSpacing
        bodyStyle.paragraphSpacing = max(10, fontSize * 0.65)

        let quoteStyle = NSMutableParagraphStyle()
        quoteStyle.lineSpacing = lineSpacing
        quoteStyle.paragraphSpacing = max(10, fontSize * 0.65)
        quoteStyle.firstLineHeadIndent = 16
        quoteStyle.headIndent = 16

        let breakStyle = NSMutableParagraphStyle()
        breakStyle.alignment = .center
        breakStyle.paragraphSpacingBefore = 8
        breakStyle.paragraphSpacing = 14

        for (index, block) in blocksToRender.enumerated() {
            let suffix = index < blocksToRender.count - 1 ? "\n" : ""

            switch block.kind {
            case .heading(let level, let text):
                let headingStyle = NSMutableParagraphStyle()
                headingStyle.lineSpacing = lineSpacing * 0.6
                headingStyle.paragraphSpacingBefore = 10
                headingStyle.paragraphSpacing = 12
                let delta = CGFloat(max(1, 5 - level))
                let attrs: [NSAttributedString.Key: Any] = [
                    .font: fontChoice.uiFont(size: fontSize + delta, isBold: true),
                    .foregroundColor: theme.uiTextColor,
                    .paragraphStyle: headingStyle
                ]
                result.append(NSAttributedString(string: text + suffix, attributes: attrs))

            case .paragraph(let runs):
                for run in runs {
                    let attrs: [NSAttributedString.Key: Any] = [
                        .font: fontChoice.uiFont(size: fontSize, isBold: run.isBold, isItalic: run.isItalic),
                        .foregroundColor: theme.uiTextColor,
                        .paragraphStyle: bodyStyle
                    ]
                    result.append(NSAttributedString(string: run.text, attributes: attrs))
                }
                if !suffix.isEmpty {
                    result.append(NSAttributedString(string: suffix, attributes: [
                        .font: fontChoice.uiFont(size: fontSize),
                        .paragraphStyle: bodyStyle
                    ]))
                }

            case .quote(let runs):
                for run in runs {
                    let attrs: [NSAttributedString.Key: Any] = [
                        .font: fontChoice.uiFont(size: fontSize, isBold: run.isBold, isItalic: run.isItalic),
                        .foregroundColor: theme.uiSecondaryTextColor,
                        .paragraphStyle: quoteStyle
                    ]
                    result.append(NSAttributedString(string: run.text, attributes: attrs))
                }
                if !suffix.isEmpty {
                    result.append(NSAttributedString(string: suffix, attributes: [
                        .font: fontChoice.uiFont(size: fontSize),
                        .paragraphStyle: quoteStyle
                    ]))
                }

            case .sceneBreak:
                let attrs: [NSAttributedString.Key: Any] = [
                    .font: fontChoice.uiFont(size: max(12, fontSize - 2)),
                    .foregroundColor: theme.uiSecondaryTextColor,
                    .paragraphStyle: breakStyle
                ]
                result.append(NSAttributedString(string: "•  •  •" + suffix, attributes: attrs))
            }
        }

        return result
    }

    static func filteredBlocks(for chapter: Chapter) -> [ReaderBlock] {
        guard let first = chapter.blocks.first,
              case .heading(_, let text) = first.kind,
              text.trimmingCharacters(in: .whitespacesAndNewlines)
                .caseInsensitiveCompare(chapter.title.trimmingCharacters(in: .whitespacesAndNewlines)) == .orderedSame else {
            return chapter.blocks
        }
        return Array(chapter.blocks.dropFirst())
    }

    static func paginate(
        chapter: Chapter,
        pageSize: CGSize,
        fontChoice: ReaderFontChoice,
        fontSize: CGFloat,
        lineSpacing: CGFloat,
        theme: ReaderTheme
    ) -> [NSAttributedString] {
        let fullText = buildAttributedChapter(
            chapter: chapter,
            fontChoice: fontChoice,
            fontSize: fontSize,
            lineSpacing: lineSpacing,
            theme: theme
        )

        guard pageSize.width >= 100, pageSize.height >= 100, fullText.length > 0 else {
            return [fullText]
        }

        let textStorage = NSTextStorage(attributedString: fullText)
        let layoutManager = NSLayoutManager()
        textStorage.addLayoutManager(layoutManager)

        var pages: [NSAttributedString] = []
        var lastRenderedGlyphIndex = 0
        let totalGlyphs = layoutManager.numberOfGlyphs

        while lastRenderedGlyphIndex < totalGlyphs {
            let container = NSTextContainer(size: pageSize)
            container.lineFragmentPadding = 0
            layoutManager.addTextContainer(container)

            let glyphRange = layoutManager.glyphRange(for: container)
            guard glyphRange.length > 0 else { break }

            let charRange = layoutManager.characterRange(forGlyphRange: glyphRange, actualGlyphRange: nil)
            let slice = trimmedPageSlice(from: fullText.attributedSubstring(from: charRange))
            if slice.length > 0 {
                pages.append(slice)
            }

            let nextIndex = NSMaxRange(glyphRange)
            if nextIndex <= lastRenderedGlyphIndex { break }
            lastRenderedGlyphIndex = nextIndex
        }

        return pages.isEmpty ? [fullText] : pages
    }

    private static func trimmedPageSlice(from attributed: NSAttributedString) -> NSAttributedString {
        let mutable = NSMutableAttributedString(attributedString: attributed)
        while mutable.length > 0,
              let first = mutable.string.first,
              first == "\n" || first == "\r" {
            mutable.deleteCharacters(in: NSRange(location: 0, length: 1))
        }
        while mutable.length > 0,
              let last = mutable.string.last,
              last == "\n" || last == "\r" {
            mutable.deleteCharacters(in: NSRange(location: mutable.length - 1, length: 1))
        }
        return mutable
    }
}

struct PageTextView: UIViewRepresentable {
    let attributedText: NSAttributedString

    func makeUIView(context: Context) -> UITextView {
        let textView = UITextView()
        textView.isEditable = false
        textView.isSelectable = false
        textView.isScrollEnabled = false
        textView.isUserInteractionEnabled = false
        textView.backgroundColor = .clear
        textView.textContainerInset = .zero
        textView.textContainer.lineFragmentPadding = 0
        textView.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        textView.setContentCompressionResistancePriority(.defaultLow, for: .vertical)
        return textView
    }

    func updateUIView(_ uiView: UITextView, context: Context) {
        if !uiView.attributedText.isEqual(to: attributedText) {
            uiView.attributedText = attributedText
        }
    }
}
