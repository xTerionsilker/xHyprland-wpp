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

    // Часы анимации появления: 0 → растёт по 0.016 каждые 16мс
    property real enterClock: 0
    Timer {
        id: enterTimer
        interval: 16
        repeat: true
        onTriggered: {
            enterClock += 0.016;
            if (enterClock > 1.6)
                enterTimer.stop();
        }
    }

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
        text: "← →  листать   •   R — рулетка   •   Enter — поставить   •   Esc — отмена"
        color: "#ffffff"
        opacity: 0.55
        font.pixelSize: 16
    }

    // Круглая кнопка рулетки справа снизу
    Rectangle {
        anchors.right: parent.right
        anchors.rightMargin: 36
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 24
        width: 54
        height: 54
        radius: 27
        color: "#1c1c20"
        border.width: 1
        border.color: "#5affffff"
        Text {
            anchors.centerIn: parent
            text: "R"
            color: "#ffffff"
            font.pixelSize: 22
            font.bold: true
        }
        MouseArea {
            anchors.fill: parent
            onClicked: startRoulette()
        }
    }

    // Рулетка: плавный разгон, 3 круга, плавное замедление на случайных.
    // Ничего не применяет — только доводит подсветку (Enter — поставить).
    property bool spinning: false
    property int spinTotal: 0
    property int spinDone: 0
    Timer {
        id: spinTimer
        repeat: true
        interval: 240
        onTriggered: {
            view.incrementCurrentIndex();
            spinDone++;
            if (spinDone >= spinTotal) {
                spinTimer.stop();
                spinning = false;
                if (smokeRoulette) {
                    console.log("ROULETTE landed=" + view.currentIndex + " steps=" + spinDone);
                    Qt.quit();
                }
                return;
            }
            var p = spinDone / spinTotal;
            var iv;
            if (p < 0.3)
                iv = 240 + (50 - 240) * (p / 0.3); // разгон
            else if (p < 0.7)
                iv = 50; // крейсерская
            else
                iv = 50 + (320 - 50) * ((p - 0.7) / 0.3); // торможение
            spinTimer.interval = Math.round(iv);
        }
    }

    function startRoulette() {
        if (spinning || wallModel.count < 2)
            return;
        var n = wallModel.count;
        spinTotal = 3 * n + Math.floor(Math.random() * n);
        spinDone = 0;
        spinning = true;
        spinTimer.interval = 240;
        spinTimer.start();
    }

    function stopSpin() {
        if (spinning) {
            spinTimer.stop();
            spinning = false;
        }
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
        highlightMoveDuration: 180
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

        Keys.onLeftPressed: {
            stopSpin();
            decrementCurrentIndex();
        }
        Keys.onRightPressed: {
            stopSpin();
            incrementCurrentIndex();
        }
        Keys.onReturnPressed: {
            stopSpin();
            confirm(view.currentIndex);
        }
        Keys.onEnterPressed: {
            stopSpin();
            confirm(view.currentIndex);
        }
        Keys.onEscapePressed: {
            stopSpin();
            console.log("CANCEL");
            Qt.quit();
        }
        Keys.onPressed: {
            if (event.key === Qt.Key_R)
                startRoulette();
        }
    }

    Component {
        id: cardDelegate
        Item {
            id: card
            width: root.cardW
            height: root.cardH
            // Появление: центр первым, пары ±k одновременно (задержка по удалению от текущего)
            property real enterP: Math.max(0, Math.min(1, (enterClock - Math.abs(index - view.currentIndex) * 0.12) / 0.4))
            property real enterE: 1 - Math.pow(1 - enterP, 3)
            scale: PathView.cardScale * (0.5 + 0.5 * enterE)
            opacity: PathView.cardOpacity * enterE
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
    property bool smokeRoulette: false
    Timer {
        id: selectTimer
        interval: 500
        repeat: false
        onTriggered: confirm(selectIndex)
    }

    Component.onCompleted: {
        requestActivate();
        enterTimer.start();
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
        smokeRoulette = args.indexOf("--smoke-roulette") !== -1;
        if (smokeRoulette)
            startRoulette();
    }
}
