import QtQuick
import "carousel-data.js" as WallData

// xHyprland-wpp — анимированная карусель обоев (монохром).
// Запуск: qml carousel.qml [-- --smoke]
// Данные: carousel-data.js рядом (генерирует wallmenu.sh): var files = [...]
// Выбор: печать "SELECT:<путь>" в stdout и выход. Отмена: "CANCEL" или пусто.
// Smoke-тест без дисплея: QT_QPA_PLATFORM=offscreen qml carousel.qml -- --smoke

Window {
    id: root
    visible: true
    visibility: Window.FullScreen
    flags: Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint
    color: "#00000000"
    title: "wallswitcher"

    property int cardW: 440
    property int cardH: 270

    ListModel {
        id: wallModel
    }

    // Затемнение фона, клик мимо карточек — отмена
    Rectangle {
        anchors.fill: parent
        color: "#000000"
        opacity: 0.62
    }
    MouseArea {
        anchors.fill: parent
        onClicked: {
            console.log("CANCEL");
            Qt.quit();
        }
    }

    // Счётчик сверху
    Text {
        anchors.top: parent.top
        anchors.topMargin: 36
        anchors.horizontalCenter: parent.horizontalCenter
        text: (view.currentIndex + 1) + " / " + view.count
        color: "#ffffff"
        opacity: 0.85
        font.pixelSize: 22
    }

    // Подсказка снизу
    Text {
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 30
        anchors.horizontalCenter: parent.horizontalCenter
        text: "← →  листать   •   Enter — поставить   •   Esc — отмена"
        color: "#ffffff"
        opacity: 0.55
        font.pixelSize: 16
    }

    PathView {
        id: view
        anchors.fill: parent
        focus: true
        model: wallModel
        delegate: cardDelegate
        pathItemCount: 7
        preferredHighlightBegin: 0.5
        preferredHighlightEnd: 0.5
        highlightRangeMode: PathView.StrictlyEnforceRange
        highlightMoveDuration: 320
        cacheItemCount: 4
        maximumFlickVelocity: 2000
        path: Path {
            startX: -root.cardW / 2
            startY: root.height / 2
            PathAttribute {
                name: "cardScale"
                value: 0.5
            }
            PathAttribute {
                name: "cardOpacity"
                value: 0.3
            }
            PathLine {
                x: root.width / 2
                y: root.height / 2
            }
            PathAttribute {
                name: "cardScale"
                value: 1.0
            }
            PathAttribute {
                name: "cardOpacity"
                value: 1.0
            }
            PathLine {
                x: root.width + root.cardW / 2
                y: root.height / 2
            }
            PathAttribute {
                name: "cardScale"
                value: 0.5
            }
            PathAttribute {
                name: "cardOpacity"
                value: 0.3
            }
        }

        Keys.onLeftPressed: decrementCurrentIndex()
        Keys.onRightPressed: incrementCurrentIndex()
        Keys.onReturnPressed: confirm(view.currentIndex)
        Keys.onEnterPressed: confirm(view.currentIndex)
        Keys.onEscapePressed: {
            console.log("CANCEL");
            Qt.quit();
        }
    }

    Component {
        id: cardDelegate
        Item {
            id: card
            width: root.cardW
            height: root.cardH
            scale: PathView.cardScale
            opacity: PathView.cardOpacity
            visible: PathView.onPath
            z: PathView.isCurrentItem ? 5 : 0
            Rectangle {
                anchors.fill: parent
                radius: 20
                color: "#161618"
                border.width: PathView.isCurrentItem ? 3 : 1
                border.color: PathView.isCurrentItem ? "#ffffff" : "#3dffffff"
                Image {
                    anchors.fill: parent
                    anchors.margins: 7
                    source: "file://" + filePath
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    cache: true
                    smooth: true
                }
                MouseArea {
                    anchors.fill: parent
                    onClicked: view.currentIndex = index
                    onDoubleClicked: confirm(index)
                }
            }
        }
    }

    function confirm(idx) {
        if (idx < 0 || idx >= wallModel.count)
            return;
        console.log("SELECT:" + wallModel.get(idx).filePath);
        Qt.quit();
    }

    Timer {
        id: smokeTimer
        interval: 1500
        repeat: false
        onTriggered: Qt.quit()
    }

    property int selectIndex: -1
    Timer {
        id: selectTimer
        interval: 500
        repeat: false
        onTriggered: confirm(selectIndex)
    }

    Component.onCompleted: {
        requestActivate();
        var files = WallData.files;
        for (var i = 0; i < files.length; ++i)
            wallModel.append({
                "filePath": files[i]
            });
        var args = Qt.application.arguments;
        if (args.indexOf("--smoke") !== -1) {
            console.log("SMOKE files=" + wallModel.count);
            smokeTimer.start();
        }
        var selPos = args.indexOf("--smoke-select");
        if (selPos !== -1 && selPos + 1 < args.length) {
            selectIndex = parseInt(args[selPos + 1], 10);
            selectTimer.start();
        }
    }
}
