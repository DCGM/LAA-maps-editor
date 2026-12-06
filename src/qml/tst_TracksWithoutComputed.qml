import QtQuick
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

    // A category with only its start point has no leg, so no computed_angle and computed_distance are known.
    function makeCupData() {
        // category settings as in a real track file (2026)
        var t = {"tg_max_score": 200, "tg_tolerance": 5, "tg_penalty": 6, "sg_max_score": 50, "tp_max_score": 50,
                 "marker_max_score": 100, "photos_max_score": 100, "time_window_size": 60, "time_window_penalty": 30,
                 "alt_penalty": 10, "gyre_penalty": 100, "oposite_direction_penalty": 100,
                 "out_of_sector_penalty": 100, "speed_max_score": 200, "speed_penalty": 6, "speed_tolerance": 2,
                 "preparation_time": "3600", "default_radius": 225, "default_alt_min": 0, "default_alt_max": 8000,
                 "default_flags": 3};
        t.name = "A-RAL1";
        t.poly = [];
        t.conn = [{"tid": 1, "pid": 1, "type": "none", "flags": 0, "distance": -1, "addTime": 0, "angle": -1,
                   "radius": -1, "alt_min": -1, "alt_max": -1, "ptr": -1}];
        return {
            "points": [{"pid": 1, "name": "TP1", "lat": 49.0, "lon": 16.0}],
            "poly": [],
            "tracks": [t]
        };
    }

    TestCase {
        name: "TracksWithoutComputed"
        when: windowShown

        // The table cells read computed_angle and computed_distance, so the table model must have these roles.
        function test_noBindingLoopWithoutComputedValues() {
            failOnWarning(/Adding an object with a undefined member does not create a role/);
            failOnWarning(/Binding loop detected for property "text"/);
            tracksList.cupData = makeCupData();
            waitForRendering(tracksList);
        }
    }
}
