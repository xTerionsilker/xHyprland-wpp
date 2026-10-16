import QtQuick
import "WallUtils.js" as WallUtils

// xHyprland-wpp — one gallery thumbnail cell (GridView delegate).
// filePath arrives as a delegate context role via modelData; focus state
// comes from the GridView.isCurrentItem attached property. Click selects,
// double-click / right-click applies.
Item {
    id: cellRoot

    property string filePath: ""
    property bool isCurrentWallpaper: false

    signal clicked(int idx)
    signal confirmed(int idx)

    width: GridView.view.cellWidth
    height: GridView.view.cellHeight
    property bool focused: GridView.isCurrentItem

    // Soft outer red glow on the current wallpaper cell.
    Rectangle {
        anchors.fill: parent
        anchors.margins: 6
        radius: 14
        color: "transparent"
        border.width: 2
        border.color: "#66ef4444"
        visible: cellRoot.isCurrentWallpaper
    }
    Rectangle {
        anchors.fill: parent
        anchors.margins: 10
        radius: 12
        color: cellRoot.focused ? "#2a0a0a" : "#1a0505"
        border.width: cellRoot.focused ? 2 : 1
        border.color: cellRoot.focused ? "#fecaca" : (cellRoot.isCurrentWallpaper ? "#f87171" : "#44ef4444")
        Image {
            anchors.fill: parent
            anchors.margins: 4
            anchors.bottomMargin: 26
            source: cellRoot.filePath === "" ? "" : "file://" + cellRoot.filePath
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: true
            smooth: true
        }
        Text {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.leftMargin: 10
            anchors.rightMargin: 10
            anchors.bottomMargin: 6
            height: 18
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideRight
            text: WallUtils.baseName(cellRoot.filePath)
            color: cellRoot.focused ? "#fecaca" : "#f87171"
            opacity: cellRoot.focused ? 0.95 : 0.65
            font.family: "Adwaita Sans"
            font.pixelSize: 11
        }
        // "NOW" badge: this wallpaper is currently applied.
        Rectangle {
            anchors.top: parent.top
            anchors.right: parent.right
            anchors.topMargin: 8
            anchors.rightMargin: 8
            width: nowText.implicitWidth + 14
            height: 18
            radius: 9
            color: "#b91c1c"
            border.width: 1
            border.color: "#fecaca"
            visible: cellRoot.isCurrentWallpaper
            Text {
                id: nowText
                anchors.centerIn: parent
                text: "NOW"
                color: "#fecaca"
                font.family: "MesloLGLDZ Nerd Font Mono"
                font.pixelSize: 9
                font.weight: Font.Bold
            }
        }
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: (mouse) => {
                if (mouse.button === Qt.RightButton)
                    cellRoot.confirmed(index);
                else
                    cellRoot.clicked(index);
            }
            onDoubleClicked: cellRoot.confirmed(index)
        }
    }
}
