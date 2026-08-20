import AppKit

enum MenuBarIcon {
    /// Template image for the status item. The SF Symbol is rendered at a heavier weight and snapped to
    /// whole pixels inside an integral canvas so it stays crisp on 1x (non-Retina) displays, where the
    /// status bar would otherwise center a fractional-size symbol on half-pixels.
    static func make(symbolName: String = "camera.viewfinder",
                     pointSize: CGFloat = 16,
                     weight: NSFont.Weight = .semibold,
                     canvas: CGFloat = 18) -> NSImage {
        let config = NSImage.SymbolConfiguration(pointSize: pointSize, weight: weight)
        let symbol = NSImage(systemSymbolName: symbolName, accessibilityDescription: "Grabby")?
            .withSymbolConfiguration(config)
        let image = NSImage(size: NSSize(width: canvas, height: canvas), flipped: false) { rect in
            guard let symbol else { return false }
            // Snap to the device pixel grid of whatever context we're drawn into (1x or 2x).
            let scale = NSGraphicsContext.current?.cgContext.ctm.a ?? 1
            func snap(_ v: CGFloat) -> CGFloat { (v * scale).rounded() / scale }
            let size = symbol.size
            let origin = NSPoint(x: snap((rect.width - size.width) / 2), y: snap((rect.height - size.height) / 2))
            symbol.draw(in: NSRect(origin: origin, size: NSSize(width: snap(size.width), height: snap(size.height))))
            return true
        }
        image.isTemplate = true
        return image
    }
}
