import Foundation

final class ProcessRunner: @unchecked Sendable {
    enum FinishReason: Equatable {
        case success
        case failed(code: Int32)
        case terminated
    }

    private var process: Process?
    private var outputPipe: Pipe?
    private(set) var isRunning = false
    private var wasManuallyTerminated = false

    func run(
        executableURL: URL,
        arguments: [String],
        onOutput: @escaping @MainActor (String) -> Void,
        onFinish: @escaping @MainActor (FinishReason) -> Void
    ) throws {
        guard !isRunning else { return }

        let process = Process()
        process.executableURL = executableURL
        process.arguments = arguments

        let outputPipe = Pipe()
        process.standardOutput = outputPipe
        process.standardError = outputPipe

        self.process = process
        self.outputPipe = outputPipe
        self.isRunning = true
        self.wasManuallyTerminated = false

        outputPipe.fileHandleForReading.readabilityHandler = { handle in
            let data = handle.availableData
            guard !data.isEmpty, let output = String(data: data, encoding: .utf8), !output.isEmpty else {
                return
            }

            Task { @MainActor in
                onOutput(output)
            }
        }

        process.terminationHandler = { [weak self] process in
            guard let self else { return }

            self.outputPipe?.fileHandleForReading.readabilityHandler = nil
            self.isRunning = false

            let reason: FinishReason
            if self.wasManuallyTerminated {
                reason = .terminated
            } else if process.terminationStatus == 0 {
                reason = .success
            } else {
                reason = .failed(code: process.terminationStatus)
            }

            Task { @MainActor in
                onFinish(reason)
            }
        }

        try process.run()
    }

    func terminate() {
        guard let process, process.isRunning else { return }
        wasManuallyTerminated = true
        process.terminate()
    }
}
