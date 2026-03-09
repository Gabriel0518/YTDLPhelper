import AppKit
import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var downloadManager: DownloadManager

    var body: some View {
        TabView {
            Form {
                Section("默认设置") {
                    Picker("默认格式", selection: $downloadManager.settings.defaultFormat) {
                        ForEach(VideoFormat.allCases) { format in
                            Text(format.displayName).tag(format)
                        }
                    }

                    HStack {
                        Text("默认下载位置")
                        Spacer()
                        Text(downloadManager.settings.defaultDownloadPath.lastPathComponent)
                            .foregroundStyle(.secondary)
                        Button("更改...") {
                            selectFolder()
                        }
                    }
                }

                Section("yt-dlp") {
                    TextField("yt-dlp 路径", text: $downloadManager.settings.ytdlpPath)

                    HStack {
                        Button("自动检测") {
                            downloadManager.autoDetectYTDLPPath()
                        }
                        Spacer()
                        Text("Homebrew 常见路径: /opt/homebrew/bin/yt-dlp")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .formStyle(.grouped)
            .tabItem {
                Label("通用", systemImage: "gear")
            }
            .padding(16)
        }
        .frame(width: 520, height: 360)
    }

    private func selectFolder() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.allowsMultipleSelection = false
        panel.directoryURL = downloadManager.settings.defaultDownloadPath

        if panel.runModal() == .OK, let url = panel.url {
            downloadManager.settings.defaultDownloadPath = url
        }
    }
}
