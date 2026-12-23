import QtQuick
import QtTest

Item {
    width: 800
    height: 600

    PointsList {
        id: pointsList
        anchors.fill: parent
    }

    SignalSpy {
        id: pointSelectedSpy
        target: pointsList
        signalName: "pointSelected"
    }

    SignalSpy {
        id: newPointsSpy
        target: pointsList
        signalName: "newPoints"
    }

    TestCase {
        name: "PointsList"
        when: windowShown

        // MainWindow passes a point double-clicked on the map in pointPidSelectedFromMap.
        // The list must select its row and send pointSelected back, so that the map highlights the point.
        function test_selectFromMap() {
            pointsList.points = [{"pid": 1, "name": "TP1", "lat": 49.0, "lon": 16.0},
                                 {"pid": 7, "name": "TP7", "lat": 49.1, "lon": 16.2}];
            pointSelectedSpy.clear();
            pointsList.pointPidSelectedFromMap = 7;
            compare(pointsList.currentRow, 1);
            compare(pointSelectedSpy.count, 1);
            compare(pointSelectedSpy.signalArguments[0][0], 7);
        }

        // The row of the point is visible at once, the list does not scroll to it for seconds.
        function test_selectFromMapShowsRow() {
            var points = [];
            for (var i = 1; i <= 200; i++) {
                points.push({"pid": i, "name": "TP" + i, "lat": 49.0, "lon": 16.0});
            }
            pointsList.points = points;
            pointsList.pointPidSelectedFromMap = 200;
            var list = findChild(pointsList, "pointsListView");
            var y = list.currentItem.mapToItem(list, 0, 0).y;
            verify(y >= 0 && y + list.currentItem.height <= list.height, "row at " + y);
        }

        // The context menu works with the row under the mouse, a selection of more rows stays.
        function test_rightClickSelectsRow() {
            pointsList.points = [{"pid": 1, "name": "TP1", "lat": 49.0, "lon": 16.0},
                                 {"pid": 2, "name": "TP2", "lat": 49.1, "lon": 16.1},
                                 {"pid": 3, "name": "TP3", "lat": 49.2, "lon": 16.2}];
            var headerHeight = 30;
            var rowHeight = 30;
            pointsList.selection.clear();
            pointsList.selection.select(0);
            mouseClick(pointsList, 100, headerHeight + 1.5 * rowHeight, Qt.RightButton);
            compare(pointsList.selection.items, [1]);
            keyClick(Qt.Key_Escape);
            pointsList.selection.items = [1, 2];
            mouseClick(pointsList, 100, headerHeight + 1.5 * rowHeight, Qt.RightButton);
            compare(pointsList.selection.items, [1, 2]);
            keyClick(Qt.Key_Escape);
        }

        // After a click on a row, Up and Down select the previous or the next row and its point on the map.
        function test_arrowKeys() {
            pointsList.points = [{"pid": 1, "name": "TP1", "lat": 49.0, "lon": 16.0},
                                 {"pid": 2, "name": "TP2", "lat": 49.1, "lon": 16.1},
                                 {"pid": 3, "name": "TP3", "lat": 49.2, "lon": 16.2}];
            waitForRendering(pointsList);
            mouseClick(pointsList, 100, 45);
            compare(pointsList.currentRow, 0);
            pointSelectedSpy.clear();
            keyClick(Qt.Key_Down);
            compare(pointsList.currentRow, 1);
            compare(pointsList.selection.items, [1]);
            compare(pointSelectedSpy.signalArguments[pointSelectedSpy.count - 1][0], 2);
            keyClick(Qt.Key_Down);
            keyClick(Qt.Key_Down);
            compare(pointsList.currentRow, 2);
            keyClick(Qt.Key_Up);
            compare(pointsList.selection.items, [1]);
        }

        function test_pointMovedOnMapChangesPointsOnce() {
            pointsList.points = [
                {"pid": 1, "name": "TP1", "lat": 49.0, "lon": 16.0},
                {"pid": 2, "name": "TP2", "lat": 49.1, "lon": 16.1}
            ];
            newPointsSpy.clear();
            pointsList.newPointPosition = {"pid": 2, "lat": 49.5, "lon": 16.5};
            // every change rebuilds the whole document, so lat and lon must come in one change
            compare(newPointsSpy.count, 1);
            var points = newPointsSpy.signalArguments[0][0];
            compare(points[1].lat, 49.5);
            compare(points[1].lon, 16.5);
            compare(points[0].lat, 49.0);
        }
    }
}
