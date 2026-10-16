import QtQuick

// xHyprland-wpp — hint chips at the bottom (static, no signals).
// Glass chips: dark red translucent + rosy hairline.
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
        model: [["← → ↑ ↓", "browse"], ["Tab / 0–9", "groups"], ["Enter", "apply"], ["Esc", "cancel"]]
        delegate: Row {
            spacing: 7
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: keyText.implicitWidth + 18
                height: 30
                radius: 15
                color: "#991a0000"
                border.width: 1
                border.color: "#44ef4444"
                Text {
                    id: keyText
                    anchors.centerIn: parent
                    text: modelData[0]
                    color: "#fecaca"
                    opacity: 0.9
                    font.family: "MesloLGLDZ Nerd Font Mono"
                    font.pixelSize: 12
                    font.weight: Font.Bold
                }
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: modelData[1]
                color: "#f87171"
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
