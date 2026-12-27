import Darwin
import Foundation
import XCTest
@testable import ShadowTrackerCore

final class CLIShutdownTests: XCTestCase {
    private func directory() throws -> URL {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("cli-\(UUID())", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        addTeardownBlock { try FileManager.default.removeItem(at: folder) }
        return folder
    }

    func testIgnoringTerminationCannotWriteAfterTimeout() async throws {
        try await checkShutdown(cancel: false)
    }

    func testIgnoringTerminationCannotWriteAfterCancellation() async throws {
        try await checkShutdown(cancel: true)
    }

    func testCooperativeCommandGetsTerminationBeforeEscalation() async throws {
        let marker = try directory().appendingPathComponent("graceful")
        let script = """
        trap 'echo stopped > "$1"; exit 0' TERM
        for i in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20; do /bin/sleep 0.02; done
        """
        let result = await ProbeUtilities.runProcess(executablePath: "/bin/sh",
                                                     arguments: ["-c", script, "fixture", marker.path],
                                                     timeoutSeconds: 0.2)
        XCTAssertNil(result)
        XCTAssertEqual(try String(contentsOf: marker, encoding: .utf8), "stopped\n")
    }

    private func checkShutdown(cancel: Bool) async throws {
        let root = try directory()
        let ready = root.appendingPathComponent("ready")
        let late = root.appendingPathComponent("late")
        // The shell is the direct child. Its sleep may finish independently.
        let script = #"trap '' TERM; echo $$ > "$1"; /bin/sleep 0.65; echo late > "$2""#
        let task = Task {
            await ProbeUtilities.runProcess(executablePath: "/bin/sh",
                                            arguments: ["-c", script, "fixture", ready.path, late.path],
                                            timeoutSeconds: cancel ? 5 : 0.2)
        }
        defer { task.cancel() }
        let deadline = ContinuousClock.now + .seconds(2)
        while !FileManager.default.fileExists(atPath: ready.path) && ContinuousClock.now < deadline {
            try await Task.sleep(for: .milliseconds(5))
        }
        let start = ContinuousClock.now
        if cancel { task.cancel() }
        let result = await task.value
        XCTAssertNil(result)
        XCTAssertLessThan(ContinuousClock.now - start, .seconds(1))
        let text = try String(contentsOf: ready, encoding: .utf8).trimmingCharacters(in: .whitespacesAndNewlines)
        let pid = try XCTUnwrap(pid_t(text))
        guard pid > 1 else { return XCTFail("Missing fixture PID") }
        let waited = waitpid(pid, nil, WNOHANG)
        let error = errno
        XCTAssertEqual(waited, -1, "The direct child should already be reaped")
        XCTAssertEqual(error, ECHILD)
        try await Task.sleep(for: .milliseconds(750))
        XCTAssertFalse(FileManager.default.fileExists(atPath: late.path))
    }

    func testExitedParentDoesNotWaitForOrTerminateDescendantHoldingPipe() async throws {
        let marker = try directory().appendingPathComponent("descendant")
        // The descendant must keep the pipe open until this test observes
        // the parent's exit. A fixed sleep races host scheduling under load.
        let release = marker.appendingPathExtension("release")
        let script = """
        (
            i=0
            while [ ! -f "$2" ] && [ "$i" -lt 200 ]; do
                /bin/sleep 0.02
                i=$((i + 1))
            done
            [ -f "$2" ] && echo alive > "$1"
        ) & printf done; exit 7
        """
        let result = await ProbeUtilities.runProcess(executablePath: "/bin/sh",
                                                     arguments: ["-c", script, "fixture", marker.path, release.path],
                                                     timeoutSeconds: 0.4)
        XCTAssertEqual(result?.exitCode, 7)
        XCTAssertEqual(result?.stdout, "done")
        XCTAssertFalse(FileManager.default.fileExists(atPath: marker.path))
        try Data().write(to: release, options: .atomic)
        let deadline = ContinuousClock.now + .seconds(2)
        while (try? Data(contentsOf: marker)) != Data("alive\n".utf8), ContinuousClock.now < deadline {
            try await Task.sleep(for: .milliseconds(5))
        }
        XCTAssertEqual(try String(contentsOf: marker, encoding: .utf8), "alive\n")
    }

    func testRepeatedFailuresClosePipesAndPreserveArgumentBoundaries() async {
        func descriptorCount() -> Int {
            (0..<min(getdtablesize(), 1024)).filter { fcntl($0, F_GETFD) != -1 }.count
        }
        let warm = await ProbeUtilities.runProcess(executablePath: "/bin/echo", arguments: ["ready"])
        XCTAssertEqual(warm?.exitCode, 0)
        let before = descriptorCount()
        for _ in 0..<6 {
            let missing = await ProbeUtilities.runProcess(executablePath: "/nonexistent-\(UUID())", arguments: [])
            XCTAssertNil(missing)
            let overflow = await ProbeUtilities.runProcess(executablePath: "/bin/sh",
                arguments: ["-c", "printf '%1048577s' x"], timeoutSeconds: 3)
            XCTAssertNil(overflow)
        }
        let next = await ProbeUtilities.runProcess(executablePath: "/bin/sh",
            arguments: ["-c", #"printf '%s' "$1"; printf '%s' "$FIXTURE" >&2"#, "fixture", "one two $3"],
            environmentOverrides: ["FIXTURE": "test value"])
        XCTAssertEqual(next?.stdout, "one two $3")
        XCTAssertEqual(next?.stderr, "test value")
        XCTAssertLessThanOrEqual(descriptorCount(), before + 2)
    }
}
