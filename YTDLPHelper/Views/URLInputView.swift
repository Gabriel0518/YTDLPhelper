import SwiftUI

struct URLInputView: View {
    @Binding var url: String
    var onPaste: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("视频地址")
                .font(.headline)

            HStack(spacing: 10) {
                TextField("粘贴视频 URL...", text: $url, axis: .vertical)
                    .textFieldStyle(.roundedBorder)

                Button("粘贴", action: onPaste)
            }
        }
    }
}
