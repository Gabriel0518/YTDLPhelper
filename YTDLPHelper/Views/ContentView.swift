import AppKit
import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var downloadManager: DownloadManager
    @State private var inputURL = ""
    @State private var selectedFormat: VideoFormat = .best

    var body: some View {
        NavigationSplitView {
            DownloadListView()
                .frame(minWidth: 320)
        } detail: {
            VStack(alignment: .leading, spacing: 20) {
                HStack(spacing: 12) {
                    Image(systemName: "arrow.down.circle.fill")
                        .font(.system(size: 34))
                        .foregroundStyle(.blue)
                    Text("视频下载助手")
                        .font(.largeTitle.weight(.semibold))
                }

                URLInputView(url: $inputURL) {
                    if let clipboard = NSPasteboard.general.string(forType: .string) {
                        inputURL = clipboard
                    }
                }

                FormatPickerView(selectedFormat: $selectedFormat)

                downloadPathRow

                Spacer(minLength: 0)

                Button(action: startDownload) {
                    Label("开始下载", systemImage: "arrow.down.circle")
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .disabled(inputURL.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
            .padding(24)
            .frame(minWidth: 540, minHeight: 480)
        }
        .navigationTitle("YT-DLP Helper")
        .onAppear {
            selectedFormat = downloadManager.settings.defaultFormat
        }
        .alert(
            "提示",
            isPresented: Binding(
                get: { downloadManager.errorMessage != nil },
                set: { isPresented in
                    if !isPresented {
                        downloadManager.errorMessage = nil
                    }
                }
            )
        ) {
            Button("确定", role: .cancel) {}
        } message: {
            Text(downloadManager.errorMessage ?? "")
        }
    }

    private var downloadPathRow: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("保存位置")
                .font(.headline)

            HStack {
                Text(downloadManager.settings.defaultDownloadPath.path)
                    .lineLimit(1)
                    .truncationMode(.middle)
                    .foregroundStyle(.secondary)
                Spacer()
                Button("选择...") {
                    selectDownloadFolder()
                }
            }
            .padding(12)
            .background(.quaternary.opacity(0.35))
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
    }

    private func startDownload() {
        let normalizedURL = inputURL.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !normalizedURL.isEmpty else { return }
        downloadManager.addDownload(url: normalizedURL, format: selectedFormat)
        inputURL = ""
    }

    private func selectDownloadFolder() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.allowsMultipleSelection = false
        panel.message = "选择下载保存目录"
        panel.directoryURL = downloadManager.settings.defaultDownloadPath

        if panel.runModal() == .OK, let url = panel.url {
            downloadManager.settings.defaultDownloadPath = url
        }
    }
}
