import QtQuick
import "WallUtils.js" as WallUtils

// xHyprland-wpp — header: wordmark + mono counter + hairline progress +
// segmented group tabs. Counts are static after startup; main passes them
// as groupCounts. Emits groupSelected(idx) when a tab is clicked.
Column {
    id: headerRoot

    property int currentIndex: -1
    property int itemCount: 0
    property bool isEmpty: true
    property int groupIndex: 0
    property var groupNames: ["Photos", "Videos", "GIFs"]
    property var groupCounts: [0, 0, 0]
    property real enterBg: 1
    property int enterRise: 0
    property color accentA: "#ffffff"
    property color accentB: "#9d9d9d"
    property color accentC: "#555555"

    signal groupSelected(int idx)

    z: 10
    anchors.top: parent.top
    anchors.topMargin: 28 + headerRoot.enterRise
    anchors.horizontalCenter: parent.horizontalCenter
    spacing: 12
    opacity: headerRoot.enterBg

    // Wordmark.
    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 10
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: 8
            height: 8
            color: headerRoot.accentA
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: "WALLSWITCHER"
            color: "#ffffff"
            font.family: "Adwaita Sans"
            font.pixelSize: 13
            font.weight: Font.Medium
            font.letterSpacing: 4
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: "/ INDEX"
            color: "#7a7a7a"
            font.family: "MesloLGLDZ Nerd Font Mono"
            font.pixelSize: 12
        }
    }
    // Counter: tabular mono numerals.
    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 8
        Text {
            anchors.baseline: parent.bottom
            text: (headerRoot.itemCount === 0 || headerRoot.isEmpty) ? "00" : WallUtils.pad2(headerRoot.currentIndex + 1)
            color: "#ffffff"
            font.family: "MesloLGLDZ Nerd Font Mono"
            font.pixelSize: 38
            font.weight: Font.Bold
        }
        Text {
            anchors.baseline: parent.bottom
            anchors.baselineOffset: -5
            text: (headerRoot.itemCount === 0 || headerRoot.isEmpty) ? "/ 00" : "/ " + WallUtils.pad2(headerRoot.itemCount)
            color: "#7a7a7a"
            font.family: "MesloLGLDZ Nerd Font Mono"
            font.pixelSize: 17
        }
    }
    // Hairline progress.
    Item {
        anchors.horizontalCenter: parent.horizontalCenter
        width: 240
        height: 2
        Rectangle {
            anchors.fill: parent
            color: "#24ffffff"
        }
        Rectangle {
            width: (headerRoot.itemCount === 0 || headerRoot.isEmpty) ? 0 : parent.width * (headerRoot.currentIndex + 1) / headerRoot.itemCount
            height: parent.height
            color: "#f2f2f2"
        }
    }
    // Segmented group tabs: Photos / Videos / GIFs (click or ↑ ↓).
    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        width: tabRow.implicitWidth + 8
        height: 38
        radius: 10
        color: "#161616"
        border.width: 1
        border.color: "#24ffffff"
        Row {
            id: tabRow
            anchors.centerIn: parent
            spacing: 4
            Repeater {
                model: 3
                delegate: Rectangle {
                    width: tabText.implicitWidth + 26
                    height: 30
                    radius: 7
                    color: index === headerRoot.groupIndex ? "#f2f2f2" : "transparent"
                    Text {
                        id: tabText
                        anchors.centerIn: parent
                        text: headerRoot.groupNames[index].toUpperCase() + "  " + headerRoot.groupCounts[index]
                        color: index === headerRoot.groupIndex ? "#101010" : "#c8c8c8"
                        opacity: index === headerRoot.groupIndex ? 1.0 : 0.7
                        font.family: "MesloLGLDZ Nerd Font Mono"
                        font.pixelSize: 12
                        font.weight: Font.DemiBold
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: headerRoot.groupSelected(index)
                    }
                }
            }
        }
    }
}
