import Foundation

enum VideoFormat: String, CaseIterable, Codable, Identifiable {
    case best = "best"
    case mp4_1080p = "bestvideo[height<=1080][ext=mp4]+bestaudio[ext=m4a]/best[height<=1080]"
    case mp4_720p = "bestvideo[height<=720][ext=mp4]+bestaudio[ext=m4a]/best[height<=720]"
    case mp4_480p = "bestvideo[height<=480][ext=mp4]+bestaudio[ext=m4a]/best[height<=480]"
    case audioOnly = "bestaudio[ext=m4a]/bestaudio"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .best:
            return "最佳质量"
        case .mp4_1080p:
            return "1080p MP4"
        case .mp4_720p:
            return "720p MP4"
        case .mp4_480p:
            return "480p MP4"
        case .audioOnly:
            return "仅音频 (M4A)"
        }
    }
}
