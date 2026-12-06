import QtQuick
import QtQuick.Controls
import QtTest

Item {
    width: 1000
    height: 800

    // set by main.cpp in the app
    property string localeBcp: "en"

    TracksList {
        id: tracksList
        anchors.fill: parent
    }

    SignalSpy {
        id: newTracksSpy
        target: tracksList
        signalName: "newTracks"
    }

    function makeCupData() {
        // category settings as in a real track file (2026)
        var t = {"tg_max_score":200,"tg_tolerance":5,"tg_penalty":6,"sg_max_score":50,"tp_max_score":50,"marker_max_score":100,"photos_max_score":100,"time_window_size":60,"time_window_penalty":30,"alt_penalty":10,"gyre_penalty":100,"oposite_direction_penalty":100,"out_of_sector_penalty":100,"speed_max_score":200,"speed_penalty":6,"speed_tolerance":2,"preparation_time":"3600","default_radius":225,"default_alt_min":0,"default_alt_max":8000,"default_flags":3};
        t.name = "A-RAL1";
        t.conn = [{"tid": 1, "pid": 1, "type": "none", "flags": -1, "distance": -1, "addTime": 0, "angle": -1,
                   "radius": -1, "alt_min": -1, "alt_max": -1, "ptr": -1,
                   "computed_angle": 90, "computed_distance": 0}];
        t.poly = [{"did": 1, "cid": 2, "score": 0}];
        return {
            "points": [{"pid": 1, "name": "TP1", "lat": 49.0, "lon": 16.0}],
            "poly": [{"cid": 1, "name": "A", "color": "FF0000", "points": []},
                     {"cid": 2, "name": "B", "color": "00FF00", "points": []}],
            "tracks": [t]
        };
    }

    function findPolygonCombo(item) {
        for (var i = 0; i < item.children.length; i++) {
            var child = item.children[i];
            if (child instanceof ComboBox && child.textRole === "name") {
                return child;
            }
            var found = findPolygonCombo(child);
            if (found) {
                return found;
            }
        }
        return null;
    }

    TestCase {
        name: "PolygonCombo"
        when: windowShown

        function init() {
            failOnWarning(/Adding an object with a undefined member does not create a role/)
            failOnWarning(/Binding loop detected/)
        }

        function test_showsPolygonOfCategory() {
            newTracksSpy.clear();
            tracksList.cupData = makeCupData();
            tryVerify(function() { return findPolygonCombo(tracksList) !== null; }, 2000, "polygon combo box not found");
            var combo = findPolygonCombo(tracksList);
            compare(combo.displayText, "B");
            compare(newTracksSpy.count, 0, "loading must not change the data");
        }
    }
}
