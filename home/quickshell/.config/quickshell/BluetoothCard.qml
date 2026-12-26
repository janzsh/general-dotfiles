// Dispositivo Bluetooth conectado: tipo, nombre, batería y desconectar.

import QtQuick
import QtQuick.Layouts

Rectangle {
    id: root

    property var dev: null
    readonly property bool hasBattery: !!dev && dev.batteryAvailable
    readonly property real battery: hasBattery ? dev.battery : 0
    signal disconnectRequested()

    // `icon` es el tipo que da BlueZ (audio-headset, input-mouse...).
    readonly property string glyph: {
        const i = dev ? String(dev.icon) : ""
        return /head(set|phone)/.test(i) ? "\u{f02cb}" : i.startsWith("audio") ? "\u{f04c3}"
             : i.includes("mouse") ? "\u{f037d}" : i.includes("keyboard") ? "\u{f030c}"
             : i.includes("gaming") ? "\u{f0eb5}" : i.includes("phone") ? "\u{f011c}" : "\u{f00b1}"
    }

    implicitHeight: 58
    radius: 12
    color: Theme.surface0

    RowLayout {
        anchors { fill: parent; leftMargin: 14; rightMargin: 10 }
        spacing: 12
        Text {
            text: root.glyph
            color: Theme.pink
            font { family: Theme.font; pixelSize: 22 }
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 5
            RowLayout {
                Layout.fillWidth: true
                Text {
                    Layout.fillWidth: true
                    text: root.dev ? root.dev.name : ""
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    color: Theme.text
                    font { family: Theme.font; pixelSize: 12; weight: Font.Bold }
                }
                Text {
                    text: root.hasBattery ? Math.round(root.battery * 100) + "%" : "conectado"
                    color: root.hasBattery && root.battery <= 0.2 ? Theme.red : Theme.subtext0
                    font { family: Theme.font; pixelSize: 11 }
                }
            }
            Rectangle {
                visible: root.hasBattery
                Layout.fillWidth: true
                implicitHeight: 4; radius: 2
                color: Theme.surface2
                Rectangle {
                    width: parent.width * root.battery
                    height: parent.height; radius: 2
                    color: root.battery <= 0.2 ? Theme.red : Theme.green
                }
            }
        }
        IconButton { size: 28; iconSize: 14; icon: "\u{f0156}"; onClicked: root.disconnectRequested() }
    }
}
