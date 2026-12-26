// CPU y RAM para la barra. Lee /proc/stat y /proc/meminfo cada 2 s. Con hover
// (ver HoverPopup) abre un panel con tres columnas (CPU, RAM y GPU) y los
// programas que más usan cada una; eso lo mide proc-usage.py, que solo corre
// con el panel abierto.

import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts

HoverPopup {
    id: root

    property real cpu: 0                 // 0..100
    property var cores: []               // % por núcleo
    property var prev: ({})              // contadores previos por línea cpu*
    property real memTotal: 0            // KiB
    property real memAvail: 0
    property real memCached: 0
    property real swapTotal: 0
    property real swapFree: 0
    property string load: "—"
    // Última medida de proc-usage.py (ver ahí las unidades).
    property var usage: ({})
    readonly property var gpu: usage.gpuInfo || null

    readonly property real memUsed: memTotal - memAvail
    readonly property real ram: memTotal > 0 ? memUsed / memTotal * 100 : 0

    function level(p) { return p >= 85 ? Theme.red : p >= 60 ? Theme.yellow : Theme.mauve }
    function gib(kib) { return (kib / 1048576).toFixed(1) + " GiB" }
    function mib(m) { return m >= 1024 ? (m / 1024).toFixed(1) + " GiB" : Math.round(m) + " MiB" }

    function parseStat(t) {
        const next = {}, pcts = []
        let total = 0
        for (const line of t.split("\n")) {
            if (!line.startsWith("cpu")) continue
            const f = line.trim().split(/\s+/)
            const name = f[0]
            const v = f.slice(1).map(Number)
            const idle = v[3] + (v[4] || 0)
            const sum = v.slice(0, 8).reduce((a, b) => a + b, 0)
            next[name] = [idle, sum]
            const p = prev[name]
            const pct = p && sum > p[1] ? (1 - (idle - p[0]) / (sum - p[1])) * 100 : 0
            if (name === "cpu") total = pct; else pcts.push(pct)
        }
        prev = next
        cpu = total
        cores = pcts
    }

    function parseMem(t) {
        const m = {}
        for (const line of t.split("\n")) {
            const f = line.split(/\s+/)
            if (f.length > 1) m[f[0]] = Number(f[1])
        }
        memTotal = m["MemTotal:"] || 0
        memAvail = m["MemAvailable:"] || 0
        memCached = (m["Cached:"] || 0) + (m["SReclaimable:"] || 0)
        swapTotal = m["SwapTotal:"] || 0
        swapFree = m["SwapFree:"] || 0
    }

    // reload() es asíncrono: se procesa en onLoaded para no leer lo anterior.
    FileView { id: statFile; path: "/proc/stat"; onLoaded: root.parseStat(text()) }
    FileView { id: memFile; path: "/proc/meminfo"; onLoaded: root.parseMem(text()) }
    FileView { id: loadFile; path: "/proc/loadavg"; onLoaded: root.load = text().split(" ").slice(0, 3).join("  ") }

    Process {
        running: root.open
        command: ["python3", Quickshell.shellDir + "/proc-usage.py"]
        stdout: SplitParser {
            onRead: line => { try { root.usage = JSON.parse(line) } catch (e) {} }
        }
    }

    Timer {
        interval: 2000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            statFile.reload(); memFile.reload(); loadFile.reload()
        }
    }

    implicitWidth: row.implicitWidth + 24
    implicitHeight: 36
    popupWidth: 790

    Rectangle {
        anchors.fill: parent
        radius: 10
        color: root.hovered ? Theme.surface0 : "transparent"
    }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 10

        Repeater {
            model: [
                { label: "CPU", value: root.cpu },
                { label: "RAM", value: root.ram }
            ]
            Row {
                required property var modelData
                required property int index
                spacing: 10
                anchors.verticalCenter: parent.verticalCenter

                Rectangle {   // separador entre CPU y RAM
                    visible: index > 0
                    width: 1
                    height: 16
                    anchors.verticalCenter: parent.verticalCenter
                    color: Theme.surface2
                }
                Row {
                    spacing: 5
                    anchors.verticalCenter: parent.verticalCenter
                    Text {
                        text: modelData.label
                        color: root.level(modelData.value)
                        font { family: Theme.font; pixelSize: 11; weight: Font.Bold }
                        anchors.baseline: pct.baseline
                    }
                    Text {
                        id: pct
                        width: 34
                        horizontalAlignment: Text.AlignRight
                        text: Math.round(modelData.value) + "%"
                        color: Theme.text
                        font { family: Theme.font; pixelSize: Theme.barText; weight: Font.Bold }
                    }
                }
            }
        }
    }

    component Meter: Rectangle {
        property real value: 0
        Layout.fillWidth: true
        height: 6
        radius: 3
        color: Theme.surface0
        Rectangle {
            width: parent.width * Math.min(1, parent.value / 100)
            height: parent.height
            radius: 3
            color: root.level(parent.value)
            Behavior on width { NumberAnimation { duration: 200 } }
        }
    }

    component KV: RowLayout {
        property string k
        property string v
        Layout.fillWidth: true
        Text { text: parent.k; color: Theme.subtext0; font { family: Theme.font; pixelSize: 12 } }
        Item { Layout.fillWidth: true }
        Text { text: parent.v; color: Theme.text; font { family: Theme.font; pixelSize: 12 } }
    }

    popup: Component {
        RowLayout {
            spacing: 26

            ColumnLayout {
                Layout.fillWidth: true
                Layout.preferredWidth: 1    // las tres del mismo ancho
                Layout.alignment: Qt.AlignTop
                spacing: 8
                UsageHeader { title: "CPU"; value: root.cpu; accent: root.level(value); note: root.cores.length + " hilos" }
                Meter { value: root.cpu }
                // Barras por hilo
                Row {
                    id: coreRow
                    Layout.fillWidth: true
                    Layout.preferredHeight: 34
                    spacing: 3
                    Repeater {
                        model: root.cores
                        Item {
                            required property real modelData
                            width: Math.max(4, (coreRow.width - 3 * (root.cores.length - 1)) / Math.max(1, root.cores.length))
                            height: 34
                            Rectangle { anchors.fill: parent; radius: 2; color: Theme.surface0 }
                            Rectangle {
                                anchors.bottom: parent.bottom
                                width: parent.width
                                height: Math.max(2, parent.height * Math.min(1, modelData / 100))
                                radius: 2
                                color: root.level(modelData)
                            }
                        }
                    }
                }
                KV { k: "Carga (máx. " + root.cores.length + ")"; v: root.load }
                UsageList {
                    title: "Qué usa la CPU ahora"
                    items: root.usage.cpu
                    fmt: v => v.toFixed(1) + "%"
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.preferredWidth: 1    // las tres del mismo ancho
                Layout.alignment: Qt.AlignTop
                spacing: 8
                UsageHeader { title: "RAM"; value: root.ram; accent: root.level(value); note: root.gib(root.memUsed) + " / " + root.gib(root.memTotal) }
                Meter { value: root.ram }
                KV { k: "Disponible"; v: root.gib(root.memAvail) }
                KV { k: "Caché"; v: root.gib(root.memCached) }
                KV {
                    k: "Swap"
                    v: root.swapTotal > 0 ? root.gib(root.swapTotal - root.swapFree) + " / " + root.gib(root.swapTotal) : "sin swap"
                }
                UsageList {
                    title: "Qué ocupa la RAM"
                    items: root.usage.ram
                    fmt: root.mib
                }
                // Lo que no es de ningún programa de la lista.
                ColumnLayout {
                    visible: root.usage.ram !== undefined
                    Layout.fillWidth: true
                    spacing: 6
                    KV {
                        k: "Otros programas"
                        v: root.mib(Math.max(0, (root.usage.ramAll || 0) - (root.usage.ram || []).reduce((a, p) => a + p.v, 0)))
                    }
                    KV { k: "Archivos en /tmp"; v: root.mib(root.usage.tmp || 0) }
                    KV { k: "Gráficos"; v: root.mib(root.usage.sys ? root.usage.sys.gpu : 0) }
                    KV { k: "Kernel y drivers"; v: root.mib(root.usage.sys ? root.usage.sys.kernel : 0) }
                    KV { k: "Margen libre de Linux"; v: root.mib(root.usage.sys ? root.usage.sys.margin : 0) }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.preferredWidth: 1    // las tres del mismo ancho
                Layout.alignment: Qt.AlignTop
                spacing: 8
                UsageHeader {
                    title: "GPU"
                    accent: root.level(value)
                    value: root.gpu ? root.gpu.busy : 0
                    note: root.gpu && root.gpu.temp ? Math.round(root.gpu.temp / 1000) + " °C" : ""
                }
                Meter { value: root.gpu ? root.gpu.busy : 0 }
                KV { k: "Memoria propia"; v: root.gpu ? Math.round(root.gpu.vram / 1048576) + " / " + Math.round(root.gpu.vramTotal / 1048576) + " MiB" : "—" }
                KV { k: "RAM prestada"; v: root.gpu ? root.mib(root.gpu.gtt / 1048576) : "—" }
                KV { k: "Frecuencia"; v: root.gpu && root.gpu.freq ? Math.round(root.gpu.freq / 1e6) + " MHz" : "—" }
                UsageList {
                    title: "Qué usa la GPU ahora"
                    items: root.usage.gpu
                    fmt: v => v.toFixed(1) + "%"
                }
            }
        }
    }
}
