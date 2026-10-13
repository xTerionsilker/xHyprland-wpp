import QtQuick
import "WallUtils.js" as WallUtils

// xHyprland-wpp — main carousel card (PathView delegate).
// Lives in its own file: `index` and the model roles (filePath, isEmpty)
// arrive as delegate context properties, PathView.* as attached properties.
// Everything else (sizes, accents, view position) is passed in as props by
// carousel.qml so this file never reaches across scope.
Item {
    id: cardRoot

    property int cardW: 560
    property int cardH: 350
    property real enterClock: 1
    property int viewCurrent: 0
    property color accentA: "#d8b4fe"
    property color accentB: "#a855f7"
    property color accentC: "#4c1d95"

    signal cardClicked(int idx)
    signal cardDoubleClicked(int idx)
    signal cardRightClicked(int idx)

    width: cardRoot.cardW
    height: cardRoot.cardH
    // Entrance: center first, ±k pairs together (delay by distance from current).
    property real enterP: Math.max(0, Math.min(1, (cardRoot.enterClock - Math.abs(index - cardRoot.viewCurrent) * 0.12) / 0.4))
    property real enterE: 1 - Math.pow(1 - enterP, 3)
    scale: PathView.cardScale * (0.5 + 0.5 * enterE)
    opacity: PathView.cardOpacity * enterE
    rotation: PathView.cardAngle
    visible: PathView.onPath
    z: PathView.isCurrentItem ? 5 : 0

    // Soft drop shadow.
    Rectangle {
        x: 0
        y: 12
        width: parent.width
        height: parent.height
        radius: 14
        color: "#000000"
        opacity: PathView.isCurrentItem ? 0.6 : 0.4
    }
    // Active ring: 2px purple gradient, echoing the Hyprland active border.
    // Plus a soft outer purple glow on the centered card (glass deck).
    Rectangle {
        anchors.fill: parent
        anchors.margins: -2
        radius: 16
        visible: PathView.isCurrentItem
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop {
                position: 0.0
                color: cardRoot.accentA
            }
            GradientStop {
                position: 0.55
                color: cardRoot.accentB
            }
            GradientStop {
                position: 1.0
                color: cardRoot.accentC
            }
        }
    }
    Rectangle {
        anchors.fill: parent
        anchors.margins: -8
        radius: 22
        visible: PathView.isCurrentItem
        color: "transparent"
        border.width: 1
        border.color: "#44a855f7"
    }
    Rectangle {
        anchors.fill: parent
        radius: 14
        color: "#140a1e"
        border.width: PathView.isCurrentItem ? 0 : 1
        border.color: "#44c084fc"
        // Empty placeholder card.
        Column {
            anchors.centerIn: parent
            spacing: 10
            visible: isEmpty
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "EMPTY"
                color: "#e9d5ff"
                opacity: 0.8
                font.family: "MesloLGLDZ Nerd Font Mono"
                font.pixelSize: 26
                font.weight: Font.Bold
                font.letterSpacing: 3
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "no wallpapers in folder"
                color: "#a78bfa"
                font.family: "MesloLGLDZ Nerd Font Mono"
                font.pixelSize: 12
            }
        }
        Image {
            anchors.fill: parent
            anchors.margins: 6
            source: (isEmpty || filePath === "") ? "" : "file://" + filePath
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: true
            smooth: true
            visible: !isEmpty
        }
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: (mouse) => {
                if (mouse.button === Qt.RightButton) {
                    if (!isEmpty)
                        cardRoot.cardRightClicked(index);
                } else {
                    if (!isEmpty)
                        cardRoot.cardClicked(index);
                }
            }
            onDoubleClicked: (mouse) => {
                if (mouse.button === Qt.LeftButton)
                    cardRoot.cardDoubleClicked(index);
            }
        }
    }
    // Mirror reflection under the centered card.
    Item {
        visible: PathView.isCurrentItem && !isEmpty
        y: parent.height + 10
        width: parent.width
        height: Math.round(parent.height * 0.30)
        clip: true
        opacity: 0.4
        Image {
            id: reflImg
            anchors.fill: parent
            source: (isEmpty || filePath === "") ? "" : "file://" + filePath
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: true
            transform: Scale {
                yScale: -1
                origin.x: reflImg.width / 2
                origin.y: reflImg.height / 2
            }
        }
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop {
                    position: 0.0
                    color: "#660a0014"
                }
                GradientStop {
                    position: 1.0
                    color: "#ff0a0014"
                }
            }
        }
    }
}
