import Foundation

@MainActor
final class AppSettings: ObservableObject {
    @Published var defaultDownloadPath: URL {
        didSet { persistIfReady() }
    }

    @Published var defaultFormat: VideoFormat {
        didSet { persistIfReady() }
    }

    @Published var ytdlpPath: String {
        didSet { persistIfReady() }
    }

    private let defaults: UserDefaults
    private var isReady = false

    private enum Key {
        static let defaultDownloadPath = "settings.defaultDownloadPath"
        static let defaultFormat = "settings.defaultFormat"
        static let ytdlpPath = "settings.ytdlpPath"
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults

        let fallbackDownloads = FileManager.default.urls(
            for: .downloadsDirectory,
            in: .userDomainMask
        ).first ?? URL(fileURLWithPath: NSHomeDirectory())

        if let path = defaults.string(forKey: Key.defaultDownloadPath) {
            self.defaultDownloadPath = URL(fileURLWithPath: path)
        } else {
            self.defaultDownloadPath = fallbackDownloads
        }

        if
            let rawFormat = defaults.string(forKey: Key.defaultFormat),
            let parsedFormat = VideoFormat(rawValue: rawFormat)
        {
            self.defaultFormat = parsedFormat
        } else {
            self.defaultFormat = .best
        }

        if let ytdlpPath = defaults.string(forKey: Key.ytdlpPath) {
            self.ytdlpPath = ytdlpPath
        } else {
            self.ytdlpPath = "/opt/homebrew/bin/yt-dlp"
        }

        isReady = true
    }

    private func persistIfReady() {
        guard isReady else { return }
        defaults.set(defaultDownloadPath.path, forKey: Key.defaultDownloadPath)
        defaults.set(defaultFormat.rawValue, forKey: Key.defaultFormat)
        defaults.set(ytdlpPath, forKey: Key.ytdlpPath)
    }
}
