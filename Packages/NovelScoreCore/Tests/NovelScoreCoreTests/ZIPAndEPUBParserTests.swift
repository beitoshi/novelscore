import Foundation
import Testing
@testable import NovelScoreCore

@Suite("ZIP & EPUB Parser Tests")
struct ZIPAndEPUBParserTests {
    @Test("ZIPBuilder and ZIPArchive round-trip stored and deflated entries")
    func zipRoundTrip() throws {
        let textA = Data("Hello NovelScore!".utf8)
        let textB = Data(repeating: 0x41, count: 512)

        let archiveData = ZIPBuilder.build(entries: [
            .init(path: "mimetype", data: textA, compress: false),
            .init(path: "OEBPS/chapter1.xhtml", data: textB, compress: true)
        ])

        let archive = try ZIPArchive(data: archiveData)
        #expect(archive.entries.count == 2)
        #expect(try archive.extractEntry(named: "mimetype") == textA)
        #expect(try archive.extractEntry(named: "OEBPS/chapter1.xhtml") == textB)
    }

    @Test("SampleBookFactory produces a valid 3-chapter EPUB")
    func sampleBookParses() throws {
        let epubData = SampleBookFactory.makeSampleEPUBData()
        let book = try EPUBParser().parse(data: epubData)

        #expect(book.metadata.title == "The Lantern Keeper's Ledger")
        #expect(book.metadata.author == "Clara Vance")
        #expect(book.chapters.count == 3)
        #expect(book.chapters[0].title == "Chapter 1: Rain on Cedar Street")
        #expect(book.chapters[1].title == "Chapter 2: Footsteps in the Fog")
        #expect(book.chapters[2].title == "Chapter 3: The Storm at Iron Point")
        #expect(book.chapters.allSatisfy { $0.wordCount > 20 })
    }

    @Test("XHTMLChapterParser decodes entities and preserves italic/bold runs")
    func xhtmlEntityAndInlineFormatting() {
        let html = """
        <html><body>
          <h2>Chapter One &mdash; Dawn</h2>
          <p>She whispered, &ldquo;<em>Listen</em> carefully&rdquo; &amp; waited.</p>
          <hr/>
          <blockquote><strong>Remember</strong> the lantern.</blockquote>
        </body></html>
        """

        let parsed = XHTMLChapterParser.parse(html: html)
        #expect(parsed.extractedTitle == "Chapter One — Dawn")
        #expect(parsed.blocks.count == 4)

        if case .paragraph(let runs) = parsed.blocks[1].kind {
            #expect(runs.contains(where: { $0.isItalic && $0.text == "Listen" }))
        } else {
            Issue.record("Expected paragraph block at index 1")
        }

        if case .sceneBreak = parsed.blocks[2].kind {
            // expected
        } else {
            Issue.record("Expected sceneBreak block at index 2")
        }
    }
}
