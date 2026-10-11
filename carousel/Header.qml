import QtQuick
import "WallUtils.js" as WallUtils

// xHyprland-wpp — header: brand + counter + gradient progress + group tabs.
// Counts are static after startup; main passes them as groupCounts.
// Emits groupSelected(idx) when a tab is clicked.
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
    property color accentB: "#a1a1aa"
    property color accentC: "#52525b"

    signal groupSelected(int idx)

    z: 10
    anchors.top: parent.top
    anchors.topMargin: 30 + headerRoot.enterRise
    anchors.horizontalCenter: parent.horizontalCenter
    spacing: 10
    opacity: headerRoot.enterBg

    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 8
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: 7
            height: 7
            radius: 4
            color: headerRoot.accentA
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: "W A L L S W I T C H E R"
            color: "#ffffff"
            opacity: 0.55
            font.pixelSize: 13
            font.weight: Font.Medium
        }
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: 7
            height: 7
            radius: 4
            color: headerRoot.accentC
        }
    }
    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 8
        Text {
            anchors.baseline: parent.bottom
            text: (headerRoot.itemCount === 0 || headerRoot.isEmpty) ? "00" : WallUtils.pad2(headerRoot.currentIndex + 1)
            color: "#ffffff"
            font.pixelSize: 34
            font.weight: Font.Bold
        }
        Text {
            anchors.baseline: parent.bottom
            anchors.baselineOffset: -4
            text: (headerRoot.itemCount === 0 || headerRoot.isEmpty) ? "/ 00" : "/ " + WallUtils.pad2(headerRoot.itemCount)
            color: "#ffffff"
            opacity: 0.45
            font.pixelSize: 18
        }
    }
    Item {
        anchors.horizontalCenter: parent.horizontalCenter
        width: 220
        height: 5
        Rectangle {
            anchors.fill: parent
            radius: 3
            color: "#26ffffff"
        }
        Rectangle {
            width: (headerRoot.itemCount === 0 || headerRoot.isEmpty) ? 0 : parent.width * (headerRoot.currentIndex + 1) / headerRoot.itemCount
            height: parent.height
            radius: 3
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop {
                    position: 0.0
                    color: headerRoot.accentA
                }
                GradientStop {
                    position: 0.55
                    color: headerRoot.accentB
                }
                GradientStop {
                    position: 1.0
                    color: headerRoot.accentC
                }
            }
        }
    }
    // Group tabs: Photos / Videos / GIFs (click or ↑ ↓).
    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 8
        Repeater {
            model: 3
            delegate: Rectangle {
                width: tabText.implicitWidth + 30
                height: 32
                radius: 16
                color: index === headerRoot.groupIndex ? "#e6ffffff" : "#14141a"
                border.width: 1
                border.color: index === headerRoot.groupIndex ? "#e6ffffff" : "#30ffffff"
                Text {
                    id: tabText
                    anchors.centerIn: parent
                    text: headerRoot.groupNames[index] + " " + headerRoot.groupCounts[index]
                    color: index === headerRoot.groupIndex ? "#0b0b10" : "#ffffff"
                    opacity: index === headerRoot.groupIndex ? 1.0 : 0.65
                    font.pixelSize: 13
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
