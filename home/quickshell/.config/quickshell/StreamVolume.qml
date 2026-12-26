// Volumen de una aplicación que está sonando: clic en el icono la silencia.

import QtQuick
import QtQuick.Layouts

RowLayout {
    id: root

    property var node: null
    property string name
    signal moved(real v)

    readonly property var props: node && node.properties ? node.properties : ({})
    readonly property bool muted: !node || !node.audio || node.audio.muted
    readonly property real volume: node && node.audio ? node.audio.volume : 0
    // Qué suena (pista, pestaña), si aporta algo sobre el nombre.
    readonly property string detail: {
        const m = props["media.name"] || ""
        return m && m !== name && !/^(playback|audio ?stream|audiocallbackdriver|output)$/i.test(m) ? m : ""
    }

    spacing: 10

    Rectangle {
        implicitWidth: 28; implicitHeight: 28; radius: 8
        color: ma.containsMouse ? Theme.surface1 : Theme.surface0
        AppIcon {
            anchors.centerIn: parent
            size: 18
            opacity: root.muted ? 0.35 : 1
            source: Apps.icon(root.props["application.icon-name"] || "") || Apps.icon(root.props["application.process.binary"] || "") || Apps.icon(root.name)
            fallback: "\u{f075a}"
        }
        Text {
            visible: root.muted
            anchors.centerIn: parent
            text: "\u{f0581}"
            color: Theme.red
            font { family: Theme.font; pixelSize: 15 }
        }
        MouseArea {
            id: ma
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: if (root.node && root.node.audio) root.node.audio.muted = !root.node.audio.muted
        }
    }
    ColumnLayout {
        Layout.fillWidth: true
        spacing: 0
        Text {
            Layout.fillWidth: true
            text: root.name + (root.detail ? " · " + root.detail : "")
            textFormat: Text.PlainText
            elide: Text.ElideRight
            color: Theme.subtext1
            font { family: Theme.font; pixelSize: 11 }
        }
        VolumeSlider {
            Layout.fillWidth: true
            value: root.volume
            accent: root.muted ? Theme.overlay0 : Theme.sky
            onMoved: v => root.moved(v)
        }
    }
    Text {
        Layout.preferredWidth: 36
        Layout.alignment: Qt.AlignBottom
        Layout.bottomMargin: 2
        horizontalAlignment: Text.AlignRight
        text: Math.round(Math.min(1, root.volume) * 100) + "%"
        color: Theme.subtext0
        font { family: Theme.font; pixelSize: 12 }
    }
}
