#!/bin/bash
# 编译签名后再正常退出旧版。临时包与目标同卷，可直接交换，不留下第二份应用。
set -euo pipefail
cd "$(dirname "$0")"

swift build -c release --product StickyNotes
stage=$(mktemp -d /Applications/.StickyNotes.XXXXXXXX)
trap 'rm -rf "$stage"' EXIT
app="$stage/StickyNotes.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp .build/release/StickyNotes "$app/Contents/MacOS/StickyNotes"
cp Resources/Info.plist "$app/Contents/Info.plist"
cp Resources/AppIcon.icns "$app/Contents/Resources/AppIcon.icns"
codesign --force -s - "$app"
codesign --verify --strict "$app"

swift - "$app" <<'SWIFT'
import AppKit
import Darwin

let incoming = CommandLine.arguments[1]
let destination = "/Applications/StickyNotes.app"
let identifier = "com.simony3.stickynotes"
let replacing = FileManager.default.fileExists(atPath: destination)
if replacing && Bundle(path: destination)?.bundleIdentifier != identifier {
    print("目标目录中存在其他应用，已取消安装。")
    exit(1)
}

for app in NSRunningApplication.runningApplications(withBundleIdentifier: identifier) {
    guard app.terminate() else { print("旧版未能正常退出，已取消安装。"); exit(1) }
    let deadline = Date(timeIntervalSinceNow: 15)
    while !app.isTerminated && Date() < deadline {
        RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.1))
    }
    guard app.isTerminated else { print("旧版仍在运行，已取消安装。"); exit(1) }
}

let flag = replacing ? RENAME_SWAP : RENAME_EXCL
guard renamex_np(incoming, destination, UInt32(flag)) == 0 else {
    perror("安装失败")
    exit(1)
}
SWIFT
echo "已安装。启动命令为 open /Applications/StickyNotes.app"
