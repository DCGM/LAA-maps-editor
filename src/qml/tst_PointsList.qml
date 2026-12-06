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
        id: newPointsSpy
        target: pointsList
        signalName: "newPoints"
    }

    TestCase {
        name: "PointsList"
        when: windowShown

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
