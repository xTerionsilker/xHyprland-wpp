import QtQuick

// xHyprland-wpp — gallery group rail: filter chips for wallpaper groups
// (subfolders). Chip 0 is always "All"; the rest follow groupList order.
// Clicks go out through picked(idx) where idx 0 = All, N+1 = group N.
Item {
    id: railRoot

    property var chips: []
    property int activeChip: 0
    property real maxWidth: 800
    property real enterBg: 1

    signal picked(int idx)

    height: 36
    anchors.horizontalCenter: parent.horizontalCenter
    width: Math.min(railRoot.maxWidth, railRow.childrenRect.width)
    visible: railRoot.chips.length > 1
    opacity: railRoot.enterBg

    Row {
        id: railRow
        anchors.centerIn: parent
        spacing: 8
        Repeater {
            model: railRoot.chips
            delegate: Item {
                id: chipCell
                width: chipBox.width
                height: 36
                property bool active: index === railRoot.activeChip
                Rectangle {
                    id: chipBox
                    anchors.verticalCenter: parent.verticalCenter
                    width: chipText.implicitWidth + 30
                    height: 32
                    radius: 16
                    color: chipCell.active ? "#b91c1c" : "#991a0000"
                    border.width: chipCell.active ? 2 : 1
                    border.color: chipCell.active ? "#fecaca" : "#44ef4444"
                    Text {
                        id: chipText
                        anchors.centerIn: parent
                        text: modelData.label + "  ·  " + modelData.count
                        color: chipCell.active ? "#fecaca" : "#f87171"
                        opacity: chipCell.active ? 1.0 : 0.75
                        font.family: "MesloLGLDZ Nerd Font Mono"
                        font.pixelSize: 12
                        font.weight: chipCell.active ? Font.Bold : Font.Normal
                    }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: railRoot.picked(index)
                    }
                }
            }
        }
    }
}
