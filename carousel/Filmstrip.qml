import QtQuick

// xHyprland-wpp — filmstrip: synced thumbnails, click to jump.
// currentIndex is bound one-way from the main PathView; clicks go back
// out through jumped(idx). Centering is handled internally.
ListView {
    id: stripRoot

    property real enterBg: 1
    property real stripY: 0
    property real maxWidth: 800
    property color accent: "#a855f7"

    signal jumped(int idx)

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

    onCurrentIndexChanged: positionViewAtIndex(currentIndex, ListView.Center)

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
            color: "#9912002e"
            border.width: isCur ? 2 : 1
            border.color: isCur ? "#d8b4fe" : "#44c084fc"
            opacity: isCur ? 1.0 : 0.5
            Image {
                anchors.fill: parent
                anchors.margins: 3
                source: isEmpty ? "" : (kind === "video" ? (typeof preview !== "undefined" && preview ? "file://" + preview : "") : "file://" + filePath)
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                cache: true
                smooth: true
                visible: !isEmpty && (kind !== "video" || (typeof preview !== "undefined" && preview))
            }
            // Video thumb: small play badge over the first frame;
            // full-size badge only when no thumbnail was generated.
            Text {
                anchors.centerIn: parent
                visible: !isEmpty && kind === "video" && !(typeof preview !== "undefined" && preview)
                text: "▶"
                color: "#ffffff"
                opacity: 0.85
                font.pixelSize: 22
                font.weight: Font.Bold
            }
            Text {
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.rightMargin: 6
                anchors.bottomMargin: 4
                visible: !isEmpty && kind === "video" && (typeof preview !== "undefined" && preview)
                text: "▶"
                color: "#ffffff"
                opacity: 0.9
                font.family: "MesloLGLDZ Nerd Font Mono"
                font.pixelSize: 12
                font.weight: Font.Bold
                style: Text.Outline
                styleColor: "#a0000000"
            }
            MouseArea {
                anchors.fill: parent
                onClicked: stripRoot.jumped(index)
            }
        }
    }
}
