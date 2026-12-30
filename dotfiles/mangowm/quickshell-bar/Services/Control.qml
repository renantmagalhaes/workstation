pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// State and actions for the control centre.
//
// Event-driven: `nmcli monitor` and `gdbus monitor` (bluez, power-profiles)
// run for the life of the shell and any line they print schedules a coalesced
// state probe (control.sh). A slow fallback poll covers anything the watchers
// miss, and watchers that exit are restarted.
//
// Backed by scripts/control.sh rather than Quickshell.Networking /
// Quickshell.Bluetooth: those modules exist in this build but report nothing
// here (zero network devices, null bluetooth adapter) despite NetworkManager
// and bluez being active. If a later Quickshell fixes them, the tiles can move
// over without the UI changing.
Singleton {
    id: root

    property bool wifiRadio: false
    property string wifiDevice: ""
    property string wifiState: ""
    property string wifiSsid: ""

    property string ethDevice: ""
    property string ethState: ""
    property bool ethCarrier: false
    property int ethSpeed: 0
    property string ethMac: ""
    property string ethIp: ""
    property string ethGateway: ""
    property string ethModel: ""
    property string ethUuid: ""

    property bool btPowered: false
    property var btDevices: []

    readonly property bool dnd: Notifs.dnd
    property string profile: ""

    property var wifiNetworks: []
    // Set by the control centre while its Wi-Fi list is on screen. Scans only
    // run then -- nothing else reads the list, so there is no point waking
    // nmcli every few seconds in the background.
    property bool wifiListVisible: false
    onWifiListVisibleChanged: if (wifiListVisible && wifiRadio) scanWifi()
    // A scan takes a few seconds; without this the list reads
    // "No networks found" while it is still working.
    property bool scanning: false
    property string wifiPromptSsid: ""
    readonly property bool wifiPromptOpen: wifiPromptSsid !== ""
    property string wifiConnectingSsid: ""
    property string wifiError: ""

    // Idle inhibit is kept here so a single service backs every tile. The
    // IdleInhibitor object itself has to be attached to the bar's window, so it
    // lives in Bar.qml and just reads this flag.
    property bool keepAwake: false

    readonly property var profiles: ["performance", "balanced", "power-saver"]

    readonly property bool ethConnected: ethState === "connected"
    readonly property string ethSpeedText: {
        if (!ethCarrier || ethSpeed <= 0) return "";
        if (ethSpeed >= 1000) return `${(ethSpeed / 1000).toFixed(0)} Gbps`;
        return `${ethSpeed} Mbps`;
    }
    readonly property bool wifiConnected: wifiSsid !== ""
    readonly property var btConnectedDevices: (btDevices ?? []).filter(d => d.connected)


    readonly property string btSummary: {
        if (!btPowered) return "off";
        const connected = btConnectedDevices;
        if (connected.length === 1) return connected[0].name;
        if (connected.length > 1) return `${connected.length} connected`;
        return "on";
    }

    onWifiRadioChanged: {
        if (wifiRadio) {
            if (wifiListVisible) scanWifi();
        } else {
            wifiNetworks = [];
            closeWifiPrompt();
        }
    }

    function toggleEth(device) {
        act(["eth-toggle", device ?? ethDevice]);
    }

    function connectEth(device) {
        act(["eth-connect", device ?? ethDevice]);
    }

    function disconnectEth(device) {
        act(["eth-disconnect", device ?? ethDevice]);
    }

    function editConnection(uuidOrDev) {
        act(["edit-connection", uuidOrDev ?? ethUuid ?? ethDevice]);
    }

    function openEditor() {
        act(["open-editor"]);
    }

    function copyToClipboard(text) {
        if (!text) return;
        Quickshell.execDetached(["sh", "-c", 'printf "%s" "$1" | wl-copy', "sh", text]);
    }

    function toggleWifi() {
        act(["wifi", wifiRadio ? "off" : "on"]);
    }

    function toggleBt() {
        act(["bt", btPowered ? "off" : "on"]);
    }

    function toggleDnd() {
        Notifs.toggleDnd();
    }

    function toggleKeepAwake() {
        keepAwake = !keepAwake;
    }

    function cycleProfile() {
        const index = profiles.indexOf(profile);
        act(["profile", profiles[(index + 1) % profiles.length]]);
    }

    function toggleBtDevice(device) {
        if (!device?.mac) return;
        act([device.connected ? "bt-disconnect" : "bt-connect", device.mac]);
    }

    function openWifiPrompt(ssid) {
        if (!ssid) return;
        wifiError = "";
        wifiPromptSsid = ssid;
    }

    function closeWifiPrompt() {
        wifiPromptSsid = "";
        wifiError = "";
    }

    // Picking a network while another attempt is running cancels that one and
    // starts this one as soon as it has wound down.
    property var _queuedConnect: null

    function connectWifi(ssid, password) {
        if (!ssid) return;
        if (wifiConnector.running) {
            _queuedConnect = { ssid: ssid, password: password ?? "" };
            cancelWifiConnect();
            return;
        }
        wifiError = "";
        wifiConnector.cancelled = false;
        wifiConnector.cancelMessage = "";
        wifiConnector.targetSsid = ssid;
        // Handed over on stdin once the process is up (see onStarted), then
        // dropped: it never sits in argv, the environment, or here.
        wifiConnector.pendingSecret = password ?? "";
        wifiConnector.stdinEnabled = true;
        wifiConnector.command = ["bash", Paths.script("control.sh"), "wifi-connect", ssid];
        wifiConnector.running = true;
        if (!wifiConnector.running) {
            wifiConnector.pendingSecret = "";
            wifiError = "Couldn't start the connection helper";
            return;
        }
        wifiConnectingSsid = ssid;
        connectWatchdog.restart();
    }

    function disconnectWifi() {
        wifiError = "";
        wifiPromptSsid = "";
        act(["wifi-disconnect"]);
    }

    // Abort a connection attempt. control.sh traps the signal: it stops
    // nmcli, deactivates the activation if it is still in progress (never a
    // working connection) and deletes a profile it created for this attempt.
    function cancelWifiConnect() {
        if (!wifiConnector.running) {
            // Nothing is actually running -- never leave the UI stuck on a
            // stale "Connecting…".
            wifiConnectingSsid = "";
            return;
        }
        wifiConnector.cancelled = true;
        wifiConnector.signal(15);
        cancelKill.restart();
    }

    // Delete every saved profile for ssid. Errors (e.g. a system-wide profile
    // whose admin prompt was dismissed) surface as wifiError.
    function forgetWifi(ssid) {
        if (!ssid || forgetter.running) return;
        wifiError = "";
        if (wifiPromptSsid === ssid) wifiPromptSsid = "";
        forgetter.command = ["bash", Paths.script("control.sh"), "wifi-forget", ssid];
        forgetter.running = true;
    }

    // Two passes: NetworkManager's cached results first -- instant, and they
    // already include the network you're on -- then a real scan, which can
    // take several seconds when the cache is stale. The list fills in at
    // once and refreshes when the scan lands, instead of sitting empty.
    property string _scanNext: ""

    function scanWifi(forceRescan) {
        if (!wifiRadio && wifiDevice === "") return;
        // Stop any pass in flight first: its exit handler must not see the
        // new state below and fire the second pass early.
        _scanNext = "";
        lister.running = false;
        scanning = true;
        scanGuard.restart();
        _scanNext = forceRescan ? "--rescan" : "auto";
        lister.command = ["bash", Paths.script("control.sh"), "wifi-list", "--cached"];
        lister.running = true;
    }

    function _runScanPass() {
        // A stale exit (from a pass that scanWifi() replaced) can land while
        // the new cached pass is running; that pass's own exit will come
        // back here.
        if (lister.running || _scanNext === "") return;
        const mode = _scanNext;
        _scanNext = "";
        lister.command = mode === "--rescan"
            ? ["bash", Paths.script("control.sh"), "wifi-list", "--rescan"]
            : ["bash", Paths.script("control.sh"), "wifi-list"];
        lister.running = true;
    }

    Timer {
        id: scanGuard
        interval: 10000
        onTriggered: root.scanning = false
    }

    function act(args) {
        runner.running = false;
        runner.command = ["bash", Paths.script("control.sh")].concat(args);
        runner.running = true;
        // bluetoothctl and nmcli take a moment to settle, so nudge the poll
        // rather than waiting out the full interval.
        settle.restart();
    }

    Process {
        id: runner
    }

    Process {
        id: wifiConnector
        property string targetSsid: ""
        property string lastErr: ""
        property bool failed: false
        // Set by cancelWifiConnect(): the failure that follows is expected
        // and not worth an error message.
        property bool cancelled: false
        // What to show once a cancelled attempt has wound down: nothing for a
        // user cancel, a reason when the watchdog pulled the plug.
        property string cancelMessage: ""
        property string pendingSecret: ""

        onStarted: {
            lastErr = "";
            failed = false;
            write(pendingSecret + "\n");
            pendingSecret = "";
            stdinEnabled = false;   // closes stdin; the script reads one line
        }


        function applyFailure(msg) {
            if (cancelled) {
                root.wifiError = cancelMessage;
                return;
            }
            const cleaned = (msg ?? "").trim() || "Failed to connect to Wi-Fi";
            root.wifiError = cleaned;
            // If an existing saved profile lacks or has invalid secrets, open
            // the password prompt so the user can enter a new passphrase.
            if (root.wifiPromptSsid === "" && targetSsid !== "" && /secret|password|psk|auth/i.test(cleaned)) {
                root.wifiPromptSsid = targetSsid;
            }
        }

        stderr: StdioCollector {
            onStreamFinished: {
                wifiConnector.lastErr = (text ?? "").trim();
                if (wifiConnector.failed && wifiConnector.lastErr !== "") {
                    wifiConnector.applyFailure(wifiConnector.lastErr);
                }
            }
        }

        onExited: (code, status) => {
            root.wifiConnectingSsid = "";
            connectWatchdog.stop();
            cancelKill.stop();
            if (root._queuedConnect) {
                const next = root._queuedConnect;
                root._queuedConnect = null;
                Qt.callLater(() => root.connectWifi(next.ssid, next.password));
            }
            if (code === 0) {
                root.wifiPromptSsid = "";
                root.wifiError = "";
                root._runProbe();
                settle.restart();
            } else {
                wifiConnector.failed = true;
                wifiConnector.applyFailure(wifiConnector.lastErr);
            }
        }
    }

    Timer {
        id: settle
        interval: 1200
        onTriggered: {
            root._runProbe();
            if (root.wifiListVisible && root.wifiRadio && !root.scanning) {
                root.scanWifi();
            }
        }
    }

    // ---- State probe scheduling --------------------------------------------
    // Watchers can emit bursts (a reconnect prints a dozen nmcli lines, bluez
    // streams PropertiesChanged), so requests are coalesced: the first one in
    // a quiet period arms a short timer and later ones ride along. A probe
    // already in flight is never killed; one more runs after it instead.
    //
    // Watcher-driven probes are also rate-limited to one per `_probeGapMs`
    // measured from the end of the previous one. Without that, a continuous
    // source -- bluez streaming RSSI while any client runs discovery -- keeps
    // control.sh (and its ~15 nmcli/bluetoothctl children) running back to
    // back. Probes after the user's own actions go through `settle` and are
    // not limited.
    property bool _probePending: false
    property real _lastProbeEnd: 0
    readonly property int _probeGapMs: 2500

    function _requestProbe() {
        if (probeDebounce.running) return;
        const sinceLast = Date.now() - _lastProbeEnd;
        probeDebounce.interval = Math.max(400, _probeGapMs - sinceLast);
        probeDebounce.start();
    }

    function _runProbe() {
        if (probe.running) {
            _probePending = true;
            return;
        }
        probe.running = true;
    }

    Timer {
        id: probeDebounce
        interval: 400
        onTriggered: root._runProbe()
    }

    Process {
        id: probe
        command: ["bash", Paths.script("control.sh")]

        onExited: {
            root._lastProbeEnd = Date.now();
            if (root._probePending) {
                root._probePending = false;
                root._requestProbe();
            }
        }

        stdout: SplitParser {
            splitMarker: "\n"
            onRead: data => {
                if (!data) return;
                let parsed;
                try {
                    parsed = JSON.parse(data);
                } catch (e) {
                    return;
                }

                root.wifiRadio = parsed.wifi?.radio === true;
                root.wifiDevice = parsed.wifi?.device ?? "";
                root.wifiState = parsed.wifi?.state ?? "";
                root.wifiSsid = parsed.wifi?.ssid ?? "";
                root.ethDevice = parsed.eth?.device ?? "";
                root.ethState = parsed.eth?.state ?? "";
                root.ethCarrier = parsed.eth?.carrier === true;
                root.ethSpeed = parsed.eth?.speed ? parseInt(parsed.eth.speed) : 0;
                root.ethMac = parsed.eth?.mac ?? "";
                root.ethIp = parsed.eth?.ip ?? "";
                root.ethGateway = parsed.eth?.gateway ?? "";
                root.ethModel = parsed.eth?.model ?? "";
                root.ethUuid = parsed.eth?.uuid ?? "";
                root.btPowered = parsed.bt?.powered === true;
                root.btDevices = parsed.bt?.devices ?? [];
                root.profile = parsed.profile ?? "";

                if (root.wifiListVisible && root.wifiRadio && (root.wifiNetworks?.length ?? 0) === 0 && !root.scanning) {
                    root.scanWifi();
                }
            }
        }
    }

    Process {
        id: lister
        command: ["bash", Paths.script("control.sh"), "wifi-list"]

        stdout: StdioCollector {
            onStreamFinished: {
                if (text && text.trim().length > 0) {
                    try {
                        const parsed = JSON.parse(text);
                        if (Array.isArray(parsed)) {
                            root.wifiNetworks = parsed;
                        }
                    } catch (e) {
                        console.warn("Failed to parse wifi networks:", e);
                    }
                }
            }
        }

        onExited: {
            if (root._scanNext !== "") {
                Qt.callLater(root._runScanPass);
                return;
            }
            root.scanning = false;
            scanGuard.stop();
        }
    }

    // Belt and braces over nmcli's own 30 s limit: whatever happens, the UI
    // never sits on "Connecting…" for longer than this.
    Timer {
        id: connectWatchdog
        interval: 45000
        onTriggered: {
            if (!wifiConnector.running) {
                root.wifiConnectingSsid = "";
                return;
            }
            wifiConnector.cancelMessage = "Timed out waiting for the network";
            root.cancelWifiConnect();
        }
    }

    // If the helper doesn't wind down after a cancel, kill it outright.
    Timer {
        id: cancelKill
        interval: 4000
        onTriggered: if (wifiConnector.running) wifiConnector.signal(9)
    }

    Process {
        id: forgetter

        stderr: StdioCollector {
            onStreamFinished: {
                const err = (text ?? "").trim();
                if (err !== "") root.wifiError = err;
            }
        }

        onExited: {
            root._runProbe();
            if (root.wifiListVisible && root.wifiRadio) root.scanWifi();
        }
    }

    // ---- Watchers -----------------------------------------------------------
    // stdbuf keeps their output line-buffered when writing into a pipe;
    // otherwise events would sit in a 4 KiB stdio buffer.
    Process {
        id: nmWatch
        running: true
        command: ["stdbuf", "-oL", "nmcli", "monitor"]
        stdout: SplitParser {
            onRead: root._requestProbe()
        }
        onExited: watchRestart.start()
    }

    // gdbus monitor subscribes with ordinary match rules (no eavesdropping or
    // BecomeMonitor, which the system bus denies to normal users) and follows
    // the name to a new owner if the daemon restarts.
    Process {
        id: btWatch
        running: true
        command: ["stdbuf", "-oL", "gdbus", "monitor", "--system", "--dest", "org.bluez"]
        stdout: SplitParser {
            onRead: root._requestProbe()
        }
        onExited: watchRestart.start()
    }

    Process {
        id: profileWatch
        running: true
        command: ["stdbuf", "-oL", "gdbus", "monitor", "--system", "--dest", "net.hadess.PowerProfiles"]
        stdout: SplitParser {
            onRead: root._requestProbe()
        }
        onExited: watchRestart.start()
    }

    Timer {
        id: watchRestart
        interval: 10000
        onTriggered: {
            for (const w of [nmWatch, btWatch, profileWatch]) {
                if (!w.running) w.running = true;
            }
            root._requestProbe();   // catch up on anything missed meanwhile
        }
    }

    // Fallback poll (also the initial probe) for anything the watchers miss,
    // e.g. ethernet carrier/IP details or a watcher that died silently.
    Timer {
        interval: 30000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root._runProbe()
    }

    // Visible Wi-Fi list: refresh from NetworkManager's cached scan results
    // (nmcli monitor does not report access points coming and going).
    Timer {
        interval: 18000
        repeat: true
        running: root.wifiListVisible && root.wifiRadio
        onTriggered: if (!root.scanning) root.scanWifi()
    }
}
