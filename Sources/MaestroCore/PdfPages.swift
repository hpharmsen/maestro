import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

/// Renders the pages of a PDF as PNG images with CoreGraphics, without AppKit.
public enum PdfPages {
    /// Number of pages, or nil when the file is not a readable PDF.
    public static func count(_ url: URL) -> Int? {
        CGPDFDocument(url as CFURL)?.numberOfPages
    }

    /// Page `page` (from 1) as a PNG of `width` pixels on white, or nil when out of range or not a PDF.
    public static func png(_ url: URL, page: Int, width: Int = 1200) -> Data? {
        assert(width > 0)
        guard let pdf = CGPDFDocument(url as CFURL), let page = pdf.page(at: page) else { return nil }
        let box = page.getBoxRect(.cropBox)
        let turned = page.rotationAngle % 180 != 0
        let points = turned ? CGSize(width: box.height, height: box.width) : box.size
        guard points.width > 0, points.height > 0 else { return nil }
        let scale = CGFloat(width) / points.width
        let height = max(1, Int((points.height * scale).rounded()))
        guard let context = CGContext(
            data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
        ) else { return nil }
        context.setFillColor(red: 1, green: 1, blue: 1, alpha: 1)
        context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        context.scaleBy(x: scale, y: scale)
        // The target rect matches the rotated box, so this transform only rotates and moves the page.
        context.concatenate(page.getDrawingTransform(.cropBox, rect: CGRect(origin: .zero, size: points), rotate: 0, preserveAspectRatio: true))
        context.clip(to: box)
        context.drawPDFPage(page)
        guard let image = context.makeImage() else { return nil }
        let data = NSMutableData()
        guard let dest = CGImageDestinationCreateWithData(data, UTType.png.identifier as CFString, 1, nil) else { return nil }
        CGImageDestinationAddImage(dest, image, nil)
        return CGImageDestinationFinalize(dest) ? data as Data : nil
    }
}
