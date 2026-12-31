/*
    Stiloria Ring: the thin ring on Stiloria Ring's desktop, with the date and
    a line or two beside it. It turns very slowly; while Achilles listens it
    brightens, thickens and breathes. Its text is always pale, for the
    near-black wallpaper it is made for.

    The layout is the design's at 1x (a 560 px ring); the widget scales it to
    fit its size. Turning moves the ring's soft light by less than a degree
    five times a second, which looks smooth and costs next to nothing; with
    animations off in System Settings, nothing moves.
*/
import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes

import org.kde.kirigami as Kirigami
import org.kde.plasma.clock as PlasmaClock
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid

PlasmoidItem {
    id: root

    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: fullRepresentation

    readonly property bool listening: microphone.item?.recording ?? false
    readonly property bool animated: Kirigami.Units.longDuration > 1

    Loader {
        id: microphone
        source: "Microphone.qml"
    }

    PlasmaClock.Clock {
        id: clock
    }

    component Label: Text {
        textFormat: Text.PlainText
        renderType: Text.NativeRendering
        font.family: "Instrument Sans"
    }

    fullRepresentation: Item {
        id: view

        readonly property real naturalWidth: 1280
        readonly property real naturalHeight: 576
        readonly property real s: Math.max(0.1, Math.min(width / naturalWidth, height / naturalHeight))

        Layout.preferredWidth: naturalWidth
        Layout.preferredHeight: naturalHeight
        Layout.minimumWidth: naturalWidth / 4
        Layout.minimumHeight: naturalHeight / 4

        Shape {
            id: ring

            readonly property real size: 560 * view.s
            property real line: (root.listening ? 5 : 3) * view.s
            Behavior on line {
                NumberAnimation {
                    duration: Kirigami.Units.veryLongDuration
                    easing.type: Easing.InOutQuad
                }
            }

            x: 8 * view.s
            anchors.verticalCenter: parent.verticalCenter
            width: size
            height: size
            opacity: root.listening ? 1 : 0.8
            preferredRendererType: Shape.CurveRenderer

            Behavior on opacity {
                NumberAnimation {
                    duration: Kirigami.Units.veryLongDuration
                }
            }

            // Two circles, filled between them: a stroke can't take a gradient.
            ShapePath {
                strokeColor: "transparent"
                strokeWidth: -1
                fillRule: ShapePath.OddEvenFill
                fillGradient: LinearGradient {
                    x1: 0
                    y1: 0
                    x2: 0
                    y2: ring.size
                    GradientStop { position: 0; color: Qt.rgba(1, 1, 1, 0.95) }
                    GradientStop { position: 0.45; color: Qt.rgba(1, 1, 1, 0.39) }
                    GradientStop { position: 1; color: Qt.rgba(1, 1, 1, 0.07) }
                }

                PathAngleArc {
                    centerX: ring.size / 2
                    centerY: ring.size / 2
                    radiusX: ring.size / 2 - 1
                    radiusY: radiusX
                    startAngle: 0
                    sweepAngle: 360
                }
                PathAngleArc {
                    centerX: ring.size / 2
                    centerY: ring.size / 2
                    radiusX: ring.size / 2 - 1 - ring.line
                    radiusY: radiusX
                    startAngle: 0
                    sweepAngle: 360
                }
            }

            // One turn in 90 seconds.
            Timer {
                interval: 200
                repeat: true
                running: root.animated && !root.listening && view.visible
                onTriggered: ring.rotation = (ring.rotation + 0.8) % 360
            }

            SequentialAnimation on scale {
                running: root.animated && root.listening
                loops: Animation.Infinite
                NumberAnimation { to: 1.02; duration: 1600; easing.type: Easing.InOutSine }
                NumberAnimation { to: 0.985; duration: 1600; easing.type: Easing.InOutSine }
                onStopped: ring.scale = 1
            }
        }

        Column {
            x: 690 * view.s
            anchors.verticalCenter: parent.verticalCenter
            spacing: 14 * view.s

            Label {
                text: clock.dateTime.toLocaleDateString(Qt.locale(), i18nc("@label Qt date format, as in Tuesday, December 29", "dddd, MMMM d"))
                color: "#a3a5ab"
                font.pixelSize: Math.round(19 * view.s)
            }

            Label {
                text: root.listening ? i18nc("@title", "Listening.") : i18nc("@title the computer, waiting", "Still here.")
                color: "#e9eaec"
                font.pixelSize: Math.round(42 * view.s)
                font.letterSpacing: -0.42 * view.s
            }

            Label {
                text: root.listening ? i18nc("@info", "Let go when you are done.")
                    : i18nc("@info %1 and %2 are keyboard keys", "Hold %1 + %2 to speak.", i18nc("@info keyboard key", "Super"), i18nc("@info keyboard key", "Space"))
                color: "#8b8d93"
                font.pixelSize: Math.round(21 * view.s)
            }
        }
    }
}
