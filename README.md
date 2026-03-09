# YTDLPHelper

`YTDLPHelper` 是一个基于 SwiftUI 的 macOS 下载助手，通过图形界面调用 `yt-dlp`。

## 运行要求

- macOS 13+
- Xcode 15+（推荐）
- 已安装 `yt-dlp`

安装 `yt-dlp`:

```bash
brew install yt-dlp
```

## 本地编译（SwiftPM）

```bash
swift build
```

## 在 Xcode 中打开（推荐）

1. 打开 Xcode
2. 选择 `File -> Open...`
3. 打开此目录中的 `YTDLPHelper.xcodeproj`
4. 选择 Scheme `YTDLPHelper` 后运行

## 关于 `Package.swift` 直接运行

`Package.swift` 目标是 SwiftPM 可执行程序，不是标准 `.app` bundle。  
如果直接在 Xcode 运行 package，可能出现 `missing main bundle identifier` 相关报错。  
请改用 `YTDLPHelper.xcodeproj` 运行。
