import QtQuick

// xHyprland-wpp — roulette button, bottom right. Emits pressed() on click;
// the spin pulse runs internally while spinning is true.
Rectangle {
    id: spinRoot

    property bool spinning: false
    property real enterBg: 1
    property color accentA: "#ffffff"
    property color accentB: "#9d9d9d"
    property color accentC: "#555555"

    signal pressed()

    z: 10
    anchors.right: parent.right
    anchors.rightMargin: 38
    anchors.bottom: parent.bottom
    anchors.bottomMargin: 22
    width: spinRoot.spinning ? 172 : 156
    height: 52
    radius: 12
    color: spinRoot.spinning ? "#1c1c1c" : "#161616"
    border.width: spinRoot.spinning ? 2 : 1
    border.color: spinRoot.spinning ? "#f2f2f2" : "#2effffff"
    opacity: spinRoot.enterBg
    Behavior on width {
        NumberAnimation {
            duration: 180
            easing.type: Easing.OutQuad
        }
    }
    Row {
        anchors.centerIn: parent
        spacing: 9
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: "⟳"
            color: "#ffffff"
            opacity: spinRoot.spinning ? 0.75 : 0.9
            font.pixelSize: 20
            font.weight: Font.Bold
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: spinRoot.spinning ? "SHUFFLING" : "ROULETTE"
            color: "#ffffff"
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
