// Control de audio para la barra (PipeWire): icono del volumen de salida; la
// rueda sobre él sube/baja el volumen y el clic (o 2 s de hover) abre un panel
// con volumen y mute de salida y entrada, listas para elegir el dispositivo
// de salida (altavoces, auriculares…) y de entrada (micrófonos), el volumen de
// cada aplicación que suena y cuáles usan el micrófono.

import Quickshell
import Quickshell.Services.Pipewire
import QtQuick
import QtQuick.Layouts

HoverPopup {
    id: root

    implicitWidth: 34
    implicitHeight: 36
    popupWidth: 350

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var source: Pipewire.defaultAudioSource

    // Dispositivos reales (no streams de aplicaciones).
    readonly property var sinks: Pipewire.nodes.values.filter(n => n.audio && n.isSink && !n.isStream)
    readonly property var sources: Pipewire.nodes.values.filter(n => n.audio && !n.isSink && !n.isStream)

    // Sin tracker los nodos no exponen volumen/mute.
    PwObjectTracker { objects: root.sinks.concat(root.sources, root.playing, root.recording) }

    // Aplicaciones que suenan y que escuchan el micrófono.
    readonly property var playing: Pipewire.nodes.values.filter(n => n.audio && n.isStream && n.type === PwNodeType.AudioOutStream)
    readonly property var recording: Pipewire.nodes.values.filter(n => n.audio && n.isStream && n.type === PwNodeType.AudioInStream)
    function appName(n) {
        const p = n.properties || {}
        return p["application.name"] || n.description || n.name
    }

    readonly property real vol: sink && sink.audio ? sink.audio.volume : 0
    readonly property bool muted: !sink || !sink.audio || sink.audio.muted

    function label(n) { return n.nickname || n.description || n.name }
    function setVol(node, v) {
        if (node && node.audio) {
            node.audio.muted = false
            node.audio.volume = Math.max(0, Math.min(1, v))
        }
    }
    function sinkIcon(v, m) {
        if (m || v === 0) return "\u{f0581}"
        return v < 0.35 ? "\u{f057f}" : v < 0.7 ? "\u{f0580}" : "\u{f057e}"
    }

    Rectangle {
        anchors.fill: parent
        radius: 10
        color: root.hovered ? Theme.surface0 : "transparent"
    }
    Text {
        anchors.centerIn: parent
        text: root.sinkIcon(root.vol, root.muted)
        color: root.muted ? Theme.overlay0 : Theme.mauve
        font { family: Theme.font; pixelSize: Theme.iconSize }
    }
    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => root.setVol(root.sink, root.vol + (event.angleDelta.y > 0 ? 0.05 : -0.05))
    }

    // Fila de volumen: botón mute + barra arrastrable + porcentaje.
    component LevelRow: RowLayout {
        id: lr
        property var node
        property bool isInput: false
        readonly property real v: node && node.audio ? node.audio.volume : 0
        readonly property bool m: !node || !node.audio || node.audio.muted
        spacing: 10
        Layout.fillWidth: true

        Rectangle {
            width: 28; height: 28; radius: 8
            color: muteMa.containsMouse ? Theme.surface1 : Theme.surface0
            Text {
                anchors.centerIn: parent
                text: lr.isInput ? (lr.m ? "\u{f036d}" : "\u{f036c}") : root.sinkIcon(lr.v, lr.m)
                color: lr.m ? Theme.red : Theme.text
                font { family: Theme.font; pixelSize: 15 }
            }
            MouseArea {
                id: muteMa
                anchors.fill: parent
                hoverEnabled: true
                enabled: lr.node !== null && lr.node !== undefined
                onClicked: lr.node.audio.muted = !lr.node.audio.muted
            }
        }
        VolumeSlider {
            Layout.fillWidth: true
            value: lr.v
            accent: lr.m ? Theme.overlay0 : lr.isInput ? Theme.ok : Theme.mauve
            onMoved: v => root.setVol(lr.node, v)
        }
        Text {
            Layout.preferredWidth: 36
            horizontalAlignment: Text.AlignRight
            text: Math.round(Math.min(1, lr.v) * 100) + "%"
            color: Theme.subtext0
            font { family: Theme.font; pixelSize: 12 }
        }
    }

    // Lista de dispositivos; el clic fija el predeterminado.
    component DeviceList: ColumnLayout {
        id: dl
        property var devices: []
        property var current
        property bool isInput: false
        spacing: 3
        Layout.fillWidth: true
        Repeater {
            model: dl.devices
            Rectangle {
                required property var modelData
                readonly property bool active: dl.current !== null && dl.current !== undefined && modelData.id === dl.current.id
                Layout.fillWidth: true
                height: 30
                radius: 9
                color: active ? Qt.alpha(Theme.mauve, 0.2) : devMa.containsMouse ? Theme.surface0 : "transparent"
                RowLayout {
                    anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
                    spacing: 8
                    Text {
                        text: active ? "\u{f012c}" : "\u{f0765}"
                        color: active ? Theme.mauve : Theme.overlay0
                        font { family: Theme.font; pixelSize: 13 }
                    }
                    Text {
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                        text: root.label(modelData)
                        color: active ? Theme.text : Theme.subtext0
                        font { family: Theme.font; pixelSize: 12 }
                    }
                }
                MouseArea {
                    id: devMa
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: {
                        if (dl.isInput) Pipewire.preferredDefaultAudioSource = modelData
                        else Pipewire.preferredDefaultAudioSink = modelData
                    }
                }
            }
        }
    }

    popup: Component {
        ColumnLayout {
            spacing: 10

            Text {
                text: "Salida"
                color: Theme.text
                font { family: Theme.font; pixelSize: 14; weight: Font.Bold }
            }
            LevelRow { node: root.sink }
            DeviceList { devices: root.sinks; current: root.sink }

            Text {
                Layout.topMargin: 4
                text: root.playing.length > 0 ? "Aplicaciones" : "Ninguna aplicación suena ahora"
                color: Theme.subtext0
                font { family: Theme.font; pixelSize: 11 }
            }
            Repeater {
                model: ScriptModel { values: root.playing }
                StreamVolume {
                    required property var modelData
                    Layout.fillWidth: true
                    node: modelData
                    name: root.appName(modelData)
                    onMoved: v => root.setVol(modelData, v)
                }
            }

            Rectangle { Layout.fillWidth: true; height: 1; color: Qt.alpha(Theme.surface2, 0.5) }

            Text {
                text: "Entrada"
                color: Theme.text
                font { family: Theme.font; pixelSize: 14; weight: Font.Bold }
            }
            LevelRow { node: root.source; isInput: true }
            DeviceList { devices: root.sources; current: root.source; isInput: true }
            Text {
                visible: root.recording.length > 0
                Layout.fillWidth: true
                text: "\u{f036c}  Lo está usando: " + Array.from(new Set(root.recording.map(root.appName))).join(", ")
                wrapMode: Text.Wrap
                color: Theme.peach
                font { family: Theme.font; pixelSize: 11 }
            }
        }
    }
}
