import QtQuick

// xHyprland-wpp — roulette pill, bottom right. Emits pressed() on click;
// the spin pulse runs internally while spinning is true.
Rectangle {
    id: spinRoot

    property bool spinning: false
    property real enterBg: 1
    property color accentA: "#ffffff"
    property color accentB: "#a1a1aa"
    property color accentC: "#52525b"

    signal pressed()

    z: 10
    anchors.right: parent.right
    anchors.rightMargin: 38
    anchors.bottom: parent.bottom
    anchors.bottomMargin: 22
    width: spinRoot.spinning ? 168 : 152
    height: 58
    radius: 29
    color: spinRoot.spinning ? "#1d1d28" : "#14141a"
    border.width: spinRoot.spinning ? 2 : 1
    border.color: spinRoot.spinning ? spinRoot.accentB : "#40ffffff"
    opacity: spinRoot.enterBg
    Behavior on width {
        NumberAnimation {
            duration: 180
            easing.type: Easing.OutQuad
        }
    }
    Rectangle {
        anchors.fill: parent
        anchors.margins: spinRoot.spinning ? 2 : 4
        radius: 27
        visible: !spinRoot.spinning
        opacity: 0.16
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop {
                position: 0.0
                color: spinRoot.accentA
            }
            GradientStop {
                position: 0.55
                color: spinRoot.accentB
            }
            GradientStop {
                position: 1.0
                color: spinRoot.accentC
            }
        }
    }
    Row {
        anchors.centerIn: parent
        spacing: 9
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: "⟳"
            color: "#ffffff"
            font.pixelSize: 22
            font.weight: Font.Bold
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: spinRoot.spinning ? "shuffling…" : "Roulette"
            color: "#ffffff"
            opacity: spinRoot.spinning ? 0.75 : 0.9
            font.pixelSize: 15
            font.weight: Font.DemiBold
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
