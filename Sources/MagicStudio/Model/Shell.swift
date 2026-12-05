import Foundation

/// Bir komut çalıştırır ve standart çıktısını döner.
@discardableResult
func runCommand(_ path: String, _ args: [String]) -> (output: Data, success: Bool) {
    let process = Process()
    process.executableURL = URL(fileURLWithPath: path)
    process.arguments = args
    let pipe = Pipe()
    process.standardOutput = pipe
    process.standardError = FileHandle.nullDevice
    do {
        try process.run()
    } catch {
        return (Data(), false)
    }
    let data = pipe.fileHandleForReading.readDataToEndOfFile()
    process.waitUntilExit()
    return (data, process.terminationStatus == 0)
}
