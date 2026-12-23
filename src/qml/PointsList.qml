import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Dialogs
import "geom.js" as G
import "functions.js" as F

Item {
    id: tableView

    property variant points
    property variant tracks
    signal newPoints(variant p);
    signal newPolygon(variant p);
    signal pointSelected(int pid);
    signal snapToSth(int pid);
    property int pointPidSelectedFromMap
    property variant newPointPosition;
    property real mapCenterLat: 49
    property real mapCenterLon: 16
    property bool enableSnap: false;
    property variant lateSelect;

    property int currentRow: listView.currentIndex

    QtObject {
        id: selectionData
        property var items: []
        property int count: items.length
        function clear() { items = []; itemsChanged(); }
        function select(idx) { 
            var newItems = items.slice();
            if (newItems.indexOf(idx) === -1) { 
                newItems.push(idx); 
                items = newItems; 
            } 
        }
        function deselect(start, end) { 
            var newItems = [];
            for (var i = 0; i < items.length; i++) {
                if (items[i] < start || items[i] > end) {
                    newItems.push(items[i]);
                }
            }
            items = newItems;
        }
        function forEach(cb) { items.slice().sort(function(a, b) { return a - b; }).forEach(cb); }
        function contains(idx) { return items.indexOf(idx) !== -1; }
        signal selectionChanged()
        onItemsChanged: selectionChanged()
    }
    property alias selection: selectionData

    onPointPidSelectedFromMapChanged: {
        for (var i = 0; i < pModel.count; i++) {
            var item = pModel.get(i);
            if (item.pid === pointPidSelectedFromMap) {
                selection.clear();
                selection.select(i);
                listView.currentIndex = i;
                listView.positionViewAtIndex(i, ListView.Contain);
            }
        }
    }

    onNewPointPositionChanged: {
        if (newPointPosition === undefined) {
            return;
        }
        var pid = newPointPosition.pid
        if (pid === undefined) {
            return;
        }

        for (var i = 0; i < pModel.count; i++) {
            var item = pModel.get(i);
            if (item.pid === pid) {
                // one change, so the whole document is rebuilt once and not for lat and again for lon
                pModel.set(i, {"lat": newPointPosition.lat, "lon": newPointPosition.lon})
                listView.currentIndex = i;
                return;
            }
        }
    }

    Component.onCompleted: {
        selection.selectionChanged.connect(pointlistSelectionChanged);
    }

    function pointlistSelectionChanged() {
        if (selection.items.length === 1) { // selection.count is not updated yet here
            selection.forEach( function(rowIndex) {
                pointSelected(pModel.get(rowIndex).pid);
            });
        }
    }

    // a hidden tab does not rebuild its table on every edit, it does it when it is shown again
    property bool pointsChangedWhileHidden: false
    onVisibleChanged: {
        if (visible && pointsChangedWhileHidden) {
            pointsChangedWhileHidden = false;
            tableView.pointsChanged();
        }
    }

    onPointsChanged: {
        if (!visible) {
            pointsChangedWhileHidden = true;
            return;
        }
        if (points !== undefined) {
            pModel.clear()
            for (var i = 0; i < points.length; i++) {
                var p = points[i];
                pModel.append({
                                  "pid": p.pid,
                                  "name": p.name,
                                  "lat": parseFloat(p.lat),
                                  "lon": parseFloat(p.lon)
                              })
            }
        }
    }

    function startReverseGeocoding(row) {
        var item = pModel.get(row);

        var url = "https://nominatim.openstreetmap.org/reverse?lat="+item.lat+"&lon="+item.lon+"&format=json";
        console.log(url)
        var http = new XMLHttpRequest()
        http.open("GET", url, true);
        http.onreadystatechange = function() {
            if (http.readyState === XMLHttpRequest.DONE) {
                if (http.readyState === XMLHttpRequest.DONE) {
                    try {
                        var response = JSON.parse(http.responseText)

                        var name = (response.address !== undefined) ? F.placeName(response.address) : undefined;
                        if (name === undefined) {
                            console.warn("no place name in \"" + http.responseText + "\"")
                            return;
                        }
                        pModel.setProperty(row, "name", name);
                        selection.deselect(0, pModel.count-1);
                        selection.select(row)
                        listView.currentIndex = row;

                        pointSelected(pModel.get(row).pid);
                    } catch (e) {
                        console.error(e + " \"" + http.responseText + "\"")
                    }

                }
            }
        }
        http.send()
    }

    MouseArea {
        acceptedButtons: Qt.RightButton
        anchors.fill: parent
        propagateComposedEvents: true
        onClicked: (mouse) => {
            var position = mapToItem(listView.contentItem, mouse.x, mouse.y);
            var row = listView.indexAt(position.x, position.y);
            if (row !== -1 && !selection.contains(row)) {
                selection.clear();
                selection.select(row);
                listView.currentIndex = row;
            }
            contextMenu.popup();
        }
    }

    function addPointToList(name = 'point', lat, lon) {
        var maxId = 0;
        for (var i = 0; i < pModel.count; i++) {
            var item = pModel.get(i);
            maxId = Math.max(item.pid, maxId);
        }

        var item = {
            "pid": (maxId+1),
            "name": name,
            "lat": lat,
            "lon": lon
        }

        pModel.append(item)
    }

    function removeSelectedPoints() {
        var usedPoints = [];
        selection.forEach(function(rowIndex) {
            var item = pModel.get(rowIndex);
            var categories = (tracks !== undefined) ? F.categoriesUsingPoint(item.pid, tracks) : [];
            if (categories.length > 0) {
                usedPoints.push(item.name + ": " + categories.join(", "));
            }
        })
        if (usedPoints.length > 0) {
            usedPointsDialog.informativeText = usedPoints.join("\n");
            usedPointsDialog.open();
            return;
        }

        var removedCount = 0;
        var sortedItems = selection.items.slice().sort(function(a, b){return a - b});
        sortedItems.forEach(function(rowIndex) {
            var removeIndex = rowIndex - removedCount;
            pModel.remove(removeIndex, 1);
            removedCount++
        })
        selection.clear();

        pModel.pointsChanged();
    }

    MessageDialog {
        id: usedPointsDialog
        objectName: "usedPointsDialog"
        //% "Points are used in tracks"
        title: qsTrId("points-list-used-title")
        //% "Remove the points from the tracks of these categories first."
        text: qsTrId("points-list-used-text")
        buttons: MessageDialog.Ok
    }

    Menu {
        id: contextMenu;

        Action {
            //% "Add point"
            text: qsTrId("points-list-add-point")
            onTriggered: {
                var name = qsTrId("points-list-default-name");

                addPointToList(name, mapCenterLat, mapCenterLon)
                var current = pModel.count-1;
                pModel.pointsChanged()
                
                selection.clear();
                selection.select(current);
                listView.currentIndex = current;
            }
        }
        MenuItem {
            //% "Add circle"
            text: qsTrId("points-list-add-circle")
            visible: (tableView.currentRow !== -1)
            height: visible ? implicitHeight : 0
            onTriggered: circleParamDialog.show();
        }

        MenuItem {
            //% "Add points (in line)"
            text: qsTrId("points-list-add-line")
            visible: (tableView.currentRow !== -1)
            height: visible ? implicitHeight : 0
            onTriggered: lineParamDialog.show();
        }

        Action {
            //% "Remove points"
            text: qsTrId("points-list-remove-points")
            enabled: (tableView.currentRow !== -1)
            onTriggered: removeSelectedPoints()
        }

        MenuItem {
            //% "Snap to.."
            text: qsTrId("points-list-snap-to")
            enabled: (selection.count === 1)
            visible: enableSnap
            height: visible ? implicitHeight : 0
            onTriggered: {
                selection.forEach(function(rowIndex) {
                    var item = pModel.get(rowIndex)
                    snapToSth(item.pid)
                    console.log("Snap to: (" +item.pid + ") " + item.name)
                })
            }
        }

        MenuItem {
            //% "Transform to polygon"
            text: qsTrId("points-list-transform-to-polygon")
            visible: (selection.count > 1)
            height: visible ? implicitHeight : 0

            onTriggered: {
                var newPointsArr = []
                selection.forEach(function(rowIndex) {
                    var item = pModel.get(rowIndex)
                    newPointsArr.push({"lat": item.lat, "lon": item.lon})
                })
                var newPolyData = {
                    "cid": -1,
                    "name": qsTrId("polygon-list-default-name"),
                    "color": "FF0000",
                    "points": newPointsArr,
                    "closed": false,
                }
                newPolygon(newPolyData)
            }
        }

        MenuItem {
            //% "Retrieve local name"
            text: qsTrId("points-list-reverse-geocoding")
            visible: (selection.count > 0) && (selection.count <= 3)
            height: visible ? implicitHeight : 0
            onTriggered: {
                selection.forEach(function(rowIndex) {
                    tableView.startReverseGeocoding(rowIndex);
                })
            }
        }
    }

    ListModel {
        id: pModel;
        onDataChanged: {
            pointsChanged();
        }

        function pointsChanged() {
            var new_arr = [];
            for (var i = 0; i < count; i++) {
                var p = get(i);
                new_arr.push({
                                 "pid": p.pid,
                                 "name": p.name,
                                 "lat": parseFloat(p.lat),
                                 "lon": parseFloat(p.lon),

                             })
            }
            newPoints(new_arr);
        }
    }

    ListView {
        id: listView
        objectName: "pointsListView"
        anchors.fill: parent
        model: pModel
        clip: true
        contentWidth: Math.max(width, 570)
        flickableDirection: Flickable.AutoFlickDirection
        headerPositioning: ListView.OverlayHeader
        ScrollBar.horizontal: ScrollBar {
            policy: listView.contentWidth > listView.width ? ScrollBar.AlwaysOn : ScrollBar.AlwaysOff
        }
        ScrollBar.vertical: ScrollBar {}

        header: Rectangle {
            z: 2
            width: listView.contentWidth
            height: 30
            color: "#eee"
            RowLayout {
                anchors.fill: parent
                Text { text: qsTrId("points-list-id"); Layout.preferredWidth: 50 }
                Text { text: qsTrId("points-list-name"); Layout.preferredWidth: 200 }
                Text { text: qsTrId("points-list-lat"); Layout.preferredWidth: 150 }
                Text { text: qsTrId("points-list-lon"); Layout.fillWidth: true }
            }
        }

        // Up and Down select the previous or the next row, as a click without Shift or Ctrl
        function selectRowByKey(row) {
            if (row < 0 || row >= count) {
                return;
            }
            selection.clear();
            selection.select(row);
            currentIndex = row;
            positionViewAtIndex(row, ListView.Contain);
        }
        Keys.onUpPressed: selectRowByKey(currentIndex - 1)
        Keys.onDownPressed: selectRowByKey(currentIndex + 1)

        onCountChanged: {
            if (lateSelect !== undefined) {
                selection.clear();
                selection.select(lateSelect)
                listView.currentIndex = lateSelect;
                lateSelect = undefined;
            }
        }

        delegate: Rectangle {
            width: listView.contentWidth
            height: 30
            color: selection.contains(index) ? "#0077cc" : (index % 2 == 0 ? "#fff" : "#f5f5f5")
            
            MouseArea {
                anchors.fill: parent
                onClicked: (mouse) => {
                    listView.forceActiveFocus();
                    if (mouse.modifiers & Qt.ShiftModifier) {
                        // range from the current row, both ends included
                        var range = [];
                        var first = Math.min(listView.currentIndex, index);
                        var last = Math.max(listView.currentIndex, index);
                        for (var i = first; i <= last; i++) {
                            range.push(i);
                        }
                        selection.items = range;
                    } else if (mouse.modifiers & Qt.ControlModifier) {
                        if (selection.contains(index)) {
                            var newItems = selection.items.filter(i => i !== index);
                            selection.items = newItems;
                        } else {
                            selection.select(index);
                        }
                    } else {
                        selection.clear();
                        selection.select(index);
                        listView.currentIndex = index;
                    }
                    pointSelected(model.pid);
                }
            }

            RowLayout {
                anchors.fill: parent
                PointsListEditableDelegate {
                    Layout.preferredWidth: 50
                    role: "pid"; value: model.pid; row: index
                    selected: selection.contains(index)
                    onChangeModel: (row, role, value) => { pModel.setProperty(row, role, value); }
                }
                PointsListEditableDelegate {
                    Layout.preferredWidth: 200
                    role: "name"; value: model.name; row: index
                    selected: selection.contains(index)
                    onChangeModel: (row, role, value) => { pModel.setProperty(row, role, value); }
                    onReverseGeocoding: (row) => { tableView.startReverseGeocoding(row); }
                }
                PointsListEditableDelegate {
                    Layout.preferredWidth: 150
                    role: "lat"; value: model.lat; row: index
                    selected: selection.contains(index)
                    onChangeModel: (row, role, value) => { pModel.setProperty(row, role, value); }
                }
                PointsListEditableDelegate {
                    Layout.fillWidth: true
                    role: "lon"; value: model.lon; row: index
                    selected: selection.contains(index)
                    onChangeModel: (row, role, value) => { pModel.setProperty(row, role, value); }
                }
            }
        }
    }

    CircleParamDialog {
        id: circleParamDialog
        onAccepted: {
            var selectedPoint = pModel.get(tableView.currentRow)
            var radius_num = parseFloat(radius)
            var points_num = parseFloat(points)
            console.log(radius_num + " " + points_num)

            var list = G.insertMidArcByAngle(selectedPoint.lat, selectedPoint.lon, 0, Math.PI*2, true, G.distToAngle(radius_num), (Math.PI*2)/(points_num+0.01));
            for (var i = 0; i < list.length; i++) {
                var name = selectedPoint.name + ": " + qsTrId("points-list-circle-point-name", i+1)
                var coord = list[i];
                addPointToList(name, coord[0], coord[1])
            }
            pModel.pointsChanged()
        }
    }

    LineParamDialog {
        id: lineParamDialog
        onAccepted: {
            var selectedPoint = pModel.get(tableView.currentRow)
            var distance_num = parseFloat(distance)
            var angle_num = parseFloat(angle)
            var points_num = parseFloat(points)
            var distance_sum = 0
            console.log("Add points for line: " + distance_num + " " + angle_num + " " + points_num)

            for (var i = 0; i < points_num; i++) {
                var name = selectedPoint.name + ": " + qsTrId("points-list-line-point-name", i+1)
                distance_sum = distance_sum + distance_num;
                var coord = G.getCoordByDistanceBearing(selectedPoint.lat, selectedPoint.lon, angle_num, distance_sum)
                addPointToList(name, coord.lat, coord.lon)
            }
            pModel.pointsChanged()
        }
    }
}
