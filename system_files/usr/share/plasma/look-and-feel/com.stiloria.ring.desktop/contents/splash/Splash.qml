/*
    Stiloria Ring's loading screen after login: the boot screen's faint ring,
    in the same place and size, filling with light as Plasma starts.

    ksplashqml sets stage from 1 to 5 as Plasma comes up. Durations come from
    Kirigami's units, so Plasma's animation speed setting (off included)
    applies here too.
*/
import QtQuick
import QtQuick.Shapes
import org.kde.kirigami as Kirigami

Rectangle {
    id: root
    color: "#050506"

    property int stage

    Item {
        id: ring
        anchors.centerIn: parent
        width: 360
        height: 360

        component Arc: Shape {
            id: arc
            property color color
            property real sweep: 360

            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                strokeColor: arc.color
                strokeWidth: 2.5
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap

                PathAngleArc {
                    centerX: 180
                    centerY: 180
                    radiusX: 176
                    radiusY: 176
                    startAngle: -90
                    sweepAngle: arc.sweep
                }
            }
        }

        Arc {
            color: Qt.rgba(1, 1, 1, 0.18)
        }

        Arc {
            color: "#f3f4f6"
            sweep: 360 * Math.min(root.stage, 5) / 5
            visible: sweep > 0
            Behavior on sweep {
                NumberAnimation {
                    duration: Kirigami.Units.veryLongDuration * 2
                    easing.type: Easing.InOutQuad
                }
            }
        }
    }

    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        y: (parent.height - height) * 0.96
        text: "Stiloria"
        color: "#a3a5ab"
        font.family: "Instrument Sans"
        font.pixelSize: 19
        textFormat: Text.PlainText
        Accessible.name: text
        Accessible.role: Accessible.StaticText
    }
}
