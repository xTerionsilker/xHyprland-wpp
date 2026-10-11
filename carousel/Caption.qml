import QtQuick

// xHyprland-wpp — caption: index card with CURRENT block + filename +
// kind chips + folder line. Purely presentational: main computes all
// strings and passes them in.
Item {
    id: captionRoot

    // Fill the scene so children's parent-anchors resolve against full size
    // (as when they were direct scene children), and stay above the cards.
    anchors.fill: parent
    z: 10

    property real captionY: 0
    property real maxWidth: 800
    property string titleText: ""
    property string extText: ""
    property bool showExt: false
    property string kind: ""
    property bool isEmpty: false
    property bool isCurrent: false
    property string folderText: ""
    property bool spinning: false
    property real enterBg: 1
    property color accentA: "#ffffff"
    property color accentB: "#9d9d9d"

    Rectangle {
        id: captionPill
        z: 10
        anchors.horizontalCenter: parent.horizontalCenter
        y: captionRoot.captionY
        width: Math.min(captionRow.implicitWidth + 56, captionRoot.maxWidth)
        height: 56
        radius: 14
        color: "#e6101010"
        border.width: 1
        border.color: "#2effffff"
        opacity: captionRoot.enterBg
        Row {
            id: captionRow
            anchors.centerIn: parent
            spacing: 10
            Rectangle {
                id: currentBadge
                anchors.verticalCenter: parent.verticalCenter
                visible: captionRoot.isCurrent
                width: badgeText.implicitWidth + 20
                height: 26
                radius: 6
                color: "#f2f2f2"
                Text {
                    id: badgeText
                    anchors.centerIn: parent
                    text: "● CURRENT"
                    color: "#101010"
                    font.family: "MesloLGLDZ Nerd Font Mono"
                    font.pixelSize: 11
                    font.weight: Font.Bold
                }
            }
            Text {
                id: captionTitle
                anchors.verticalCenter: parent.verticalCenter
                text: captionRoot.titleText
                color: "#f2f2f2"
                font.family: "Adwaita Sans"
                font.pixelSize: 18
                font.weight: Font.DemiBold
                elide: Text.ElideRight
                maximumLineCount: 1
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: captionRoot.showExt
                text: captionRoot.extText
                color: "#7a7a7a"
                font.family: "MesloLGLDZ Nerd Font Mono"
                font.pixelSize: 12
                font.weight: Font.Medium
            }
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                visible: !captionRoot.isEmpty && captionRoot.kind === "video"
                width: kindText.implicitWidth + 18
                height: 26
                radius: 6
                color: "#12ffffff"
                border.width: 1
                border.color: "#2effffff"
                Text {
                    id: kindText
                    anchors.centerIn: parent
                    text: "▶ VIDEO"
                    color: "#ffffff"
                    font.family: "MesloLGLDZ Nerd Font Mono"
                    font.pixelSize: 11
                    font.weight: Font.Bold
                }
            }
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                visible: !captionRoot.isEmpty && captionRoot.kind === "gif"
                width: gifText.implicitWidth + 18
                height: 26
                radius: 6
                color: "#12ffffff"
                border.width: 1
                border.color: "#2effffff"
                Text {
                    id: gifText
                    anchors.centerIn: parent
                    text: "GIF"
                    color: "#ffffff"
                    font.family: "MesloLGLDZ Nerd Font Mono"
                    font.pixelSize: 11
                    font.weight: Font.Bold
                }
            }
        }
    }
    Text {
        z: 10
        anchors.horizontalCenter: parent.horizontalCenter
        y: captionPill.y + captionPill.height + 8
        text: captionRoot.folderText === "" ? "" : "▸ " + captionRoot.folderText + (captionRoot.spinning ? "   •   shuffling…" : "")
        color: "#7a7a7a"
        opacity: captionRoot.enterBg
        font.family: "MesloLGLDZ Nerd Font Mono"
        font.pixelSize: 12
    }
}
