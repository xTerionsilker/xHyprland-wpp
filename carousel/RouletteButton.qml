import QtQuick

// xHyprland-wpp — roulette button, bottom right. Emits pressed() on click;
// the spin pulse runs internally while spinning is true.
// Glass pill in the black & purple theme.
Rectangle {
    id: spinRoot

    property bool spinning: false
    property real enterBg: 1
    property color accentA: "#d8b4fe"
    property color accentB: "#a855f7"
    property color accentC: "#4c1d95"

    signal pressed()

    z: 10
    anchors.right: parent.right
    anchors.rightMargin: 38
    anchors.bottom: parent.bottom
    anchors.bottomMargin: 22
    width: spinRoot.spinning ? 172 : 156
    height: 52
    radius: 26
    color: spinRoot.spinning ? "#cc2a1650" : "#9912002e"
    border.width: spinRoot.spinning ? 2 : 1
    border.color: spinRoot.spinning ? "#d8b4fe" : "#55c084fc"
    opacity: spinRoot.enterBg
    Behavior on width {
        NumberAnimation {
            duration: 180
            easing.type: Easing.OutQuad
        }
    }
    // Glass sheen overlay.
    Rectangle {
        anchors.fill: parent
        radius: parent.radius
        gradient: Gradient {
            GradientStop {
                position: 0.0
                color: "#26ffffff"
            }
            GradientStop {
                position: 0.45
                color: "#00ffffff"
            }
            GradientStop {
                position: 1.0
                color: "#1aa855f7"
            }
        }
    }
    Row {
        anchors.centerIn: parent
        spacing: 9
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: "⟳"
            color: "#e9d5ff"
            opacity: spinRoot.spinning ? 0.75 : 0.9
            font.pixelSize: 20
            font.weight: Font.Bold
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: spinRoot.spinning ? "SHUFFLING" : "ROULETTE"
            color: "#e9d5ff"
            opacity: spinRoot.spinning ? 0.75 : 0.9
            font.family: "MesloLGLDZ Nerd Font Mono"
            font.pixelSize: 12
            font.weight: Font.Bold
            font.letterSpacing: 1
        }
    }
    MouseArea {
        anchors.fill: parent
        onClicked: spinRoot.pressed()
    }
    SequentialAnimation {
        running: spinRoot.spinning
        loops: Animation.Infinite
        NumberAnimation {
            target: spinRoot
            property: "scale"
            from: 1.0
            to: 1.07
            duration: 300
            easing.type: Easing.InOutQuad
        }
        NumberAnimation {
            target: spinRoot
            property: "scale"
            from: 1.07
            to: 1.0
            duration: 300
            easing.type: Easing.InOutQuad
        }
    }
}
