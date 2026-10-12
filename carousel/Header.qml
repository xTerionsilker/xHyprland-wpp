import QtQuick

// xHyprland-wpp — header: glass pill with count / index in the black & purple theme.
Item {
    id: headerRoot

    property int currentIndex: 0
    property int totalCount: 0
    property real enterBg: 1
    property int enterRise: 0

    z: 10
    anchors.top: parent.top
    anchors.topMargin: 28 + headerRoot.enterRise
    anchors.horizontalCenter: parent.horizontalCenter
    width: headerBox.width
    height: headerBox.height
    opacity: headerRoot.enterBg

    Rectangle {
        id: headerBox
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        width: headerRow.implicitWidth + 36
        height: 42
        radius: 21
        color: "#9912002e"
        border.width: 1
        border.color: "#55c084fc"

        // Top specular sheen (iOS glass).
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
            id: headerRow
            anchors.centerIn: parent
            spacing: 12

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "WALLPAPERS"
                color: "#e9d5ff"
                opacity: 0.85
                font.family: "MesloLGLDZ Nerd Font Mono"
                font.pixelSize: 12
                font.weight: Font.DemiBold
                font.letterSpacing: 2
            }

            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: 1
                height: 14
                color: "#55c084fc"
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: headerRoot.totalCount === 0 ? "0 / 0" : ((headerRoot.currentIndex + 1) + " / " + headerRoot.totalCount)
                color: "#d8b4fe"
                font.family: "MesloLGLDZ Nerd Font Mono"
                font.pixelSize: 12
                font.weight: Font.Bold
            }
        }
    }
}
