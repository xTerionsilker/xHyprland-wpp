import QtQuick

// xHyprland-wpp — caption: CURRENT badge + filename + kind chips + folder line.
// Purely presentational: main computes all strings and passes them in.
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
    property color accentB: "#a1a1aa"

    Rectangle {
        id: captionPill
        z: 10
        anchors.horizontalCenter: parent.horizontalCenter
        y: captionRoot.captionY
        width: Math.min(captionRow.implicitWidth + 52, captionRoot.maxWidth)
        height: 52
        radius: 26
        color: "#b3121218"
        border.width: 1
        border.color: "#33ffffff"
        opacity: captionRoot.enterBg
        Row {
            id: captionRow
            anchors.centerIn: parent
            spacing: 10
            Rectangle {
                id: currentBadge
                anchors.verticalCenter: parent.verticalCenter
                visible: captionRoot.isCurrent
                width: badgeText.implicitWidth + 22
                height: 26
                radius: 13
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop {
                        position: 0.0
                        color: captionRoot.accentA
                    }
                    GradientStop {
                        position: 1.0
                        color: captionRoot.accentB
                    }
                }
                Text {
                    id: badgeText
                    anchors.centerIn: parent
                    text: "● CURRENT"
                    color: "#0b0b10"
                    font.pixelSize: 12
                    font.weight: Font.Bold
                }
            }
            Text {
                id: captionTitle
                anchors.verticalCenter: parent.verticalCenter
                text: captionRoot.titleText
                color: "#f4f4f6"
                font.pixelSize: 17
                font.weight: Font.DemiBold
                elide: Text.ElideRight
                maximumLineCount: 1
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: captionRoot.showExt
                text: captionRoot.extText
                color: "#ffffff"
                opacity: 0.4
                font.pixelSize: 12
                font.weight: Font.Medium
            }
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                visible: !captionRoot.isEmpty && captionRoot.kind === "video"
                width: kindText.implicitWidth + 18
                height: 26
                radius: 13
                color: "#26ffffff"
                border.width: 1
                border.color: "#55ffffff"
                Text {
                    id: kindText
                    anchors.centerIn: parent
                    text: "▶ VIDEO"
                    color: "#ffffff"
                    font.pixelSize: 12
                    font.weight: Font.Bold
                }
            }
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                visible: !captionRoot.isEmpty && captionRoot.kind === "gif"
                width: gifText.implicitWidth + 18
                height: 26
                radius: 13
                color: "#26ffffff"
                border.width: 1
                border.color: "#55ffffff"
                Text {
                    id: gifText
                    anchors.centerIn: parent
                    text: "GIF"
                    color: "#ffffff"
                    font.pixelSize: 12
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
        color: "#ffffff"
        opacity: 0.42 * captionRoot.enterBg
        font.pixelSize: 13
    }
}
