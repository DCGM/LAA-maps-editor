import QtQuick
import QtQuick.Controls
import QtTest

Item {
    width: 800
    height: 600

    // set by main.cpp in the app
    property string localeBcp: "en"

    TracksList {
        id: tracksList
        anchors.fill: parent
    }

    SignalSpy {
        id: categorySpy
        target: tracksList
        signalName: "categoryChanged"
    }

    function makeCupData() {
        // category settings as in a real track file (2026)
        var settings = {"tg_max_score": 200, "tg_tolerance": 5, "tg_penalty": 6, "sg_max_score": 50, "tp_max_score": 50, "marker_max_score": 100, "photos_max_score": 100, "time_window_size": 60, "time_window_penalty": 30, "alt_penalty": 10, "gyre_penalty": 100, "oposite_direction_penalty": 100, "out_of_sector_penalty": 100, "speed_max_score": 200, "speed_penalty": 6, "speed_tolerance": 2, "preparation_time": "3600", "default_radius": 225, "default_alt_min": 0, "default_alt_max": 8000, "default_flags": 3};
        function track(name) {
            var t = JSON.parse(JSON.stringify(settings));
            t.name = name;
            t.conn = [{"tid": 1, "pid": 1, "type": "none", "flags": -1, "distance": -1, "addTime": 0, "angle": -1,
                       "radius": -1, "alt_min": -1, "alt_max": -1, "ptr": -1,
                       "computed_angle": 90, "computed_distance": 0}];
            t.poly = [];
            return t;
        }
        return {
            "points": [{"pid": 1, "name": "TP1", "lat": 49.0, "lon": 16.0}],
            "poly": [],
            "tracks": [track("A-RAL1"), track("B-RAL1"), track("C-RAL1")]
        }
    }

    function findCategoryChooser(item) {
        for (var i = 0; i < item.children.length; i++) {
            var child = item.children[i];
            if (child instanceof ComboBox && child.model && child.model.count === 3) {
                return child;
            }
            var found = findCategoryChooser(child);
            if (found) {
                return found;
            }
        }
        return null;
    }

    TestCase {
        name: "TracksList"
        when: windowShown

        function init() {
            failOnWarning(/Adding an object with a undefined member does not create a role/)
            failOnWarning(/Binding loop detected/)
        }

        function test_categoryKeptAfterEdit() {
            tracksList.cupData = makeCupData();
            var chooser = findCategoryChooser(tracksList);
            verify(chooser !== null, "category combo box not found");

            chooser.currentIndex = 2;
            compare(chooser.currentIndex, 2);

            // every edit sets new cupData, the selected category must stay
            categorySpy.clear();
            tracksList.cupData = makeCupData();
            compare(chooser.currentIndex, 2);
            verify(categorySpy.count > 0);
            compare(categorySpy.signalArguments[categorySpy.count - 1][0], 2);
        }

        function test_categoryClampedWhenRemoved() {
            tracksList.cupData = makeCupData();
            var chooser = findCategoryChooser(tracksList);
            chooser.currentIndex = 2;

            var data = makeCupData();
            data.tracks.pop();
            tracksList.cupData = data;
            compare(chooser.currentIndex, 1);
        }
    }
}
