// Una notificación: icono o imagen, app, título, texto y acciones. La usan los
// avisos emergentes (`floating`) y el historial de la campana.

import Quickshell
import Quickshell.Services.Notifications
import QtQuick
import QtQuick.Layouts

Rectangle {
    id: root

    property var n: null
    property string time: ""
    property bool floating: false
    readonly property bool hovered: hover.hovered
    readonly property bool critical: !!n && n.urgency === NotificationUrgency.Critical
    readonly property var buttons: n ? n.actions.filter(a => a.identifier !== "default" && a.text !== "") : []
    // Algunas apps mandan etiquetas aunque se les diga que no se admiten.
    readonly property string plain: n ? n.body
        .replace(/<br\s*\/?>/gi, "\n").replace(/<\/?(b|i|u|a|img|p|span)(\s[^>]*)?>/gi, "")
        .replace(/&lt;/g, "<").replace(/&gt;/g, ">").replace(/&quot;/g, '"').replace(/&#39;|&apos;/g, "'").replace(/&amp;/g, "&")
        .trim() : ""
    signal opened()
    signal closed()

    // La imagen del aviso (foto, carátula) o el icono de la app.
    readonly property string picture: {
        if (!n) return ""
        if (n.image) return n.image
        const i = n.appIcon
        if (i && (i.startsWith("/") || i.includes(":/"))) return i.startsWith("/") ? "file://" + i : i
        const found = i ? Quickshell.iconPath(i, true) : ""
        return found || Apps.icon(n.desktopEntry || n.appName)
    }

    implicitHeight: body.implicitHeight + 24
    radius: floating ? 14 : 12
    color: floating ? Qt.alpha(Theme.base, 0.94) : hovered ? Theme.surface1 : Theme.surface0
    border.width: floating || critical ? 1 : 0
    border.color: critical ? Theme.red : Qt.alpha(Theme.surface2, 0.6)

    HoverHandler { id: hover }
    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.opened()
    }

    RowLayout {
        id: body
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 12 }
        spacing: 12

        AppIcon {
            Layout.alignment: Qt.AlignTop
            size: 34
            fallback: "\u{f009a}"
            tint: root.critical ? Theme.red : Theme.mauve
            source: root.picture
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 3
            RowLayout {
                Layout.fillWidth: true
                Text {
                    Layout.fillWidth: true
                    text: root.n ? root.n.appName : ""
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    color: root.critical ? Theme.red : Theme.subtext0
                    font { family: Theme.font; pixelSize: 11 }
                }
                Text {
                    text: root.time
                    color: Theme.overlay1
                    font { family: Theme.font; pixelSize: 11 }
                }
                Text {
                    text: "\u{f0156}"
                    color: closeMa.containsMouse ? Theme.red : Theme.overlay1
                    font { family: Theme.font; pixelSize: 14 }
                    MouseArea {
                        id: closeMa
                        anchors { fill: parent; margins: -5 }
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.closed()
                    }
                }
            }
            Text {
                Layout.fillWidth: true
                visible: text !== ""
                text: root.n ? root.n.summary : ""
                textFormat: Text.PlainText
                elide: Text.ElideRight
                color: Theme.text
                font { family: Theme.font; pixelSize: 13; weight: Font.Bold }
            }
            Text {
                Layout.fillWidth: true
                visible: text !== ""
                text: root.plain
                textFormat: Text.PlainText
                wrapMode: Text.Wrap
                maximumLineCount: root.floating ? 4 : 3
                elide: Text.ElideRight
                color: Theme.subtext1
                font { family: Theme.font; pixelSize: 12 }
            }
            Flow {
                Layout.fillWidth: true
                Layout.topMargin: 5
                visible: root.buttons.length > 0
                spacing: 6
                Repeater {
                    model: root.buttons
                    Rectangle {
                        id: action
                        required property var modelData
                        width: Math.min(label.implicitWidth + 20, 200)
                        height: 26
                        radius: 8
                        color: actionMa.containsMouse ? Theme.mauve : Theme.surface2
                        Text {
                            id: label
                            anchors.centerIn: parent
                            width: Math.min(implicitWidth, 180)
                            elide: Text.ElideRight
                            text: action.modelData.text
                            textFormat: Text.PlainText
                            color: actionMa.containsMouse ? Theme.crust : Theme.text
                            font { family: Theme.font; pixelSize: 11; weight: Font.Bold }
                        }
                        MouseArea {
                            id: actionMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: action.modelData.invoke()
                        }
                    }
                }
            }
        }
    }
}
