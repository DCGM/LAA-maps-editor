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

    // A category as in a track file from 2016-2020: it has speed fields the editor no longer shows.
    function makeCupData() {
        var t = {"tg_max_score": 200, "tg_tolerance": 5, "tg_penalty": 6, "sg_max_score": 50, "tp_max_score": 50, "marker_max_score": 100, "photos_max_score": 100, "time_window_size": 60, "time_window_penalty": 30, "alt_penalty": 10, "gyre_penalty": 100, "oposite_direction_penalty": 100, "out_of_sector_penalty": 100, "speed_max_score": 200, "speed_penalty": 6, "speed_tolerance": 2, "preparation_time": "3600", "default_radius": 225, "default_alt_min": 0, "default_alt_max": 8000, "default_flags": 3, "default_speed_min": 70};
        t.name = "A-RAL1";
        t.conn = [{"tid": 1, "pid": 1, "type": "none", "flags": -1, "distance": -1, "addTime": 0, "angle": -1,
                   "radius": -1, "alt_min": -1, "alt_max": -1, "ptr": -1,
                   "computed_angle": 90, "computed_distance": 0,
                   "speed_min": 80, "speed_max": 120}];
        t.poly = [];
        return {
            "points": [{"pid": 1, "name": "TP1", "lat": 49.0, "lon": 16.0}],
            "poly": [],
            "tracks": [t]
        };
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

    TestCase {
        name: "KeepFields"
        when: windowShown

        function init() {
            failOnWarning(/Adding an object with a undefined member does not create a role/)
            failOnWarning(/Binding loop detected/)
        }

        function test_settingsEditKeepsUnknownKeys() {
            tracksList.cupData = makeCupData();
            newTracksSpy.clear();
            tracksList.trackPropertiesChanged();
            compare(newTracksSpy.count, 1);
            var track = newTracksSpy.signalArguments[0][0][0];
            compare(track.default_speed_min, 70);
            compare(track.name, "A-RAL1");
        }

        function test_gateEditKeepsUnknownKeys() {
            tracksList.cupData = makeCupData();
            var model = findTracksModel(tracksList);
            verify(model !== null, "tracks model not found");
            newTracksSpy.clear();
            model.setProperty(0, "angle", 90);
            verify(newTracksSpy.count > 0);
            var conn = newTracksSpy.signalArguments[newTracksSpy.count - 1][0][0].conn[0];
            compare(conn.angle, 90);
            compare(conn.speed_min, 80);
            compare(conn.speed_max, 120);
        }

        // Undo keeps the document from before the edit, so an edit must not change it in place.
        function test_gateEditKeepsOldDocument() {
            var doc = makeCupData();
            tracksList.cupData = doc;
            var model = findTracksModel(tracksList);
            verify(model !== null, "tracks model not found");
            newTracksSpy.clear();
            model.setProperty(0, "angle", 45);
            verify(newTracksSpy.count > 0);
            compare(newTracksSpy.signalArguments[newTracksSpy.count - 1][0][0].conn[0].angle, 45);
            compare(doc.tracks[0].conn[0].angle, -1);
        }
    }
}
