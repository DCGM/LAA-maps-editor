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
    }
}
