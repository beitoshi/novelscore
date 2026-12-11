import Foundation

public enum SampleBookFactory {
    public static func makeSampleEPUBData() -> Data {
        let containerXML = """
        <?xml version="1.0" encoding="UTF-8"?>
        <container version="1.0" xmlns="urn:oasis:names:tc:opendocument:xmlns:container">
          <rootfiles>
            <rootfile full-path="OEBPS/content.opf" media-type="application/oebps-package+xml"/>
          </rootfiles>
        </container>
        """

        let opfXML = """
        <?xml version="1.0" encoding="UTF-8"?>
        <package xmlns="http://www.idpf.org/2007/opf" version="3.0" unique-identifier="bookid">
          <metadata xmlns:dc="http://purl.org/dc/elements/1.1/">
            <dc:identifier id="bookid">urn:uuid:novelscore-sample-001</dc:identifier>
            <dc:title>The Lantern Keeper's Ledger</dc:title>
            <dc:creator>Clara Vance</dc:creator>
            <dc:language>en</dc:language>
            <dc:description>A short atmospheric novella spanning a cozy bookshop evening, a foggy midnight mystery, and a tempest at Iron Point Lighthouse.</dc:description>
          </metadata>
          <manifest>
            <item id="nav" href="nav.xhtml" media-type="application/xhtml+xml" properties="nav"/>
            <item id="ch1" href="chapter1.xhtml" media-type="application/xhtml+xml"/>
            <item id="ch2" href="chapter2.xhtml" media-type="application/xhtml+xml"/>
            <item id="ch3" href="chapter3.xhtml" media-type="application/xhtml+xml"/>
          </manifest>
          <spine>
            <itemref idref="ch1"/>
            <itemref idref="ch2"/>
            <itemref idref="ch3"/>
          </spine>
        </package>
        """

        let navXHTML = """
        <?xml version="1.0" encoding="UTF-8"?>
        <html xmlns="http://www.w3.org/1999/xhtml" xmlns:epub="http://www.idpf.org/2007/ops">
        <head><title>Contents</title></head>
        <body>
          <nav epub:type="toc">
            <ol>
              <li><a href="chapter1.xhtml">Chapter 1: Rain on Cedar Street</a></li>
              <li><a href="chapter2.xhtml">Chapter 2: Footsteps in the Fog</a></li>
              <li><a href="chapter3.xhtml">Chapter 3: The Storm at Iron Point</a></li>
            </ol>
          </nav>
        </body>
        </html>
        """

        let ch1 = """
        <?xml version="1.0" encoding="UTF-8"?>
        <html xmlns="http://www.w3.org/1999/xhtml">
        <head><title>Rain on Cedar Street</title></head>
        <body>
          <h1>Chapter 1: Rain on Cedar Street</h1>
          <p>A gentle autumn rain tapped against the tall brass-framed windows of the Cedar Street Bookshop. Inside, the kettle hummed softly on the cast-iron stove, filling the room with the warm scent of roasted tea and old paper.</p>
          <p>Julian adjusted the amber reading lamp and opened the leather-bound ledger. Outside, the quiet street glistened under golden streetlamps, peaceful and unhurried. <em>Every book remembers the hands that held it,</em> his grandfather used to say.</p>
          <p>He smiled, sipping his tea while the fireplace crackled in steady, comforting rhythm.</p>
        </body>
        </html>
        """

        let ch2 = """
        <?xml version="1.0" encoding="UTF-8"?>
        <html xmlns="http://www.w3.org/1999/xhtml">
        <head><title>Footsteps in the Fog</title></head>
        <body>
          <h1>Chapter 2: Footsteps in the Fog</h1>
          <p>At midnight, thick harbor fog swallowed the gaslit alleyways. Julian pulled his coat tight and listened. Somewhere behind the shuttered apothecary, a boot scraped against wet cobblestones.</p>
          <p>He froze. A shadow detached itself from the archway, vanishing into the mist before the streetlamp could catch its face. His pulse quickened. Who else knew about the missing pages from the ledger?</p>
          <p>Every doorway held a secret, and the silence between footsteps felt sharp as glass.</p>
        </body>
        </html>
        """

        let ch3 = """
        <?xml version="1.0" encoding="UTF-8"?>
        <html xmlns="http://www.w3.org/1999/xhtml">
        <head><title>The Storm at Iron Point</title></head>
        <body>
          <h1>Chapter 3: The Storm at Iron Point</h1>
          <p>Thunder shook the granite cliffs of Iron Point as towering black waves slammed against the lighthouse tower! Wind howled through the iron gallery like a living tempest.</p>
          <p>Julian climbed the spiraling stairs two at a time, heart hammering against his ribs. Lightning split the sky, illuminating the crashing sea below. If the great brass beacon failed tonight, the cargo vessel would strike the reef!</p>
          <p>With both hands he threw the heavy lever. The Fresnel lens blazed to life, cutting a fierce golden beam through the roaring storm.</p>
        </body>
        </html>
        """

        return ZIPBuilder.build(entries: [
            .init(path: "mimetype", data: Data("application/epub+zip".utf8), compress: false),
            .init(path: "META-INF/container.xml", data: Data(containerXML.utf8)),
            .init(path: "OEBPS/content.opf", data: Data(opfXML.utf8)),
            .init(path: "OEBPS/nav.xhtml", data: Data(navXHTML.utf8)),
            .init(path: "OEBPS/chapter1.xhtml", data: Data(ch1.utf8)),
            .init(path: "OEBPS/chapter2.xhtml", data: Data(ch2.utf8)),
            .init(path: "OEBPS/chapter3.xhtml", data: Data(ch3.utf8))
        ])
    }
}
