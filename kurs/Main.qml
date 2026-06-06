import QtQuick
import QtQuick.Window
import QtQuick.Controls
import QtLocation
import QtPositioning

Window {
    id: window
    visible: true
    width: 360
    height: 640
    title: qsTr("Навігація OSM")

    property int appState: 0
    property string shortAddressA: ""
    property string shortAddressB: ""
    property string addressA: "Не визначено"
    property string addressB: "Не визначено"
    property string routeDistance: "0.0 км"

    Plugin { id: mapPlugin; name: "osm" }

    function clearAll() {
        markerA.visible = false
        markerB.visible = false
        routeLine.visible = false
        inputA.text = ""
        inputB.text = ""
        window.shortAddressA = ""
        window.shortAddressB = ""
        window.addressA = "Не визначено"
        window.addressB = "Не визначено"
        window.routeDistance = "0.0 км"
        window.appState = 0
    }

    Connections {
        target: routeBackend

        function onLocationFound(lat, lon, fullAddress, shortAddress, isPointA, displayName) {
            var coord = QtPositioning.coordinate(lat, lon)
            if (isPointA) {
                markerA.coordinate = coord
                markerA.visible = true
                window.shortAddressA = shortAddress
                window.addressA = fullAddress
                inputA.text = displayName.split(',')[0]
                map.center = coord
                map.zoomLevel = 16
                if (window.appState === 0 || window.appState === 4) window.appState = 1
            } else {
                markerB.coordinate = coord
                markerB.visible = true
                window.shortAddressB = shortAddress
                window.addressB = fullAddress
                inputB.text = displayName.split(',')[0]
                map.center = coord
                map.zoomLevel = 16
                window.appState = 3
            }
            if (routeLine.visible) routeLine.visible = false
        }

        function onAddressFromCoordsFound(fullAddress, shortAddress, isPointA) {
            if (isPointA) {
                window.shortAddressA = shortAddress
                window.addressA = fullAddress
                inputA.text = shortAddress ? shortAddress.split(',')[1] || "Точка А" : "Точка А"
            } else {
                window.shortAddressB = shortAddress
                window.addressB = fullAddress
                inputB.text = shortAddress ? shortAddress.split(',')[1] || "Точка Б" : "Точка Б"
            }
        }

        function onRouteFetched(pathPoints, distance) {
            routeLine.path = pathPoints
            routeLine.visible = true
            window.routeDistance = distance
            window.appState = 4
            map.fitViewportToMapItems()
            map.zoomLevel = Math.max(map.minimumZoomLevel, map.zoomLevel - 0.6)
        }
    }

    Map {
        id: map
        anchors.fill: parent
        plugin: mapPlugin
        center: QtPositioning.coordinate(50.0051, 36.2312)
        zoomLevel: 13

        TapHandler {
            onTapped: {
                var geoCoord = map.toCoordinate(point.position)
                if (window.appState === 0 || window.appState === 1) {
                    markerA.coordinate = geoCoord
                    markerA.visible = true
                    routeBackend.getAddressFromCoords(geoCoord.latitude, geoCoord.longitude, true)
                    window.appState = 1
                } else if (window.appState === 2 || window.appState === 3) {
                    markerB.coordinate = geoCoord
                    markerB.visible = true
                    routeBackend.getAddressFromCoords(geoCoord.latitude, geoCoord.longitude, false)
                    window.appState = 3
                }
                if (routeLine.visible) routeLine.visible = false
            }
        }

        DragHandler {
            target: null
            onCentroidChanged: if (active) map.pan(-centroid.velocity.x * 0.04, -centroid.velocity.y * 0.04)
        }

        WheelHandler {
            onWheel: (wheel) => map.zoomLevel = wheel.angleDelta.y > 0 ? Math.min(map.maximumZoomLevel, map.zoomLevel + 0.5) : Math.max(map.minimumZoomLevel, map.zoomLevel - 0.5)
        }

        MapQuickItem {
            id: markerA
            visible: false
            anchorPoint.x: 60
            anchorPoint.y: 60
            sourceItem: Item {
                width: 120
                height: 60
                Rectangle {
                    width: 110
                    height: 26
                    color: "#ffffff"
                    radius: 6
                    anchors.horizontalCenter: parent.horizontalCenter
                    border.color: "#ff3b30"
                    visible: window.shortAddressA !== ""
                    Text { text: window.shortAddressA; font.pixelSize: 9; font.bold: true; anchors.centerIn: parent; width: parent.width - 8; elide: Text.ElideRight; horizontalAlignment: Text.AlignHCenter }
                }
                Rectangle {
                    width: 20
                    height: 20
                    color: "#ff3b30"
                    radius: 10
                    border.color: "#ffffff"
                    border.width: 2
                    anchors.bottom: parent.bottom
                    anchors.horizontalCenter: parent.horizontalCenter
                    Text { text: "A"; color: "white"; anchors.centerIn: parent; font.bold: true; font.pixelSize: 10 }
                }
            }
        }

        MapQuickItem {
            id: markerB
            visible: false
            anchorPoint.x: 60
            anchorPoint.y: 60
            sourceItem: Item {
                width: 120
                height: 60
                Rectangle {
                    width: 110
                    height: 26
                    color: "#ffffff"
                    radius: 6
                    anchors.horizontalCenter: parent.horizontalCenter
                    border.color: "#007aff"
                    visible: window.shortAddressB !== ""
                    Text { text: window.shortAddressB; font.pixelSize: 9; font.bold: true; anchors.centerIn: parent; width: parent.width - 8; elide: Text.ElideRight; horizontalAlignment: Text.AlignHCenter }
                }
                Rectangle {
                    width: 20
                    height: 20
                    color: "#007aff"
                    radius: 10
                    border.color: "#ffffff"
                    border.width: 2
                    anchors.bottom: parent.bottom
                    anchors.horizontalCenter: parent.horizontalCenter
                    Text { text: "B"; color: "white"; anchors.centerIn: parent; font.bold: true; font.pixelSize: 10 }
                }
            }
        }

        MapPolyline { id: routeLine; visible: false; line.color: "#007aff"; line.width: 6; path: [] }
    }

    Rectangle {
        id: topPanel
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        height: topColumn.height + 20
        color: "#ffffff"
        opacity: 0.96
        border.color: "#e0e0e0"
        border.width: 1

        Column {
            id: topColumn
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.margins: 10
            spacing: 8

            Row {
                width: parent.width
                spacing: 5
                Text { text: "Керування"; font.bold: true; font.pixelSize: 13; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 205 }

                Button {
                    text: "Історія (C++)"
                    width: 100
                    height: 24
                    contentItem: Text { text: parent.text; font.pixelSize: 11; color: "#007aff"; font.bold: true; horizontalAlignment: Text.AlignHCenter }
                    background: Rectangle { color: "#e6f0ff"; border.color: "#007aff"; radius: 4 }
                    onClicked: historyPopup.open()
                }

                Button {
                    text: "Очистити все"
                    width: 100
                    height: 24
                    contentItem: Text { text: parent.text; font.pixelSize: 11; color: "#666666"; horizontalAlignment: Text.AlignHCenter }
                    background: Rectangle { color: "#f5f5f5"; border.color: "#cccccc"; radius: 4 }
                    onClicked: window.clearAll()
                }
            }

            Row {
                width: parent.width
                spacing: 5

                TextField {
                    id: inputA
                    width: parent.width - 165
                    placeholderText: "Пошук Точки А..."
                    selectByMouse: true
                    background: Rectangle { border.color: "#ff3b30"; radius: 4 }
                    onAccepted: routeBackend.searchLocation(inputA.text, true)
                }

                Button {
                    text: "Знайти"
                    width: 55
                    background: Rectangle { color: "transparent"; border.color: "#ff3b30"; radius: 4 }
                    onClicked: routeBackend.searchLocation(inputA.text, true)
                }

                Button {
                    text: "Змінити"
                    width: 60
                    visible: window.appState >= 1
                    contentItem: Text { text: parent.text; font.pixelSize: 10; color: "#ff3b30"; horizontalAlignment: Text.AlignHCenter }
                    background: Rectangle { color: "#fff0f0"; border.color: "#ff3b30"; radius: 4 }
                    onClicked: {
                        routeLine.visible = false
                        window.appState = 0
                    }
                }

                Button {
                    text: "✕"
                    width: 30
                    visible: markerA.visible
                    contentItem: Text { text: parent.text; font.bold: true; color: "white"; horizontalAlignment: Text.AlignHCenter }
                    background: Rectangle { color: "#ff3b30"; radius: 4 }
                    onClicked: {
                        markerA.visible = false
                        window.shortAddressA = ""
                        window.addressA = "Не визначено"
                        inputA.text = ""
                        routeLine.visible = false
                        window.appState = (markerB.visible ? 2 : 0)
                    }
                }
            }

            Button {
                text: "+ Додати точку Б"
                width: parent.width
                visible: window.appState === 1
                background: Rectangle { color: "transparent"; border.color: "#007aff"; radius: 4 }
                onClicked: window.appState = 2
            }

            Row {
                width: parent.width
                spacing: 5
                visible: window.appState >= 2

                TextField {
                    id: inputB
                    width: parent.width - 165
                    placeholderText: "Пошук Точки Б..."
                    selectByMouse: true
                    background: Rectangle { border.color: "#007aff"; radius: 4 }
                    onAccepted: routeBackend.searchLocation(inputB.text, false)
                }

                Button {
                    text: "Знайти"
                    width: 55
                    background: Rectangle { color: "transparent"; border.color: "#007aff"; radius: 4 }
                    onClicked: routeBackend.searchLocation(inputB.text, false)
                }

                Button {
                    text: "Змінити"
                    width: 60
                    visible: window.appState >= 3
                    contentItem: Text { text: parent.text; font.pixelSize: 10; color: "#007aff"; horizontalAlignment: Text.AlignHCenter }
                    background: Rectangle { color: "#f0f5ff"; border.color: "#007aff"; radius: 4 }
                    onClicked: {
                        routeLine.visible = false
                        window.appState = 2
                    }
                }

                Button {
                    text: "✕"
                    width: 30
                    visible: markerB.visible
                    contentItem: Text { text: parent.text; font.bold: true; color: "white"; horizontalAlignment: Text.AlignHCenter }
                    background: Rectangle { color: "#ff3b30"; radius: 4 }
                    onClicked: {
                        markerB.visible = false
                        window.shortAddressB = ""
                        window.addressB = "Не визначено"
                        inputB.text = ""
                        routeLine.visible = false
                        window.appState = (markerA.visible ? 1 : 0)
                    }
                }
            }

            Button {
                text: "Прокласти маршрут по дорогах"
                width: parent.width
                visible: window.appState === 3
                contentItem: Text { text: parent.text; color: "#ffffff"; font.bold: true; horizontalAlignment: Text.AlignHCenter }
                background: Rectangle { color: "#007aff"; radius: 4 }
                onClicked: routeBackend.fetchRoute(markerA.coordinate.latitude, markerA.coordinate.longitude, markerB.coordinate.latitude, markerB.coordinate.longitude)
            }
        }
    }

    Rectangle {
        id: infoPanel
        anchors.right: parent.right
        anchors.top: topPanel.bottom
        anchors.bottom: parent.bottom
        anchors.topMargin: 10
        anchors.bottomMargin: 80
        width: window.appState === 4 ? 160 : 0
        color: "#ffffff"
        border.color: "#e0e0e0"
        border.width: 1
        layer.enabled: true
        radius: 5
        visible: width > 0

        Behavior on width {
            NumberAnimation { duration: 250; easing.type: Easing.InOutQuad }
        }

        Flickable {
            anchors.fill: parent
            anchors.margins: 10
            contentHeight: sideColumn.height
            clip: true

            Column {
                id: sideColumn
                width: parent.width
                spacing: 10

                Text { text: "Маршрут"; font.bold: true; font.pixelSize: 14; color: "#111111" }
                Text { text: window.routeDistance; font.bold: true; font.pixelSize: 20; color: "#000000" }

                Rectangle { width: parent.width; height: 1; color: "#eeeeee" }

                Column {
                    width: parent.width
                    spacing: 3
                    Row {
                        spacing: 4
                        Rectangle { width: 8; height: 8; color: "#ff3b30"; radius: 4; anchors.verticalCenter: parent.verticalCenter }
                        Text { text: "Звідки:"; font.bold: true; font.pixelSize: 11; color: "#333333" }
                    }
                    Text { text: window.addressA; font.pixelSize: 10; color: "#555555"; width: parent.width; wrapMode: Text.Wrap }
                }

                Rectangle { width: parent.width; height: 1; color: "#eeeeee" }

                Column {
                    width: parent.width
                    spacing: 3
                    Row {
                        spacing: 4
                        Rectangle { width: 8; height: 8; color: "#007aff"; radius: 4; anchors.verticalCenter: parent.verticalCenter }
                        Text { text: "Куди:"; font.bold: true; font.pixelSize: 11; color: "#333333" }
                    }
                    Text { text: window.addressB; font.pixelSize: 10; color: "#555555"; width: parent.width; wrapMode: Text.Wrap }
                }

                Button {
                    text: "Сховати інфо"
                    width: parent.width
                    height: 26
                    contentItem: Text { text: parent.text; font.pixelSize: 10; color: "#666666"; horizontalAlignment: Text.AlignHCenter }
                    background: Rectangle { color: "#f9f9f9"; border.color: "#dddddd"; radius: 4 }
                    onClicked: window.appState = 3
                }
            }
        }
    }

    Column {
        anchors.right: infoPanel.left
        anchors.bottom: parent.bottom
        anchors.margins: 15
        spacing: 10

        Button {
            text: "+"
            width: 34
            height: 34
            background: Rectangle { color: "#ffffff"; border.color: "#aaaaaa"; radius: 17 }
            onClicked: map.zoomLevel = Math.min(map.maximumZoomLevel, map.zoomLevel + 1)
        }

        Button {
            text: "-"
            width: 34
            height: 34
            background: Rectangle { color: "#ffffff"; border.color: "#aaaaaa"; radius: 17 }
            onClicked: map.zoomLevel = Math.max(map.minimumZoomLevel, map.zoomLevel - 1)
        }
    }

    Popup {
        id: historyPopup
        anchors.centerIn: parent
        width: 300
        height: 150
        modal: true
        focus: true
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
        background: Rectangle { color: "#ffffff"; radius: 8; border.color: "#007aff"; border.width: 2 }

        Column {
            anchors.fill: parent
            anchors.margins: 15
            spacing: 12

            Text { text: "Останній збережений маршрут (C++ БД)"; font.bold: true; font.pixelSize: 13; color: "#007aff"; anchors.horizontalCenter: parent.horizontalCenter }
            Text { text: routeBackend.lastSavedRoute; font.pixelSize: 12; color: "#333333"; width: parent.width; wrapMode: Text.Wrap; horizontalAlignment: Text.AlignHCenter; anchors.horizontalCenter: parent.horizontalCenter }

            Button {
                text: "Закрити"
                width: 100
                height: 30
                anchors.horizontalCenter: parent.horizontalCenter
                contentItem: Text { text: parent.text; color: "#ffffff"; font.bold: true; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
                background: Rectangle { color: "#007aff"; radius: 4 }
                onClicked: historyPopup.close()
            }
        }
    }
}