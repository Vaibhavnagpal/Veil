import ScreenCaptureKit
import CoreGraphics
import AppKit

/// Grabs a single still frame of the screen using ScreenCaptureKit,
/// deliberately excluding this app's own windows so the AI sees what's
/// *behind* the overlay rather than the overlay itself.
///
/// Requires the "Screen Recording" permission (System Settings →
/// Privacy & Security → Screen Recording). macOS prompts on first use.
enum ScreenCaptureService {

    enum CaptureError: Error, LocalizedError {
        case noDisplay
        case notAuthorized

        var errorDescription: String? {
            switch self {
            case .noDisplay:     return "No display available to capture."
            case .notAuthorized: return "Screen Recording permission is required. Enable it in System Settings → Privacy & Security → Screen Recording, then relaunch."
            }
        }
    }

    /// Capture the display that currently contains the mouse pointer.
    static func captureActiveDisplay() async throws -> CGImage {
        let content = try await SCShareableContent.excludingDesktopWindows(
            false,
            onScreenWindowsOnly: true
        )

        guard let display = pickDisplay(from: content.displays) else {
            throw CaptureError.noDisplay
        }

        // Exclude *our* app from the capture so the overlay never
        // appears in the image we send to the model.
        let ownBundleID = Bundle.main.bundleIdentifier
        let ownApps = content.applications.filter { $0.bundleIdentifier == ownBundleID }

        let filter = SCContentFilter(
            display: display,
            excludingApplications: ownApps,
            exceptingWindows: []
        )

        let config = SCStreamConfiguration()
        config.width = display.width * 2      // retina-ish detail for small text
        config.height = display.height * 2
        config.showsCursor = false
        config.scalesToFit = true

        // SCScreenshotManager (macOS 14+) gives us a one-shot frame
        // without the ceremony of starting/stopping a stream.
        return try await SCScreenshotManager.captureImage(
            contentFilter: filter,
            configuration: config
        )
    }

    private static func pickDisplay(from displays: [SCDisplay]) -> SCDisplay? {
        let mouse = NSEvent.mouseLocation
        // AppKit's mouse origin is bottom-left of the main screen; map it
        // to each SCDisplay's CGRect (top-left origin) to find the match.
        for display in displays {
            let f = display.frame
            if f.contains(CGPoint(x: mouse.x, y: f.height - mouse.y)) {
                return display
            }
        }
        return displays.first
    }

    /// JPEG-encode a CGImage for sending to a vision model.
    static func jpegData(from image: CGImage, quality: CGFloat = 0.7) -> Data? {
        let rep = NSBitmapImageRep(cgImage: image)
        return rep.representation(using: .jpeg, properties: [.compressionFactor: quality])
    }
}
