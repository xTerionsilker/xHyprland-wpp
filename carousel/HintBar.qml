import QtQuick

// xHyprland-wpp — hint chips at the bottom (static, no signals).
// Glass chips: dark purple translucent + lavender hairline.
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
                radius: 15
                color: "#9912002e"
                border.width: 1
                border.color: "#44c084fc"
                Text {
                    id: keyText
                    anchors.centerIn: parent
                    text: modelData[0]
                    color: "#e9d5ff"
                    opacity: 0.9
                    font.family: "MesloLGLDZ Nerd Font Mono"
                    font.pixelSize: 12
                    font.weight: Font.Bold
                }
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: modelData[1]
                color: "#a78bfa"
                font.family: "Adwaita Sans"
                font.pixelSize: 12
            }
            Item {
                width: 6
                height: 1
            }
        }
    }
}
