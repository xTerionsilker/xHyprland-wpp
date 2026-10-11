import QtQuick

// xHyprland-wpp — hint chips at the bottom (static, no signals).
Row {
    id: hintRoot

    property real enterBg: 1
    property int enterRise: 0

    z: 10
    anchors.bottom: parent.bottom
    anchors.bottomMargin: 26 + hintRoot.enterRise
    anchors.horizontalCenter: parent.horizontalCenter
    spacing: 8
    opacity: hintRoot.enterBg

    Repeater {
        model: [["← →", "browse"], ["↑ ↓", "group"], ["R", "roulette"], ["Enter", "apply"], ["Esc", "cancel"]]
        delegate: Row {
            spacing: 7
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: keyText.implicitWidth + 18
                height: 30
                radius: 9
                color: "#1a1a22"
                border.width: 1
                border.color: "#30ffffff"
                Text {
                    id: keyText
                    anchors.centerIn: parent
                    text: modelData[0]
                    color: "#ffffff"
                    opacity: 0.9
                    font.pixelSize: 13
                    font.weight: Font.Bold
                }
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: modelData[1]
                color: "#ffffff"
                opacity: 0.45
                font.pixelSize: 13
            }
            Item {
                width: 6
                height: 1
            }
        }
    }
}
