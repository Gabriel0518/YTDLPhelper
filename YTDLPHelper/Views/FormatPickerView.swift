import SwiftUI

struct FormatPickerView: View {
    @Binding var selectedFormat: VideoFormat

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("下载格式")
                .font(.headline)

            Picker("格式", selection: $selectedFormat) {
                ForEach(VideoFormat.allCases) { format in
                    Text(format.displayName).tag(format)
                }
            }
            .pickerStyle(.menu)
        }
    }
}
