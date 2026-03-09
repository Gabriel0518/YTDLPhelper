import SwiftUI

@main
struct YTDLPHelperApp: App {
    @StateObject private var downloadManager = DownloadManager()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(downloadManager)
        }
        .defaultSize(width: 980, height: 700)
        .commands {
            CommandMenu("下载") {
                Button("从剪贴板新建下载") {
                    downloadManager.addDownloadFromClipboard()
                }
                .keyboardShortcut("n", modifiers: .command)

                Button("暂停全部") {
                    downloadManager.pauseAll()
                }
                .keyboardShortcut("p", modifiers: [.command, .shift])

                Button("清空已完成") {
                    downloadManager.clearCompletedTasks()
                }
            }
        }

        Settings {
            SettingsView()
                .environmentObject(downloadManager)
        }
    }
}
