import Foundation

struct DownloadTask: Identifiable, Codable, Equatable {
    enum DownloadStatus: String, Codable, CaseIterable {
        case waiting = "等待中"
        case downloading = "下载中"
        case completed = "已完成"
        case failed = "失败"
        case paused = "已暂停"
    }

    let id: UUID
    var url: String
    var title: String
    var status: DownloadStatus
    var progress: Double
    var outputPath: URL
    var format: VideoFormat
    var createdAt: Date
    var destinationFile: URL?
    var lastMessage: String?

    init(
        id: UUID = UUID(),
        url: String,
        title: String = "获取信息中...",
        status: DownloadStatus = .waiting,
        progress: Double = 0,
        outputPath: URL,
        format: VideoFormat,
        createdAt: Date = Date(),
        destinationFile: URL? = nil,
        lastMessage: String? = nil
    ) {
        self.id = id
        self.url = url
        self.title = title
        self.status = status
        self.progress = progress
        self.outputPath = outputPath
        self.format = format
        self.createdAt = createdAt
        self.destinationFile = destinationFile
        self.lastMessage = lastMessage
    }
}
