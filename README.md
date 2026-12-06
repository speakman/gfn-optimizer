# GFN Optimizer

A macOS menu bar utility that temporarily takes the Apple Wireless Direct Link interface (`awdl0`) down while the native GeForce NOW app runs. It records the initial interface state and restores it when GeForce NOW exits. This can help when AWDL activity coincides with streaming interruptions. AirDrop and other AWDL-dependent features may be unavailable during that time.

## Build and install

Requires macOS 14 or later and the Xcode Command Line Tools (`xcode-select --install`). Review the scripts before granting administrator privileges to the installer.

```sh
./build.sh
./Install.command
```

The installer adds a root LaunchDaemon for the interface changes and a user LaunchAgent for the menu bar and notifications. Allow notifications if desired. The menu shows **GFN ●** when AWDL is paused, **GFN ○** when idle, and **GFN !** if attention is needed. Quit the GeForce NOW app completely to trigger restoration.

Run `./Uninstall.command` to remove both components.

## Test

```sh
mkdir -p build
xcrun swiftc -target "$(uname -m)-apple-macos14.0" Core.swift tests/main.swift -o build/core-tests
./build/core-tests
```

Independent utility. GeForce NOW is a trademark of NVIDIA.
