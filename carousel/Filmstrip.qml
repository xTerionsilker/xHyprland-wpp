import QtQuick

// xHyprland-wpp — filmstrip: synced thumbnails, click to jump.
// currentIndex is bound one-way from the main PathView; clicks go back
// out through jumped(idx). Centering is handled internally.
ListView {
    id: stripRoot

    property real enterBg: 1
    property real stripY: 0
    property real maxWidth: 800
    property color accent: "#ef4444"

    signal jumped(int idx)
    signal confirmed(int idx)

    z: 10
    anchors.horizontalCenter: parent.horizontalCenter
    y: stripRoot.stripY
    width: Math.min(stripRoot.maxWidth, count * 84)
    height: 64
    visible: count > 1
    opacity: stripRoot.enterBg
    orientation: ListView.Horizontal
    interactive: false
    spacing: 8
    preferredHighlightBegin: width / 2 - 38
    preferredHighlightEnd: width / 2 - 38
    highlightRangeMode: ListView.StrictlyEnforceRange
    highlightMoveDuration: 180

    delegate: Item {
        width: 76
        height: 60
        property bool isCur: index === stripRoot.currentIndex
        scale: isCur ? 1.12 : 1.0
        Behavior on scale {
            NumberAnimation {
                duration: 160
                easing.type: Easing.OutQuad
            }
        }
        Rectangle {
            anchors.fill: parent
            radius: 10
            color: "#991a0000"
            border.width: isCur ? 2 : 1
            border.color: isCur ? "#fecaca" : "#44ef4444"
            opacity: isCur ? 1.0 : 0.5
            Image {
                anchors.fill: parent
                anchors.margins: 3
                source: (isEmpty || filePath === "") ? "" : "file://" + filePath
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                cache: true
                smooth: true
                visible: !isEmpty
            }
            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                onClicked: (mouse) => {
                    if (mouse.button === Qt.RightButton) {
                        stripRoot.confirmed(index);
                    } else {
                        stripRoot.jumped(index);
                    }
                }
            }
        }
    }
}
