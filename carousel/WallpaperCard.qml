import QtQuick
import "WallUtils.js" as WallUtils

// xHyprland-wpp — main carousel card (PathView delegate).
// Lives in its own file: `index` and the model roles (filePath, kind,
// isEmpty) arrive as delegate context properties, PathView.* as attached
// properties. Everything else (sizes, accents, view position) is passed
// in as props by carousel.qml so this file never reaches across scope.
Item {
    id: cardRoot

    property int cardW: 560
    property int cardH: 350
    property real enterClock: 1
    property int viewCurrent: 0
    property color accentA: "#ffffff"
    property color accentB: "#a1a1aa"
    property color accentC: "#52525b"
    property real glowOpacity: 0.4
    property string emptyGroupName: ""

    signal cardClicked(int idx)
    signal cardDoubleClicked(int idx)

    // First-frame thumbnail for videos ("" for stills / not yet generated).
    // Arrives as the `preview` model role; stills ignore it.
    property string previewPath: typeof preview !== "undefined" && preview ? preview : ""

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

    // Soft outer aura behind the centered card (breathes via glowOpacity).
    Rectangle {
        anchors.fill: parent
        anchors.margins: -22
        radius: 42
        color: cardRoot.accentB
        opacity: PathView.isCurrentItem ? cardRoot.glowOpacity * 0.5 : 0
        visible: PathView.isCurrentItem
    }
    // Soft drop shadow.
    Rectangle {
        x: 0
        y: 16
        width: parent.width
        height: parent.height
        radius: 26
        color: "#000000"
        opacity: PathView.isCurrentItem ? 0.65 : 0.45
    }
    // Gradient ring frame around the centered card.
    Rectangle {
        anchors.fill: parent
        anchors.margins: -3
        radius: 29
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
        radius: 26
        color: "#101014"
        border.width: PathView.isCurrentItem ? 0 : 1
        border.color: "#1fffffff"
        // Empty group placeholder card.
        Column {
            anchors.centerIn: parent
            spacing: 10
            visible: isEmpty
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "Empty"
                color: "#ffffff"
                opacity: 0.75
                font.pixelSize: 30
                font.weight: Font.Bold
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "No files in " + cardRoot.emptyGroupName
                color: "#ffffff"
                opacity: 0.4
                font.pixelSize: 15
            }
        }
        // Video card without a thumbnail: icon + filename placeholder.
        Column {
            anchors.centerIn: parent
            anchors.margins: 20
            spacing: 12
            visible: !isEmpty && kind === "video" && previewPath === ""
            width: parent.width - 60
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "▶"
                color: "#ffffff"
                opacity: 0.9
                font.pixelSize: 64
                font.weight: Font.Bold
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                width: parent.width
                text: filePath === "" ? "" : WallUtils.nameNoExt(filePath)
                color: "#f4f4f6"
                font.pixelSize: 18
                font.weight: Font.DemiBold
                elide: Text.ElideRight
                maximumLineCount: 1
                horizontalAlignment: Text.AlignHCenter
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "VIDEO"
                color: "#ffffff"
                opacity: 0.4
                font.pixelSize: 12
                font.weight: Font.Medium
            }
        }
        Image {
            anchors.fill: parent
            anchors.margins: 6
            source: isEmpty ? "" : (kind === "video" ? (previewPath !== "" ? "file://" + previewPath : "") : "file://" + filePath)
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: true
            smooth: true
            visible: !isEmpty && (kind !== "video" || previewPath !== "")
        }
        // Video preview overlay: play badge + VIDEO chip over the first frame.
        Item {
            anchors.fill: parent
            visible: !isEmpty && kind === "video" && previewPath !== ""
            Rectangle {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.leftMargin: 6
                anchors.rightMargin: 6
                anchors.bottomMargin: 6
                height: 72
                radius: 18
                gradient: Gradient {
                    GradientStop {
                        position: 0.0
                        color: "#00000000"
                    }
                    GradientStop {
                        position: 1.0
                        color: "#b3000000"
                    }
                }
            }
            Rectangle {
                anchors.centerIn: parent
                width: 64
                height: 64
                radius: 32
                color: "#80000000"
                border.width: 2
                border.color: "#d9ffffff"
                Text {
                    anchors.centerIn: parent
                    anchors.horizontalCenterOffset: 2
                    text: "▶"
                    color: "#ffffff"
                    font.pixelSize: 26
                    font.weight: Font.Bold
                }
            }
            Rectangle {
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.rightMargin: 16
                anchors.bottomMargin: 16
                width: videoChipText.implicitWidth + 20
                height: 26
                radius: 13
                color: "#80000000"
                border.width: 1
                border.color: "#66ffffff"
                Text {
                    id: videoChipText
                    anchors.centerIn: parent
                    text: "▶ VIDEO"
                    color: "#ffffff"
                    font.pixelSize: 11
                    font.weight: Font.Bold
                }
            }
        }
        // Glass shine across the top.
        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.leftMargin: 6
            anchors.rightMargin: 6
            anchors.topMargin: 6
            height: Math.round(parent.height * 0.34)
            radius: 18
            opacity: PathView.isCurrentItem ? 0.9 : 0.5
            gradient: Gradient {
                GradientStop {
                    position: 0.0
                    color: "#1effffff"
                }
                GradientStop {
                    position: 1.0
                    color: "#00ffffff"
                }
            }
        }
        MouseArea {
            anchors.fill: parent
            onClicked: {
                if (!isEmpty)
                    cardRoot.cardClicked(index);
            }
            onDoubleClicked: cardRoot.cardDoubleClicked(index)
        }
    }
    // Mirror reflection under the centered card (stills + video previews).
    Item {
        visible: PathView.isCurrentItem && !isEmpty && (kind !== "video" || previewPath !== "")
        y: parent.height + 10
        width: parent.width
        height: Math.round(parent.height * 0.36)
        clip: true
        opacity: 0.5
        Image {
            id: reflImg
            anchors.fill: parent
            source: kind === "video" ? "file://" + previewPath : "file://" + filePath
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
                    color: "#5908080c"
                }
                GradientStop {
                    position: 1.0
                    color: "#ff08080c"
                }
            }
        }
    }
}
