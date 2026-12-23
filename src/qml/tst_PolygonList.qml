import QtQuick
import QtTest

Item {
    width: 800
    height: 600

    PolygonList {
        id: polygonList
        anchors.fill: parent
    }

    SignalSpy {
        id: polygonSelectedSpy
        target: polygonList
        signalName: "polygonSelected"
    }

    TestCase {
        name: "PolygonList"
        when: windowShown

        // After a click on a row, Up and Down select the previous or the next row and its polygon on the map.
        function test_arrowKeys() {
            polygonList.polygons = [{"cid": 1, "name": "A", "color": "FF0000", "points": [], "closed": true},
                                    {"cid": 5, "name": "B", "color": "00FF00", "points": [], "closed": true}];
            waitForRendering(polygonList);
            mouseClick(polygonList, 100, 45);
            compare(polygonList.selection.items, [0]);
            polygonSelectedSpy.clear();
            keyClick(Qt.Key_Down);
            compare(polygonList.selection.items, [1]);
            compare(polygonSelectedSpy.signalArguments[polygonSelectedSpy.count - 1][0], 5);
            keyClick(Qt.Key_Up);
            compare(polygonList.selection.items, [0]);
        }

        // A click on a row does selection.clear() and selection.select(row).
        // The list must then send polygonSelected, so that the map highlights the polygon.
        function test_selectRow() {
            polygonList.polygons = [{"cid": 1, "name": "A", "color": "FF0000", "points": [], "closed": true},
                                    {"cid": 5, "name": "B", "color": "00FF00", "points": [], "closed": true}];
            polygonSelectedSpy.clear();
            polygonList.selection.clear();
            polygonList.selection.select(1);
            compare(polygonSelectedSpy.count, 1);
            compare(polygonSelectedSpy.signalArguments[0][0], 5);
        }
    }
}
