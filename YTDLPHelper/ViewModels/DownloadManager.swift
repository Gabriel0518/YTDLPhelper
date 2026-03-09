import AppKit
import Foundation
import SwiftUI

@MainActor
final class DownloadManager: ObservableObject {
    @Published var tasks: [DownloadTask] = []
    @Published var settings: AppSettings
    @Published var errorMessage: String?

    private enum TerminationIntent {
        case pause
        case cancel
    }

    private var runners: [UUID: ProcessRunner] = [:]
    private var outputBuffers: [UUID: String] = [:]
    private var terminationIntents: [UUID: TerminationIntent] = [:]
    private let service = YTDLPService()

    init(settings: AppSettings) {
        self.settings = settings
    }

    convenience init() {
        self.init(settings: AppSettings())
    }

    func addDownload(url: String, format: VideoFormat? = nil) {
        let normalizedURL = url.trimmingCharacters(in: .whitespacesAndNewlines)
        guard isValidRemoteURL(normalizedURL) else {
            errorMessage = "请输入有效的视频链接（http/https）。"
            return
        }

        let task = DownloadTask(
            url: normalizedURL,
            outputPath: settings.defaultDownloadPath,
            format: format ?? settings.defaultFormat
        )
        tasks.insert(task, at: 0)
        startDownload(taskID: task.id)
    }

    func addDownloadFromClipboard() {
        guard let value = NSPasteboard.general.string(forType: .string) else {
            errorMessage = "剪贴板中没有文本内容。"
            return
        }
        addDownload(url: value)
    }

    func pauseAll() {
        for task in tasks where task.status == .downloading || task.status == .waiting {
            pauseTask(task)
        }
    }

    func pauseTask(_ task: DownloadTask) {
        guard runners[task.id] != nil else { return }
        terminationIntents[task.id] = .pause
        updateTask(taskID: task.id) { mutableTask in
            mutableTask.status = .paused
        }
        runners[task.id]?.terminate()
    }

    func retryTask(_ task: DownloadTask) {
        updateTask(taskID: task.id) { mutableTask in
            mutableTask.status = .waiting
            mutableTask.progress = 0
            mutableTask.lastMessage = nil
        }
        startDownload(taskID: task.id)
    }

    func cancelTask(_ task: DownloadTask) {
        if runners[task.id] != nil {
            terminationIntents[task.id] = .cancel
            runners[task.id]?.terminate()
        }
        tasks.removeAll { $0.id == task.id }
        outputBuffers.removeValue(forKey: task.id)
    }

    func clearCompletedTasks() {
        tasks.removeAll { $0.status == .completed }
    }

    func openInFinder(_ task: DownloadTask) {
        if let fileURL = task.destinationFile, FileManager.default.fileExists(atPath: fileURL.path) {
            NSWorkspace.shared.activateFileViewerSelecting([fileURL])
        } else {
            NSWorkspace.shared.selectFile(nil, inFileViewerRootedAtPath: task.outputPath.path)
        }
    }

    func autoDetectYTDLPPath() {
        let commonPaths = [
            "/opt/homebrew/bin/yt-dlp",
            "/usr/local/bin/yt-dlp",
            "\(NSHomeDirectory())/.local/bin/yt-dlp"
        ]

        if let path = commonPaths.first(where: { FileManager.default.isExecutableFile(atPath: $0) }) {
            settings.ytdlpPath = path
            return
        }

        if let path = whichYTDLP() {
            settings.ytdlpPath = path
            return
        }

        errorMessage = "未检测到 yt-dlp，请先安装或手动配置路径。"
    }

    private func startDownload(taskID: UUID) {
        guard let task = tasks.first(where: { $0.id == taskID }) else { return }

        let executableURL = service.executableURL(path: settings.ytdlpPath)
        guard FileManager.default.isExecutableFile(atPath: executableURL.path) else {
            updateTask(taskID: taskID) { mutableTask in
                mutableTask.status = .failed
                mutableTask.lastMessage = "yt-dlp 不可执行: \(settings.ytdlpPath)"
            }
            errorMessage = "yt-dlp 路径不可用，请在设置中修改。"
            return
        }

        let runner = ProcessRunner()
        runners[taskID] = runner
        outputBuffers[taskID] = ""

        updateTask(taskID: taskID) { mutableTask in
            mutableTask.status = .downloading
        }

        let arguments = service.buildArguments(for: task)

        do {
            try runner.run(
                executableURL: executableURL,
                arguments: arguments,
                onOutput: { [weak self] chunk in
                    self?.consumeOutput(chunk, for: taskID)
                },
                onFinish: { [weak self] reason in
                    self?.finishTask(taskID: taskID, reason: reason)
                }
            )
        } catch {
            updateTask(taskID: taskID) { mutableTask in
                mutableTask.status = .failed
                mutableTask.lastMessage = "执行失败: \(error.localizedDescription)"
            }
            runners.removeValue(forKey: taskID)
            outputBuffers.removeValue(forKey: taskID)
        }
    }

