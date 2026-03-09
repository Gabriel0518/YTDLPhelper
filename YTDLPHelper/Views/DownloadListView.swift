import SwiftUI

struct DownloadListView: View {
    @EnvironmentObject private var downloadManager: DownloadManager

    private var activeTasks: [DownloadTask] {
        downloadManager.tasks.filter { task in
            task.status == .waiting || task.status == .downloading || task.status == .paused
        }
    }

    private var completedTasks: [DownloadTask] {
        downloadManager.tasks.filter { $0.status == .completed }
    }

    private var failedTasks: [DownloadTask] {
        downloadManager.tasks.filter { $0.status == .failed }
    }

    var body: some View {
        List {
            if !activeTasks.isEmpty {
                Section("进行中") {
                    ForEach(activeTasks) { task in
                        DownloadRowView(task: task)
                    }
                }
            }

            if !failedTasks.isEmpty {
                Section("失败") {
                    ForEach(failedTasks) { task in
                        DownloadRowView(task: task)
                    }
                }
            }

            if !completedTasks.isEmpty {
                Section("已完成") {
                    ForEach(completedTasks) { task in
                        DownloadRowView(task: task)
                    }
                }
            }
        }
        .listStyle(.sidebar)
        .navigationTitle("下载列表")
    }
}

struct DownloadRowView: View {
    let task: DownloadTask

    @EnvironmentObject private var downloadManager: DownloadManager

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                statusIcon
                Text(task.title)
                    .lineLimit(1)
                Spacer()
            }

            if task.status == .downloading {
                ProgressView(value: task.progress)
                    .progressViewStyle(.linear)
                Text("\(Int(task.progress * 100))%")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else if task.status == .failed, let lastMessage = task.lastMessage, !lastMessage.isEmpty {
                Text(lastMessage)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
        }
        .padding(.vertical, 4)
        .contextMenu {
            if task.status == .completed {
                Button("在 Finder 中显示") {
                    downloadManager.openInFinder(task)
                }
            }

            if task.status == .failed || task.status == .paused {
                Button("重试") {
                    downloadManager.retryTask(task)
                }
            }

            if task.status == .downloading || task.status == .waiting {
                Button("暂停") {
                    downloadManager.pauseTask(task)
                }
            }

            Button("取消", role: .destructive) {
                downloadManager.cancelTask(task)
            }
        }
    }

    @ViewBuilder
    private var statusIcon: some View {
        switch task.status {
        case .waiting:
            Image(systemName: "clock")
                .foregroundStyle(.orange)
        case .downloading:
            Image(systemName: "arrow.down.circle")
                .foregroundStyle(.blue)
        case .completed:
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(.green)
        case .failed:
            Image(systemName: "xmark.circle.fill")
                .foregroundStyle(.red)
        case .paused:
            Image(systemName: "pause.circle")
                .foregroundStyle(.gray)
        }
    }
}
