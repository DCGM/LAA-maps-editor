import QtQuick
import QtTest

Item {
    width: 800
    height: 600

    property var testTracks: [
        {"name": "A-RAL1", "conn": [{"pid": 1, "type": "line", "ptr": -1}, {"pid": 2, "type": "polyline", "ptr": 10}],
         "poly": []},
        {"name": "B-RAL2", "conn": [{"pid": 2, "type": "line", "ptr": -1}], "poly": [{"cid": 11, "score": 0}]}
    ]

    PointsList {
        id: pointsList
        anchors.fill: parent
    }

    PolygonList {
        id: polygonList
        anchors.fill: parent
    }

    SignalSpy {
        id: newPointsSpy
        target: pointsList
        signalName: "newPoints"
    }

    SignalSpy {
        id: newPolygonsSpy
        target: polygonList
        signalName: "newPolygons"
    }

    TestCase {
        name: "RemoveReferences"
        when: windowShown

        function init() {
            pointsList.tracks = testTracks;
            pointsList.points = [{"pid": 1, "name": "TP1", "lat": 49.0, "lon": 16.0},
                                 {"pid": 2, "name": "TP2", "lat": 49.1, "lon": 16.1},
                                 {"pid": 3, "name": "TP3", "lat": 49.2, "lon": 16.2}];
            polygonList.tracks = testTracks;
            polygonList.polygons = [{"cid": 10, "name": "P10", "color": "FF0000", "points": [], "closed": true},
                                    {"cid": 11, "name": "P11", "color": "00FF00", "points": [], "closed": true},
                                    {"cid": 12, "name": "P12", "color": "0000FF", "points": [], "closed": true}];
            newPointsSpy.clear();
            newPolygonsSpy.clear();
        }

        function cleanup() {
            findChild(pointsList, "usedPointsDialog").close();
            findChild(polygonList, "usedPolygonsDialog").close();
        }

        // A point used by a track must stay, otherwise conn.pid points at nothing.
        function test_usedPointIsKept() {
            pointsList.selection.clear();
            pointsList.selection.select(1); // TP2
            pointsList.removeSelectedPoints();
            compare(newPointsSpy.count, 0);
            var dialog = findChild(pointsList, "usedPointsDialog");
            verify(dialog.visible);
            compare(dialog.informativeText, "TP2: A-RAL1, B-RAL2");
        }

        // Several points are removed only when none of them is used.
        function test_selectionWithUsedPointIsKept() {
            pointsList.selection.clear();
            pointsList.selection.select(0); // TP1, used
            pointsList.selection.select(2); // TP3, unused
            pointsList.removeSelectedPoints();
            compare(newPointsSpy.count, 0);
        }

        function test_unusedPointIsRemoved() {
            pointsList.selection.clear();
            pointsList.selection.select(2); // TP3
            pointsList.removeSelectedPoints();
            compare(newPointsSpy.count, 1);
            var newPoints = newPointsSpy.signalArguments[0][0];
            compare(newPoints.length, 2);
            compare(newPoints[0].pid, 1);
            compare(newPoints[1].pid, 2);
            verify(!findChild(pointsList, "usedPointsDialog").visible);
        }

        // P10 is followed by a polyline connection, P11 is shown in category B.
        function test_usedPolygonIsKept() {
            polygonList.selection.clear();
            polygonList.selection.select(0);
            polygonList.selection.select(1);
            polygonList.removeSelectedPolygons();
            compare(newPolygonsSpy.count, 0);
            var dialog = findChild(polygonList, "usedPolygonsDialog");
            verify(dialog.visible);
            compare(dialog.informativeText, "P10: A-RAL1\nP11: B-RAL2");
        }

        function test_unusedPolygonIsRemoved() {
            polygonList.selection.clear();
            polygonList.selection.select(2);
            polygonList.removeSelectedPolygons();
            compare(newPolygonsSpy.count, 1);
            var newPolygons = newPolygonsSpy.signalArguments[0][0];
            compare(newPolygons.length, 2);
            compare(newPolygons[0].cid, 10);
            compare(newPolygons[1].cid, 11);
        }
    }
}
