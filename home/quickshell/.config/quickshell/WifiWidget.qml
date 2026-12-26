// Wi-Fi en la barra (NetworkManager, por eventos). Hover de 2 s / clic abre un
// panel con la conexión actual (señal, IP, velocidad), el interruptor de la
// radio y las redes disponibles. Buscar redes y medir la velocidad solo
// ocurre con el panel abierto.

import Quickshell
import Quickshell.Io
import Quickshell.Networking
import QtQuick
import QtQuick.Layouts

HoverPopup {
    id: root

    readonly property bool radioOn: Networking.wifiEnabled
    readonly property var device: Networking.devices.values.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property var network: device ? device.networks.values.find(n => n.connected) ?? null : null
    readonly property bool connected: network !== null
    readonly property string ssid: connected ? network.name : ""
    readonly property int signal: connected ? Math.round(network.signalStrength * 100) : 0
    // Las demás: primero las guardadas, luego por señal.
    readonly property var others: device
        ? device.networks.values.filter(n => !n.connected && n.name !== "")
            .sort((a, b) => (b.known - a.known) || (b.signalStrength - a.signalStrength)) : []

    property string failedName: ""       // última red que no conectó y por qué
    property string failedNote: ""

    implicitWidth: 34
    implicitHeight: 36
    popupWidth: 340

    readonly property string icon: !radioOn ? "󰤮"
        : !connected ? "󰤭"
        : signal > 75 ? "󰤨" : signal > 50 ? "󰤥" : signal > 25 ? "󰤢" : "󰤟"

    // ---------- conectar ----------
    function choose(net) {
        failedName = ""
        const s = net.security
        const free = s === WifiSecurityType.Open || s === WifiSecurityType.Owe
        const psk = s === WifiSecurityType.WpaPsk || s === WifiSecurityType.Wpa2Psk || s === WifiSecurityType.Sae
        if (net.known || free) { watch(net); net.connect() }
        else if (psk) { close(); password.ask(net) }
        else { failedName = net.name; failedNote = "usa nmtui" }    // de empresa: usuario, certificado...
    }
    // Avisa si falla; con contraseña mala la vuelve a pedir.
    property var watching: null
    function watch(net) { watching = net }
    Connections {
        target: root.watching
        ignoreUnknownSignals: true
        function onConnectionFailed(reason) {
            const net = root.watching
            root.watching = null
            if (reason === ConnectionFailReason.NoSecrets || reason === ConnectionFailReason.WifiAuthTimeout) {
                root.close()
                password.ask(net, "No se pudo conectar: revisa la contraseña")
            } else {
                root.failedName = net.name
                root.failedNote = "no conectó"
            }
        }
        function onConnectedChanged() { if (root.watching && root.watching.connected) root.watching = null }
    }
    WifiPassword {
        id: password
        onAccepted: (net, psk) => { root.watch(net); net.connectWithPsk(psk) }
    }

    // ---------- IP y velocidad, con el panel abierto ----------
    property string ip: ""
    property var last: null              // {t, rx, tx} de la medida anterior
    property real down: 0                // bytes/s
    property real up: 0

    function rate(b) {
        return b >= 1e6 ? (b / 1e6).toFixed(1) + " MB/s" : b >= 1e3 ? Math.round(b / 1e3) + " kB/s" : Math.round(b) + " B/s"
    }
    onOpenChanged: {
        if (device) device.scannerEnabled = open
        if (open) { last = null; down = 0; up = 0; refreshIp() }
        else failedName = ""
    }
    onSsidChanged: { last = null; if (open) refreshIp() }
    function refreshIp() { ip = ""; if (device) ipProc.running = true }

    Process {
        id: ipProc
        command: ["ip", "-4", "-j", "addr", "show", "dev", root.device ? root.device.name : "lo"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { root.ip = JSON.parse(text)[0].addr_info[0].local } catch (e) { root.ip = "" }
            }
        }
    }
    // Al conectar, la IP tarda un poco en llegar.
    Timer { interval: 1500; running: root.open && root.connected && root.ip === ""; repeat: true; onTriggered: root.refreshIp() }

    Process {
        id: statProc
        command: ["cat", "/sys/class/net/" + (root.device ? root.device.name : "lo") + "/statistics/rx_bytes",
                         "/sys/class/net/" + (root.device ? root.device.name : "lo") + "/statistics/tx_bytes"]
        stdout: StdioCollector {
            onStreamFinished: {
                const v = text.trim().split("\n").map(Number)
                if (v.length < 2) return
                const now = { t: Date.now(), rx: v[0], tx: v[1] }
                if (root.last) {
                    const dt = Math.max(0.1, (now.t - root.last.t) / 1000)
                    root.down = Math.max(0, now.rx - root.last.rx) / dt
                    root.up = Math.max(0, now.tx - root.last.tx) / dt
                }
                root.last = now
            }
        }
    }
    Timer { interval: 1500; running: root.open && root.connected; repeat: true; triggeredOnStart: true; onTriggered: statProc.running = true }

    Rectangle {
        anchors.fill: parent
        radius: 10
        color: root.hovered ? Theme.surface0 : "transparent"
    }
    Text {
        anchors.centerIn: parent
        text: root.icon
        color: root.connected ? Theme.mauve : Theme.overlay0
        font { family: Theme.font; pixelSize: Theme.iconSize }
    }

    popup: Component {
        ColumnLayout {
            spacing: 10

            RowLayout {
                Layout.fillWidth: true
                Text {
                    Layout.fillWidth: true
                    text: !root.radioOn ? "Wi-Fi apagado" : root.connected ? root.ssid : "Sin conexión"
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    color: Theme.text
                    font { family: Theme.font; pixelSize: 14; weight: Font.Bold }
                }
                // Interruptor de la radio
                Rectangle {
                    implicitWidth: 40; implicitHeight: 22; radius: 11
                    color: root.radioOn ? Theme.mauve : Theme.surface1
                    Rectangle {
                        y: 3; width: 16; height: 16; radius: 8
                        x: root.radioOn ? 21 : 3
                        color: Theme.crust
                        Behavior on x { NumberAnimation { duration: 120 } }
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Networking.wifiEnabled = !Networking.wifiEnabled
                    }
                }
            }

            ColumnLayout {
                visible: root.connected
                Layout.fillWidth: true
                spacing: 7
                InfoRow { Layout.fillWidth: true; k: "Señal"; v: root.signal + "%" }
                InfoRow { Layout.fillWidth: true; k: "IP"; v: root.ip || "—" }
                InfoRow { Layout.fillWidth: true; k: "Bajada"; v: root.rate(root.down) }
                InfoRow { Layout.fillWidth: true; k: "Subida"; v: root.rate(root.up) }
                Rectangle {
                    Layout.fillWidth: true
                    Layout.topMargin: 3
                    implicitHeight: 32
                    radius: 10
                    color: offMa.containsMouse ? Theme.surface1 : Theme.surface0
                    Text {
                        anchors.centerIn: parent
                        text: "Desconectar"
                        color: Theme.text
                        font { family: Theme.font; pixelSize: 12; weight: Font.Bold }
                    }
                    MouseArea {
                        id: offMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: if (root.network) root.network.disconnect()
                    }
                }
            }

            Text {
                visible: root.radioOn
                Layout.topMargin: 4
                text: root.others.length > 0 ? "Otras redes" : "Buscando redes…"
                color: Theme.subtext0
                font { family: Theme.font; pixelSize: 11 }
            }
            // Máx. 6 filas y luego scroll, para que el panel no crezca sin fin.
            ListView {
                visible: root.radioOn && count > 0
                Layout.fillWidth: true
                implicitHeight: Math.min(contentHeight, 6 * 42)
                clip: true
                spacing: 4
                boundsBehavior: Flickable.StopAtBounds
                model: ScriptModel { values: root.others }
                delegate: WifiNetworkRow {
                    required property var modelData
                    width: ListView.view.width
                    net: modelData
                    note: modelData && modelData.name === root.failedName ? root.failedNote : ""
                    onActivated: root.choose(modelData)
                }
            }
        }
    }
}
