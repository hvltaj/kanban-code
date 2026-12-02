//
//  PtyForkTests.swift
//
//  The child of fork(andExec:) must not inherit the parent's descriptors.
//  A long-lived child (a tmux client) holding the write end of a pipe the
//  parent opened for something else keeps that pipe's reader from ever
//  seeing EOF.
//

#if os(macOS)
import Foundation
import Testing

@testable import SwiftTerm

struct PtyForkTests {

    @Test func childDoesNotInheritParentDescriptors() throws {
        var fds: [Int32] = [0, 0]
        #expect(pipe(&fds) == 0)
        defer {
            close(fds[0])
            close(fds[1])
        }
        let writeEnd = fds[1]

        var size = winsize(ws_row: 24, ws_col: 80, ws_xpixel: 0, ws_ypixel: 0)
        let script = "if [ -e /dev/fd/\(writeEnd) ]; then echo INHERITED; else echo CLEAN; fi"
        guard let (pid, master) = PseudoTerminalHelpers.fork(
            andExec: "/bin/sh", args: ["sh", "-c", script], env: [], desiredWindowSize: &size)
        else {
            Issue.record("fork failed")
            return
        }
        defer { close(master) }

        var output = Data()
        var buffer = [UInt8](repeating: 0, count: 1024)
        let deadline = Date().addingTimeInterval(5)
        while Date() < deadline {
            let n = read(master, &buffer, buffer.count)
            if n <= 0 { break }
            output.append(buffer, count: n)
        }
        var status: Int32 = 0
        waitpid(pid, &status, 0)

        let text = String(decoding: output, as: UTF8.self)
        #expect(text.contains("CLEAN"), "child output: \(text)")
    }
}
#endif
