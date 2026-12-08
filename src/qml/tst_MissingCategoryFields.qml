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
        id: newTracksSpy
        target: tracksList
        signalName: "newTracks"
    }

    function conn(tid) {
        return {"tid": tid, "pid": tid, "type": "line", "flags": -1, "distance": -1, "addTime": 0, "angle": -1,
                "radius": -1, "alt_min": -1, "alt_max": -1, "ptr": -1, "computed_angle": 90, "computed_distance": 0};
    }

    // B has only a name and gates, as in an old or hand-made file; A has all settings.
    function makeCupData() {
        var a = {"name": "A-RAL1", "tg_max_score": 200, "tg_tolerance": 5, "tg_penalty": 6, "sg_max_score": 50, "tp_max_score": 50, "marker_max_score": 100, "photos_max_score": 100, "time_window_size": 60, "time_window_penalty": 30, "alt_penalty": 10, "gyre_penalty": 100, "oposite_direction_penalty": 100, "out_of_sector_penalty": 100, "speed_max_score": 200, "speed_penalty": 6, "speed_tolerance": 2, "preparation_time": "3600", "default_radius": 225, "default_alt_min": 0, "default_alt_max": 8000, "default_flags": 3,
                 "conn": [conn(1), conn(2)], "poly": []};
        var b = {"name": "B-RAL1", "conn": [conn(1), conn(2), conn(3)], "poly": []};
        return {"points": [{"pid": 1, "name": "TP1", "lat": 49.0, "lon": 16.0},
                           {"pid": 2, "name": "TP2", "lat": 49.1, "lon": 16.0},
                           {"pid": 3, "name": "TP3", "lat": 49.2, "lon": 16.0}],
                "poly": [], "tracks": [a, b]};
    }

    function findTracksModel(item) {
        for (var i = 0; i < item.children.length; i++) {
            var child = item.children[i];
            if (child instanceof ListView && child.model && child.model.tracksChanged !== undefined) {
                return child.model;
            }
            var found = findTracksModel(child);
            if (found) {
                return found;
            }
        }
        return null;
    }

    function findCategoryChooser(item) {
        for (var i = 0; i < item.children.length; i++) {
            var child = item.children[i];
            if (child instanceof ComboBox && child.model && child.model.count === 2) {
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
        name: "MissingCategoryFields"
        when: windowShown

        // Switching to a category without settings threw; the table kept the gates of the previous category,
        // and the next edit wrote them into this one (its third gate was lost).
        function test_categoryWithoutSettings() {
            tracksList.cupData = makeCupData();
            var chooser = findCategoryChooser(tracksList);
            var model = findTracksModel(tracksList);
            verify(chooser !== null && model !== null);
            compare(model.count, 2);

            chooser.currentIndex = 1;
            compare(model.count, 3, "gate table of the category without settings");

            newTracksSpy.clear();
            model.setProperty(0, "radius", 300);
            verify(newTracksSpy.count > 0);
            var b = newTracksSpy.signalArguments[newTracksSpy.count - 1][0][1];
            compare(b.conn.length, 3);
            compare(b.conn[0].radius, 300);
            compare(b.conn[2].tid, 3);
        }
    }
}
