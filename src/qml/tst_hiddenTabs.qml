import QtQuick
import QtTest
import "functions.js" as F

Item {
    width: 800
    height: 600

    // set by main.cpp in the app
    property string localeBcp: "en"

    PointsList {
        id: pointsList
        anchors.fill: parent
        visible: false
    }

    TracksList {
        id: tracksList
        anchors.fill: parent
        visible: false
    }

    SignalSpy {
        id: categorySpy
        target: tracksList
        signalName: "categoryChanged"
    }

    SignalSpy {
        id: newTracksSpy
        target: tracksList
        signalName: "newTracks"
    }

    function makePoints() {
        return [
            {"pid": 1, "name": "TP1", "lat": 49.0, "lon": 16.0},
            {"pid": 2, "name": "TP2", "lat": 49.1, "lon": 16.1},
            {"pid": 3, "name": "TP3", "lat": 49.2, "lon": 16.2}
        ];
    }

    function makeCupData() {
        // category settings as in a real track file (2026)
        var track = {"name": "A-RAL1", "tg_max_score": 200, "tg_tolerance": 5, "tg_penalty": 6, "sg_max_score": 50,
            "tp_max_score": 50, "marker_max_score": 100, "photos_max_score": 100, "time_window_size": 60,
            "time_window_penalty": 30, "alt_penalty": 10, "gyre_penalty": 100, "oposite_direction_penalty": 100,
            "out_of_sector_penalty": 100, "speed_max_score": 200, "speed_penalty": 6, "speed_tolerance": 2,
            "preparation_time": "3600", "default_radius": 225, "default_alt_min": 0, "default_alt_max": 8000,
            "default_flags": 3, "conn": [], "poly": []};
        return {"points": makePoints(), "poly": [], "tracks": [track]};
    }

    TestCase {
        name: "hidden tabs"
        when: windowShown

        function test_pointsListUpdatesWhenShown() {
            pointsList.points = makePoints();
            pointsList.visible = true;
            // the table must know the points to select one from the map
            pointsList.pointPidSelectedFromMap = 3;
            compare(pointsList.currentRow, 2);
            pointsList.visible = false;
        }

        function test_tracksListUpdatesWhenShown() {
            categorySpy.clear();
            tracksList.cupData = makeCupData();
            compare(categorySpy.count, 0, "a hidden tab must not rebuild");
            tracksList.visible = true;
            verify(categorySpy.count > 0);
            tracksList.visible = false;
        }

        function test_computedDataIsNotWrittenBack() {
            var cupData = makeCupData();
            var conn = {"tid": 1, "pid": 1, "type": "line", "flags": -1, "distance": -1, "addTime": 0, "angle": -1,
                "radius": -1, "alt_min": -1, "alt_max": -1, "ptr": -1, "computed_angle": -1, "computed_distance": -1};
            cupData.tracks[0].conn = [conn, F.mergeKeys(conn, {"tid": 2, "pid": 2})];
            tracksList.visible = true;
            tracksList.cupData = cupData;
            newTracksSpy.clear();

            // MainWindow stores the computed values in the document, the table only shows them
            cupData.tracks[0].conn[1].computed_distance = 1234;
            tracksList.computedData = [];
            compare(newTracksSpy.count, 0, "computed values are not an edit");
            tryVerify(function() { return findText(tracksList, "1234") !== null; }, 1000, "the table shows it");
            tracksList.visible = false;
        }

        function findText(item, text) {
            if (item.text === text) {
                return item;
            }
            for (var i = 0; i < item.children.length; i++) {
                var found = findText(item.children[i], text);
                if (found !== null) {
                    return found;
                }
            }
            return null;
        }
    }
}
