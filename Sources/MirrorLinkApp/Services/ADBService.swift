import Foundation

struct ADBSnapshot: Sendable {
    let devices: [AndroidDevice]
    let diagnostics: [String]
    /// UI rows may merge one phone's transports; recovery must still see every
    /// independently authenticated route rather than inheriting that UI choice.
    let rawRoutes: [AndroidDevice]

    init(devices: [AndroidDevice], diagnostics: [String], rawRoutes: [AndroidDevice]? = nil) {
        self.devices = devices
        self.diagnostics = diagnostics
        self.rawRoutes = rawRoutes ?? devices
    }
}

struct ADBService: Sendable {
    let paths: ToolPaths

    func snapshot(method: ConnectionMethod, additionalSockets: [String] = []) -> ADBSnapshot {
        var allDevices: [AndroidDevice] = []
        var rawRoutes: [AndroidDevice] = []
        var diagnostics: [String] = []

        // Query running tool daemons first. An explicit host is connect-only.
        let shared: [String?] = ["tcp:127.0.0.1:5040", "tcp:127.0.0.1:5038"]
        let sockets: [String?] = method == .wired ? shared + [nil]
            : additionalSockets.map(Optional.some) + shared + ["tcp:127.0.0.1:5037"]
        for socket in sockets {
            // Start the default USB daemon only if no existing tool has a wired device.
            let overrides = ["ADB_SERVER_SOCKET": socket ?? (allDevices.isEmpty ? "tcp:5037" : "tcp:127.0.0.1:5037")]

            let result = ProcessRunner.run(
                executablePath: paths.adb.path,
                arguments: ["devices", "-l"],
                environmentOverrides: overrides,
                timeout: 6
            )

            if result.succeeded {
                let devices = ADBDeviceParser.parse(result.stdout, adbSocket: socket)
                for var device in devices where method.accepts(device) {
                    if device.state == .ready {
                        let metadata = ProcessRunner.run(executablePath: paths.adb.path,
                            arguments: ["-s", device.serial, "shell", AndroidDevice.brandQuery],
                            environmentOverrides: overrides, timeout: 2)
                        if metadata.succeeded { device.brand = AndroidDevice.brand(fromProperties: metadata.stdout) }
                    }
                    if device.isWireless && device.state == .ready {
                        device.hardwareSerial = ADBDeviceIdentity.hardwareSerial(from: ProcessRunner.run(
                            executablePath: paths.adb.path,
                            arguments: ["-s", device.serial, "shell", "getprop", "ro.serialno"],
                            environmentOverrides: overrides,
                            timeout: 2
                        ))
                    }
                    rawRoutes.append(device)
                    if let existing = allDevices.firstIndex(where: { $0.id == device.id }) {
                        allDevices[existing] = ADBDeviceIdentity.preferred(allDevices[existing], device)
                    } else {
                        allDevices.append(device)
                    }
                }
            } else {
                let error = result.timedOut ? L10n.tr("扫描超时，请检查 USB / Wi-Fi 连接后刷新。") : result.stderr.trimmingCharacters(in: .whitespacesAndNewlines)
                // An absent connect-only endpoint is normal.
                if !error.isEmpty && (!error.contains("cannot connect") || (socket == nil && allDevices.isEmpty)) {
                    let label = socket?.hasPrefix("localfilesystem:") == true ? "MirrorLink Wireless" : (socket ?? "ADB 5037")
                    diagnostics.append("\(label): \(error)")
                }
            }
        }

        allDevices.sort {
            if $0.state == $1.state { return $0.displayName.localizedCaseInsensitiveCompare($1.displayName) == .orderedAscending }
            return stateRank($0.state) < stateRank($1.state)
        }
        return ADBSnapshot(devices: allDevices, diagnostics: diagnostics, rawRoutes: rawRoutes)
    }

    private func stateRank(_ state: DeviceConnectionState) -> Int {
        switch state {
        case .ready: return 0
        case .unauthorized: return 1
        case .offline: return 2
        case .unknown: return 3
        }
    }
}