    private func consumeOutput(_ chunk: String, for taskID: UUID) {
        guard !chunk.isEmpty else { return }

        updateTask(taskID: taskID) { mutableTask in
            mutableTask.lastMessage = chunk.trimmingCharacters(in: .whitespacesAndNewlines)
        }

        var buffer = (outputBuffers[taskID] ?? "") + chunk
        let lines = buffer.components(separatedBy: .newlines)
        outputBuffers[taskID] = lines.last ?? ""

        for line in lines.dropLast() {
            parseOutputLine(line, for: taskID)
        }

        // keep buffered data bounded in the unlikely case of a very long non-newline chunk
        if let tail = outputBuffers[taskID], tail.count > 4_096 {
            buffer = String(tail.suffix(4_096))
            outputBuffers[taskID] = buffer
        }
    }

    private func parseOutputLine(_ line: String, for taskID: UUID) {
        guard !line.isEmpty else { return }

        if let progress = extractPercent(from: line) {
            updateTask(taskID: taskID) { mutableTask in
                mutableTask.progress = max(0, min(progress / 100.0, 1.0))
            }
        }

        if let destination = extractDestination(from: line) {
            let destinationURL = URL(fileURLWithPath: destination)
            updateTask(taskID: taskID) { mutableTask in
                mutableTask.title = destinationURL.lastPathComponent
                mutableTask.destinationFile = destinationURL
            }
        }
    }

    private func finishTask(taskID: UUID, reason: ProcessRunner.FinishReason) {
        let intent = terminationIntents.removeValue(forKey: taskID)

        defer {
            runners.removeValue(forKey: taskID)
            outputBuffers.removeValue(forKey: taskID)
        }

        guard let index = tasks.firstIndex(where: { $0.id == taskID }) else { return }

        switch reason {
        case .success:
            tasks[index].status = .completed
            tasks[index].progress = 1.0
        case .terminated:
            if intent == .cancel {
                tasks.remove(at: index)
            } else {
                tasks[index].status = .paused
            }
        case .failed(let code):
            tasks[index].status = .failed
            tasks[index].lastMessage = "进程退出码: \(code)"
        }
    }

    private func updateTask(taskID: UUID, _ mutate: (inout DownloadTask) -> Void) {
        guard let index = tasks.firstIndex(where: { $0.id == taskID }) else { return }
        mutate(&tasks[index])
    }

    private func isValidRemoteURL(_ urlString: String) -> Bool {
        guard let url = URL(string: urlString), let scheme = url.scheme?.lowercased() else {
            return false
        }
        return scheme == "http" || scheme == "https"
    }

    private func extractPercent(from output: String) -> Double? {
        guard let range = output.range(of: #"(\d{1,3}(?:\.\d+)?)%"#, options: .regularExpression) else {
            return nil
        }
        let percent = output[range].dropLast()
        return Double(percent)
    }

    private func extractDestination(from line: String) -> String? {
        if let range = line.range(of: "[download] Destination: ") {
            return String(line[range.upperBound...]).trimmingCharacters(in: .whitespacesAndNewlines)
        }

        if let startRange = line.range(of: "Merging formats into \"") {
            let substring = line[startRange.upperBound...]
            if let endQuote = substring.firstIndex(of: "\"") {
                return String(substring[..<endQuote])
            }
        }

        return nil
    }

    private func whichYTDLP() -> String? {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/which")
        process.arguments = ["yt-dlp"]

        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = Pipe()

        do {
            try process.run()
            process.waitUntilExit()
            guard process.terminationStatus == 0 else { return nil }
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            guard let path = String(data: data, encoding: .utf8)?
                .trimmingCharacters(in: .whitespacesAndNewlines),
                !path.isEmpty
            else {
                return nil
            }
            return path
        } catch {
            return nil
        }
    }
}
