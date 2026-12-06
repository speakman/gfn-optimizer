#!/bin/zsh
set -eu
cd "${0:A:h}"
app="build/GFN Optimizer.app"
target="$(uname -m)-apple-macos14.0"
mkdir -p "$app/Contents/MacOS"
cp App-Info.plist "$app/Contents/Info.plist"
xcrun swiftc -target "$target" Core.swift App.swift -o "$app/Contents/MacOS/GFNOptimizer"
xcrun swiftc -target "$target" Core.swift Daemon.swift -o build/gfn-awdl-helper
codesign --force --sign - "$app"
codesign --force --sign - build/gfn-awdl-helper
