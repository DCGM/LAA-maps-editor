import QtQuick
import QtTest
import "geom.js" as G

// "Add circle" and "Add points (in line)" in the Points tab context menu.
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

    function findDialog(property) {
        var objects = pointsList.data;
        for (var i = 0; i < objects.length; i++) {
            if (objects[i][property] !== undefined && typeof objects[i].accepted === "function") {
                return objects[i];
            }
        }
        return null;
    }

    TestCase {
        name: "PointsShapes"
        when: windowShown

        function init() {
            pointsList.points = [{"pid": 1, "name": "TP1", "lat": 49.0, "lon": 16.0},
                                 {"pid": 5, "name": "TP5", "lat": 49.1, "lon": 16.2}];
            pointsList.pointPidSelectedFromMap = 1;
            compare(pointsList.currentRow, 0);
            newPointsSpy.clear();
        }

        function test_circle() {
            var dialog = findDialog("radius");
            verify(dialog !== null, "circle dialog not found");
            dialog.radius = "1000";
            dialog.points = "8";
            dialog.accepted();
            compare(newPointsSpy.count, 1);
            var points = newPointsSpy.signalArguments[0][0];
            compare(points.length, 2 + 8);
            var bearings = [];
            for (var i = 2; i < points.length; i++) {
                compare(points[i].name.indexOf("TP1"), 0);
                compare(points[i].pid > 5, true);
                fuzzyCompare(G.getDistanceTo(49.0, 16.0, points[i].lat, points[i].lon), 1000, 1);
                bearings.push(G.getBearingTo(49.0, 16.0, points[i].lat, points[i].lon));
            }
            // evenly around the centre: 45 degrees apart
            bearings.sort(function(a, b) { return a - b; });
            for (var j = 1; j < bearings.length; j++) {
                fuzzyCompare(bearings[j] - bearings[j - 1], 45, 0.5);
            }
        }

        // Invalid input added points without coordinates (lat and lon null); Ok must stay disabled.
        function test_invalidInput() {
            var circle = findDialog("radius");
            circle.radius = "abc";
            compare(circle.inputValid, false);
            circle.radius = "1000";
            circle.points = "0";
            compare(circle.inputValid, false);
            circle.points = "8";
            compare(circle.inputValid, true);

            var line = findDialog("angle");
            line.distance = "";
            compare(line.inputValid, false);
            line.distance = "500";
            line.angle = "x";
            compare(line.inputValid, false);
            line.angle = "90";
            compare(line.inputValid, true);
        }

        function test_line() {
            var dialog = findDialog("angle");
            verify(dialog !== null, "line dialog not found");
            dialog.distance = "500";
            dialog.angle = "90";
            dialog.points = "3";
            dialog.accepted();
            compare(newPointsSpy.count, 1);
            var points = newPointsSpy.signalArguments[0][0];
            compare(points.length, 2 + 3);
            for (var i = 0; i < 3; i++) {
                var p = points[2 + i];
                fuzzyCompare(G.getDistanceTo(49.0, 16.0, p.lat, p.lon), 500 * (i + 1), 1);
                fuzzyCompare(G.getBearingTo(49.0, 16.0, p.lat, p.lon), 90, 0.5);
            }
        }
    }
}
