import QtQuick
import "WallUtils.js" as WallUtils

// xHyprland-wpp — preview pane: large live preview of the focused
// wallpaper plus its meta (name, group, position, resolution).
// Passive except double-click / right-click, which apply via confirmed().
Item {
    id: paneRoot

    property string filePath: ""
    property string groupName: ""
    property string posText: ""
    property real enterBg: 1

    signal confirmed()

    opacity: paneRoot.enterBg

    Rectangle {
        anchors.fill: parent
        radius: 14
        color: "#140606"
        border.width: 1
        border.color: "#44ef4444"
        Image {
            id: previewImg
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.topMargin: 10
            anchors.leftMargin: 10
            anchors.rightMargin: 10
            height: parent.height - metaCol.height - 30
            source: paneRoot.filePath === "" ? "" : "file://" + paneRoot.filePath
            fillMode: Image.PreserveAspectFit
            asynchronous: true
            cache: true
            smooth: true
        }
        Column {
            id: metaCol
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.leftMargin: 14
            anchors.rightMargin: 14
            anchors.bottomMargin: 12
            spacing: 4
            Text {
                width: parent.width
                elide: Text.ElideRight
                maximumLineCount: 2
                wrapMode: Text.Wrap
                text: WallUtils.baseName(paneRoot.filePath)
                color: "#fecaca"
                font.family: "Adwaita Sans"
                font.pixelSize: 14
                font.weight: Font.Bold
            }
            Text {
                width: parent.width
                elide: Text.ElideRight
                text: "group · " + WallUtils.groupLabel(paneRoot.groupName)
                color: "#f87171"
                opacity: 0.85
                font.family: "Adwaita Sans"
                font.pixelSize: 12
            }
            Text {
                width: parent.width
                text: paneRoot.posText + (previewImg.status === Image.Ready ? " · " + previewImg.sourceSize.width + "×" + previewImg.sourceSize.height : "")
                color: "#f87171"
                opacity: 0.6
                font.family: "MesloLGLDZ Nerd Font Mono"
                font.pixelSize: 11
            }
        }
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: (mouse) => {
                if (mouse.button === Qt.RightButton)
                    paneRoot.confirmed();
            }
            onDoubleClicked: paneRoot.confirmed()
        }
    }
}
