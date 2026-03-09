import Foundation

struct YTDLPService {
    func executableURL(path: String) -> URL {
        URL(fileURLWithPath: path)
    }

    func buildArguments(for task: DownloadTask) -> [String] {
        let outputTemplate = task.outputPath
            .appendingPathComponent("%(title)s.%(ext)s")
            .path

        return [
            "-f", task.format.rawValue,
            "--newline",
            "--progress",
            "--no-color",
            "-o", outputTemplate,
            task.url
        ]
    }
}
