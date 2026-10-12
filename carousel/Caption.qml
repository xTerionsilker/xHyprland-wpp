import QtQuick

// xHyprland-wpp — caption: glass index card with CURRENT block + filename +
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
    property color accentA: "#d8b4fe"
    property color accentB: "#a855f7"

    Rectangle {
        id: captionPill
        z: 10
        anchors.horizontalCenter: parent.horizontalCenter
        y: captionRoot.captionY
        width: Math.min(captionRow.implicitWidth + 56, captionRoot.maxWidth)
        height: 56
        radius: 28
        color: "#9912002e"
        border.width: 1
        border.color: "#55c084fc"
        opacity: captionRoot.enterBg
        // iOS glass sheen: bright top edge fading into a purple base.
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
            id: captionRow
            anchors.centerIn: parent
            spacing: 10
            Rectangle {
                id: currentBadge
                anchors.verticalCenter: parent.verticalCenter
                visible: captionRoot.isCurrent
                width: badgeText.implicitWidth + 20
                height: 26
                radius: 13
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop {
                        position: 0.0
                        color: "#d8b4fe"
                    }
                    GradientStop {
                        position: 1.0
                        color: "#a855f7"
                    }
                }
                Text {
                    id: badgeText
                    anchors.centerIn: parent
                    text: "● CURRENT"
                    color: "#0a0014"
                    font.family: "MesloLGLDZ Nerd Font Mono"
                    font.pixelSize: 11
                    font.weight: Font.Bold
                }
            }
            Text {
                id: captionTitle
                anchors.verticalCenter: parent.verticalCenter
                text: captionRoot.titleText
                color: "#e9d5ff"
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
                color: "#a78bfa"
                font.family: "MesloLGLDZ Nerd Font Mono"
                font.pixelSize: 12
                font.weight: Font.Medium
            }
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                visible: !captionRoot.isEmpty && captionRoot.kind === "video"
                width: kindText.implicitWidth + 18
                height: 26
                radius: 13
                color: "#33a855f7"
                border.width: 1
                border.color: "#66c084fc"
                Text {
                    id: kindText
                    anchors.centerIn: parent
                    text: "▶ VIDEO"
                    color: "#e9d5ff"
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
                radius: 13
                color: "#33a855f7"
                border.width: 1
                border.color: "#66c084fc"
                Text {
                    id: gifText
                    anchors.centerIn: parent
                    text: "GIF"
                    color: "#e9d5ff"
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
        color: "#a78bfa"
        opacity: captionRoot.enterBg
        font.family: "MesloLGLDZ Nerd Font Mono"
        font.pixelSize: 12
    }
}
