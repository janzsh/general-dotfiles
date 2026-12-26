// Fecha en la barra. Hover de 2 s / clic abre el calendario del mes (semana
// desde el lunes, con su número). Flechas o rueda cambian de mes; "Hoy" vuelve.

import Quickshell
import QtQuick
import QtQuick.Layouts

HoverPopup {
    id: root

    readonly property var loc: Qt.locale("es_CO")
    property date viewDate: new Date()
    readonly property int year: viewDate.getFullYear()
    readonly property int month: viewDate.getMonth()
    readonly property int offset: (new Date(year, month, 1).getDay() + 6) % 7
    readonly property int weeks: Math.ceil((offset + new Date(year, month + 1, 0).getDate()) / 7)
    readonly property bool currentMonth: year === clock.date.getFullYear() && month === clock.date.getMonth()

    function shift(n) { viewDate = new Date(year, month + n, 1) }
    function cap(s) { return s.charAt(0).toUpperCase() + s.slice(1) }
    // Semana ISO: la del jueves de esa semana.
    function weekNumber(d) {
        const t = new Date(d.getFullYear(), d.getMonth(), d.getDate() + 3 - (d.getDay() + 6) % 7)
        const first = new Date(t.getFullYear(), 0, 4)
        return 1 + Math.round(((t - first) / 86400000 - 3 + (first.getDay() + 6) % 7) / 7)
    }

    implicitWidth: label.implicitWidth + 24
    implicitHeight: 36
    popupWidth: 430

    onOpenChanged: if (!open) viewDate = new Date()

    SystemClock { id: clock; precision: SystemClock.Minutes }

    Rectangle {
        anchors.fill: parent
        radius: 10
        color: root.hovered ? Theme.surface0 : "transparent"
    }
    Row {
        id: label
        anchors.centerIn: parent
        spacing: 8
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: "\u{f00ed}"
            color: Theme.mauve
            font { family: Theme.font; pixelSize: Theme.iconSize }
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            color: Theme.text
            font { family: Theme.font; pixelSize: Theme.barText; weight: Font.Bold }
            text: root.loc.toString(clock.date, "ddd d MMM")
        }
    }

    popup: Component {
        ColumnLayout {
            id: cal
            spacing: 14
            readonly property int cellW: 46
            readonly property int cellH: 40

            WheelHandler {
                property real acc: 0
                onWheel: event => {
                    acc += event.angleDelta.y
                    if (Math.abs(acc) < 120) return
                    root.shift(acc < 0 ? 1 : -1)
                    acc = 0
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    Text {
                        Layout.fillWidth: true
                        text: root.cap(root.loc.monthName(root.month, Locale.LongFormat)) + " " + root.year
                        color: Theme.text
                        font { family: Theme.font; pixelSize: 20; weight: Font.Bold }
                    }
                    Text {
                        Layout.fillWidth: true
                        text: "Hoy es " + root.loc.toString(clock.date, "dddd d 'de' MMMM") + " · semana " + root.weekNumber(clock.date)
                        color: Theme.subtext0
                        font { family: Theme.font; pixelSize: 11 }
                    }
                }
                Rectangle {
                    visible: !root.currentMonth
                    implicitWidth: 46; implicitHeight: 32; radius: 10
                    color: todayMa.containsMouse ? Theme.surface1 : Theme.surface0
                    Text { anchors.centerIn: parent; text: "Hoy"; color: Theme.mauve
                           font { family: Theme.font; pixelSize: 12; weight: Font.Bold } }
                    MouseArea { id: todayMa; anchors.fill: parent; hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.viewDate = new Date() }
                }
                IconButton { icon: "\u{f0141}"; iconSize: 18; onClicked: root.shift(-1) }
                IconButton { icon: "\u{f0142}"; iconSize: 18; onClicked: root.shift(1) }
            }

            // Encabezado y una fila por semana; la primera columna es su número.
            Column {
                Layout.alignment: Qt.AlignHCenter
                spacing: 4
                Row {
                    spacing: 4
                    Repeater {
                        model: ["", "L", "M", "X", "J", "V", "S", "D"]
                        Text {
                            required property string modelData
                            required property int index
                            width: index === 0 ? 30 : cal.cellW; height: 22
                            horizontalAlignment: Text.AlignHCenter
                            text: modelData
                            color: index >= 6 ? Theme.peach : Theme.overlay1
                            font { family: Theme.font; pixelSize: 12; weight: Font.Bold }
                        }
                    }
                }
                Repeater {
                    model: root.weeks
                    Row {
                        id: week
                        required property int index
                        spacing: 4
                        Text {
                            width: 30; height: cal.cellH
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                            text: root.weekNumber(new Date(root.year, root.month, 1 - root.offset + week.index * 7))
                            color: Theme.overlay0
                            font { family: Theme.font; pixelSize: 11 }
                        }
                        Repeater {
                            model: 7
                            Rectangle {
                                id: day
                                required property int index
                                readonly property date d: new Date(root.year, root.month, 1 - root.offset + week.index * 7 + index)
                                readonly property bool inMonth: d.getMonth() === root.month
                                readonly property bool today: d.toDateString() === clock.date.toDateString()
                                width: cal.cellW; height: cal.cellH; radius: 12
                                color: today ? Theme.mauve : "transparent"
                                Text {
                                    anchors.centerIn: parent
                                    text: day.d.getDate()
                                    color: day.today ? Theme.crust : !day.inMonth ? Theme.surface2
                                         : day.index >= 5 ? Theme.peach : Theme.text
                                    font { family: Theme.font; pixelSize: 15; weight: day.today ? Font.Bold : Font.Normal }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
