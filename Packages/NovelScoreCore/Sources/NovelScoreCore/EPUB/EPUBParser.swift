import Foundation

public enum EPUBError: Error, LocalizedError, Sendable, Equatable {
    case invalidContainer
    case missingOPF(String)
    case noReadableChapters

    public var errorDescription: String? {
        switch self {
        case .invalidContainer:
            "Missing or invalid META-INF/container.xml in EPUB."
        case .missingOPF(let path):
            "Missing OPF package file at \(path)."
        case .noReadableChapters:
            "No readable chapters were found in this EPUB."
        }
    }
}

public struct EPUBParser: Sendable {
    public init() {}

    public func parse(url: URL) throws -> ParsedBook {
        let data = try Data(contentsOf: url)
        return try parse(data: data, fallbackTitle: url.deletingPathExtension().lastPathComponent)
    }

    public func parse(data: Data, fallbackTitle: String = "Untitled Book") throws -> ParsedBook {
        let archive = try ZIPArchive(data: data)
        let containerData = try archive.extractEntry(named: "META-INF/container.xml")
        guard let opfPath = ContainerXMLParser.parseOPFPath(from: containerData) else {
            throw EPUBError.invalidContainer
        }

        guard archive.contains(path: opfPath) else {
            throw EPUBError.missingOPF(opfPath)
        }
        let opfData = try archive.extractEntry(named: opfPath)
        let opf = OPFParser.parse(data: opfData)

        let baseDir = (opfPath as NSString).deletingLastPathComponent
        func resolvePath(_ href: String) -> String {
            let cleanHref = href.split(separator: "#").first.map(String.init) ?? href
            let combined = baseDir.isEmpty ? cleanHref : "\(baseDir)/\(cleanHref)"
            return ZIPArchive.normalizePath(combined)
        }

        // Parse TOC titles (EPUB 3 nav or EPUB 2 ncx)
        var tocTitles: [String: String] = [:]
        if let navItem = opf.manifest.values.first(where: { $0.properties.contains("nav") }) {
            let navPath = resolvePath(navItem.href)
            if let navData = try? archive.extractEntry(named: navPath),
               let navHTML = String(data: navData, encoding: .utf8) {
                tocTitles = NavTitleParser.parseNav(html: navHTML, baseDir: (navPath as NSString).deletingLastPathComponent)
            }
        } else if let ncxItem = opf.manifest.values.first(where: { $0.mediaType == "application/x-dtbncx+xml" || $0.id == opf.spineTOC }) {
            let ncxPath = resolvePath(ncxItem.href)
            if let ncxData = try? archive.extractEntry(named: ncxPath) {
                tocTitles = NCXParser.parse(data: ncxData, baseDir: (ncxPath as NSString).deletingLastPathComponent)
            }
        }

        // Extract cover image
        var coverData: Data?
        if let coverItem = opf.manifest.values.first(where: { $0.properties.contains("cover-image") }) {
            coverData = try? archive.extractEntry(named: resolvePath(coverItem.href))
        } else if let coverID = opf.coverMetaID, let coverItem = opf.manifest[coverID] {
            coverData = try? archive.extractEntry(named: resolvePath(coverItem.href))
        }

        // Parse spine chapters
        var chapters: [Chapter] = []
        for idref in opf.spineIDRefs {
            guard let item = opf.manifest[idref] else { continue }
            let resolvedPath = resolvePath(item.href)
            guard let chapterData = try? archive.extractEntry(named: resolvedPath) else { continue }
            let html = String(data: chapterData, encoding: .utf8)
                ?? String(data: chapterData, encoding: .isoLatin1)
                ?? ""

            let parsed = XHTMLChapterParser.parse(html: html)
            guard parsed.wordCount > 0 else { continue }

            let index = chapters.count
            let title = tocTitles[resolvedPath]
                ?? parsed.extractedTitle
                ?? "Chapter \(index + 1)"

            chapters.append(
                Chapter(
                    id: idref,
                    index: index,
                    title: title,
                    href: resolvedPath,
                    blocks: parsed.blocks,
                    plainText: parsed.plainText,
                    wordCount: parsed.wordCount
                )
            )
        }

        guard !chapters.isEmpty else {
            throw EPUBError.noReadableChapters
        }

        let metadata = BookMetadata(
            title: opf.title?.isEmpty == false ? opf.title! : fallbackTitle,
            author: opf.author?.isEmpty == false ? opf.author! : "Unknown Author",
            language: opf.language,
            synopsis: opf.description,
            coverImageData: coverData
        )

        return ParsedBook(metadata: metadata, chapters: chapters)
    }
}

// MARK: - XML Helpers

private final class ContainerXMLParser: NSObject, XMLParserDelegate {
    private var opfPath: String?

    static func parseOPFPath(from data: Data) -> String? {
        let delegate = ContainerXMLParser()
        let parser = XMLParser(data: data)
        parser.delegate = delegate
        parser.parse()
        return delegate.opfPath
    }

    func parser(
        _ parser: XMLParser,
        didStartElement elementName: String,
        namespaceURI: String?,
        qualifiedName qName: String?,
        attributes attributeDict: [String: String] = [:]
    ) {
        if elementName.lowercased().hasSuffix("rootfile"), let fullPath = attributeDict["full-path"] {
            opfPath = fullPath
            parser.abortParsing()
        }
    }
}

private struct OPFManifestItem {
    let id: String
    let href: String
    let mediaType: String
    let properties: Set<String>
}

