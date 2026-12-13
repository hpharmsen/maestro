import CoreGraphics
import Foundation
import ImageIO
import Testing
@testable import MaestroCore

/// Runs the test in a fresh folder that is removed afterwards.
private func withFolder(_ body: (URL) throws -> Void) throws {
    let folder = FileManager.default.temporaryDirectory.appendingPathComponent("maestro-pdf-\(UUID().uuidString)")
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: folder) }
    try body(folder)
}

/// Writes a PDF with one page per size.
private func makePdf(_ url: URL, sizes: [CGSize]) throws {
    var box = CGRect(origin: .zero, size: sizes[0])
    let context = try #require(CGContext(url as CFURL, mediaBox: &box, nil))
    for size in sizes {
        var page = CGRect(origin: .zero, size: size)
        context.beginPage(mediaBox: &page)
        context.setFillColor(red: 1, green: 0, blue: 0, alpha: 1)
        context.fill(CGRect(x: 10, y: 10, width: 50, height: 50))
        context.endPage()
    }
    context.closePDF()
}

/// Decodes PNG data to its pixel size.
private func pixelSize(_ data: Data) throws -> CGSize {
    let source = try #require(CGImageSourceCreateWithData(data as CFData, nil))
    let image = try #require(CGImageSourceCreateImageAtIndex(source, 0, nil))
    return CGSize(width: image.width, height: image.height)
}

private let a4 = CGSize(width: 595, height: 842)

@Test func threePagePdfHasCountThree() throws {
    try withFolder { folder in
        let url = folder.appendingPathComponent("doc.pdf")
        try makePdf(url, sizes: [a4, a4, a4])
        #expect(PdfPages.count(url) == 3)
    }
}

@Test func pageTwoIsPng1200WideWithPageRatio() throws {
    try withFolder { folder in
        let url = folder.appendingPathComponent("doc.pdf")
        try makePdf(url, sizes: [a4, a4, a4])
        let data = try #require(PdfPages.png(url, page: 2))
        #expect(data.prefix(8) == Data([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]))
        let size = try pixelSize(data)
        #expect(size.width == 1200)
        #expect(size.height == (1200 * 842 / 595.0).rounded())
    }
}

@Test func landscapePageIsWiderThanHigh() throws {
    try withFolder { folder in
        let url = folder.appendingPathComponent("doc.pdf")
        try makePdf(url, sizes: [a4, CGSize(width: 842, height: 595), a4])
        let size = try pixelSize(try #require(PdfPages.png(url, page: 2)))
        #expect(size.width == 1200 && size.width > size.height)
    }
}

@Test func rotatedPortraitPageIsWiderThanHigh() throws {
    try withFolder { folder in
        // CGContext cannot write /Rotate, so the PDF is written by hand with a correct xref table.
        let objects = [
            "<< /Type /Catalog /Pages 2 0 R >>",
            "<< /Type /Pages /Kids [3 0 R] /Count 1 >>",
            "<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595 842] /Rotate 90 >>",
        ]
        var pdf = "%PDF-1.4\n", offsets: [Int] = []
        for (i, object) in objects.enumerated() {
            offsets.append(pdf.utf8.count)
            pdf += "\(i + 1) 0 obj\n\(object)\nendobj\n"
        }
        let xref = pdf.utf8.count
        pdf += "xref\n0 4\n0000000000 65535 f \n" + offsets.map { String(format: "%010d 00000 n \n", $0) }.joined()
        pdf += "trailer\n<< /Size 4 /Root 1 0 R >>\nstartxref\n\(xref)\n%%EOF\n"
        let url = folder.appendingPathComponent("rotated.pdf")
        try Data(pdf.utf8).write(to: url)
        let size = try pixelSize(try #require(PdfPages.png(url, page: 1)))
        #expect(size == CGSize(width: 1200, height: (1200 * 595 / 842.0).rounded()))
    }
}

@Test func pagesOutsideRangeGiveNothing() throws {
    try withFolder { folder in
        let url = folder.appendingPathComponent("doc.pdf")
        try makePdf(url, sizes: [a4, a4, a4])
        #expect(PdfPages.png(url, page: 0) == nil)
        #expect(PdfPages.png(url, page: 4) == nil)
    }
}

@Test func nonPdfGivesNothing() throws {
    try withFolder { folder in
        let url = folder.appendingPathComponent("notes.pdf")
        try Data("geen pdf".utf8).write(to: url)
        #expect(PdfPages.count(url) == nil)
        #expect(PdfPages.png(url, page: 1) == nil)
        #expect(PdfPages.count(folder.appendingPathComponent("missing.pdf")) == nil)
    }
}