private struct OPFDocument {
    var title: String?
    var author: String?
    var language: String?
    var description: String?
    var coverMetaID: String?
    var manifest: [String: OPFManifestItem] = [:]
    var spineIDRefs: [String] = []
    var spineTOC: String?
}

private final class OPFParser: NSObject, XMLParserDelegate {
    private var doc = OPFDocument()
    private var currentElement = ""
    private var currentText = ""

    static func parse(data: Data) -> OPFDocument {
        let delegate = OPFParser()
        let parser = XMLParser(data: data)
        parser.delegate = delegate
        parser.parse()
        return delegate.doc
    }

    func parser(
        _ parser: XMLParser,
        didStartElement elementName: String,
        namespaceURI: String?,
        qualifiedName qName: String?,
        attributes attributeDict: [String: String] = [:]
    ) {
        let name = elementName.split(separator: ":").last.map(String.init)?.lowercased() ?? elementName.lowercased()
        currentElement = name
        currentText = ""

        switch name {
        case "meta":
            if attributeDict["name"]?.lowercased() == "cover", let content = attributeDict["content"] {
                doc.coverMetaID = content
            }
        case "item":
            if let id = attributeDict["id"], let href = attributeDict["href"] {
                let mediaType = attributeDict["media-type"] ?? ""
                let props = Set((attributeDict["properties"] ?? "").split(separator: " ").map(String.init))
                doc.manifest[id] = OPFManifestItem(id: id, href: href, mediaType: mediaType, properties: props)
            }
        case "spine":
            doc.spineTOC = attributeDict["toc"]
        case "itemref":
            if let idref = attributeDict["idref"] {
                doc.spineIDRefs.append(idref)
            }
        default:
            break
        }
    }

    func parser(_ parser: XMLParser, foundCharacters string: String) {
        currentText += string
    }

    func parser(
        _ parser: XMLParser,
        didEndElement elementName: String,
        namespaceURI: String?,
        qualifiedName qName: String?
    ) {
        let trimmed = currentText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            currentElement = ""
            currentText = ""
            return
        }

        switch currentElement {
        case "title":
            if doc.title == nil { doc.title = trimmed }
        case "creator":
            if doc.author == nil { doc.author = trimmed }
        case "language":
            if doc.language == nil { doc.language = trimmed }
        case "description":
            if doc.description == nil { doc.description = trimmed }
        default:
            break
        }

        currentElement = ""
        currentText = ""
    }
}

private enum NavTitleParser {
    static func parseNav(html: String, baseDir: String) -> [String: String] {
        var result: [String: String] = [:]
        let pattern = "<a\\s+[^>]*href=[\"']([^\"']+)[\"'][^>]*>(.*?)</a>"
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive, .dotMatchesLineSeparators]) else {
            return result
        }
        let ns = html as NSString
        let matches = regex.matches(in: html, range: NSRange(location: 0, length: ns.length))
        for match in matches {
            let href = ns.substring(with: match.range(at: 1))
            let rawLabel = ns.substring(with: match.range(at: 2))
                .replacingOccurrences(of: "<[^>]+>", with: "", options: .regularExpression)
            let label = XHTMLChapterParser.decodeEntities(rawLabel).trimmingCharacters(in: .whitespacesAndNewlines)
            guard !label.isEmpty else { continue }

            let cleanHref = href.split(separator: "#").first.map(String.init) ?? href
            let full = baseDir.isEmpty ? cleanHref : "\(baseDir)/\(cleanHref)"
            let normalized = ZIPArchive.normalizePath(full)
            if result[normalized] == nil {
                result[normalized] = label
            }
        }
        return result
    }
}

private final class NCXParser: NSObject, XMLParserDelegate {
    private let baseDir: String
    private var titles: [String: String] = [:]
    private var inNavLabel = false
    private var inText = false
    private var currentLabel = ""
    private var pendingLabel: String?

    init(baseDir: String) {
        self.baseDir = baseDir
    }

    static func parse(data: Data, baseDir: String) -> [String: String] {
        let delegate = NCXParser(baseDir: baseDir)
        let parser = XMLParser(data: data)
        parser.delegate = delegate
        parser.parse()
        return delegate.titles
    }

    func parser(
        _ parser: XMLParser,
        didStartElement elementName: String,
        namespaceURI: String?,
        qualifiedName qName: String?,
        attributes attributeDict: [String: String] = [:]
    ) {
        let name = elementName.lowercased()
        if name == "navlabel" {
            inNavLabel = true
        } else if name == "text", inNavLabel {
            inText = true
            currentLabel = ""
        } else if name == "content", let src = attributeDict["src"], let label = pendingLabel {
            let clean = src.split(separator: "#").first.map(String.init) ?? src
            let full = baseDir.isEmpty ? clean : "\(baseDir)/\(clean)"
            let normalized = ZIPArchive.normalizePath(full)
            if titles[normalized] == nil {
                titles[normalized] = label
            }
            pendingLabel = nil
        }
    }

    func parser(_ parser: XMLParser, foundCharacters string: String) {
        if inText {
            currentLabel += string
        }
    }

    func parser(
        _ parser: XMLParser,
        didEndElement elementName: String,
        namespaceURI: String?,
        qualifiedName qName: String?
    ) {
        let name = elementName.lowercased()
        if name == "text", inText {
            inText = false
            let trimmed = currentLabel.trimmingCharacters(in: .whitespacesAndNewlines)
            if !trimmed.isEmpty {
                pendingLabel = trimmed
            }
        } else if name == "navlabel" {
            inNavLabel = false
        }
    }
}
