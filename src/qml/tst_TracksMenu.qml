import QtQuick
import QtQuick.Controls
import QtTest

// The context menus of the Tracks tab, Preferences and Statistics: what each action writes to the document.
Item {
    width: 1000
    height: 800

    // set by main.cpp in the app
    property string localeBcp: "en"

    TracksList {
        id: tracksList
        anchors.fill: parent
        // as MainWindow does: the edited categories become the document
        onNewTracks: (t) => {
            cupData = {"points": cupData.points, "poly": cupData.poly, "tracks": t};
        }
    }

    SignalSpy {
        id: newTracksSpy
        target: tracksList
        signalName: "newTracks"
    }

    // Points 1 to 4 on a line to the east, point 3 between 2 and 4; category A has gates 1, 2 and 4, B none.
    function makeCupData() {
        var settings = {"tg_max_score": 200, "tg_tolerance": 5, "tg_penalty": 6, "sg_max_score": 50, "tp_max_score": 50,
            "marker_max_score": 100, "photos_max_score": 100, "time_window_size": 60, "time_window_penalty": 30,
            "alt_penalty": 10, "gyre_penalty": 100, "oposite_direction_penalty": 100, "out_of_sector_penalty": 100,
            "speed_max_score": 200, "speed_penalty": 6, "speed_tolerance": 2, "preparation_time": "3600",
            "default_radius": 225, "default_alt_min": 0, "default_alt_max": 8000, "default_flags": 3};
        var a = JSON.parse(JSON.stringify(settings));
        a.name = "A";
        a.conn = [gate(1, 1), gate(2, 2), gate(3, 4)];
        a.poly = [];
        var b = JSON.parse(JSON.stringify(settings));
        b.name = "B";
        b.conn = [];
        b.poly = [];
        return {
            "points": [{"pid": 1, "name": "P1", "lat": 49.0, "lon": 16.0},
                       {"pid": 2, "name": "P2", "lat": 49.0, "lon": 16.1},
                       {"pid": 3, "name": "P3", "lat": 49.0, "lon": 16.2},
                       {"pid": 4, "name": "P4", "lat": 49.0, "lon": 16.3}],
            "poly": [{"cid": 7, "name": "Area", "color": "FF0000", "points": [], "closed": true}],
            "tracks": [a, b]
        };
    }

    function gate(tid, pid) {
        return {"tid": tid, "pid": pid, "type": "line", "flags": -1, "distance": -1, "addTime": 0, "angle": -1,
                "radius": -1, "alt_min": -1, "alt_max": -1, "ptr": -1};
    }

    // the item with the function name, below item
    function findWithFunction(item, name) {
        for (var i = 0; i < item.children.length; i++) {
            var child = item.children[i];
            if (typeof child[name] === "function") {
                return child;
            }
            var found = findWithFunction(child, name);
            if (found) {
                return found;
            }
        }
        return null;
    }

    function findMenuItem(item, text) {
        for (var i = 0; i < item.data.length; i++) {
            var menu = item.data[i];
            if (menu instanceof Menu) {
                for (var j = 0; j < menu.count; j++) {
                    var menuItem = menu.itemAt(j);
                    if (menuItem && menuItem.text === text) {
                        return menuItem;
                    }
                }
            }
        }
        for (var k = 0; k < item.children.length; k++) {
            var found = findMenuItem(item.children[k], text);
            if (found) {
                return found;
            }
        }
        return null;
    }

    function findButton(text) {
        var buttons = [];
        function walk(item) {
            for (var i = 0; i < item.children.length; i++) {
                var child = item.children[i];
                if ((child instanceof Button) && child.text === text) {
                    buttons.push(child);
                }
                walk(child);
            }
        }
        walk(tracksList);
        return buttons[0];
    }

    function track(index) {
        return tracksList.cupData.tracks[index];
    }

    function pids(index) {
        return track(index).conn.map(function(c) { return c.pid; });
    }

    TestCase {
        name: "TracksMenu"
        when: windowShown

        property var gates
        property var polygons
        property var categoryChooser

        function init() {
            failOnWarning(/Adding an object with a undefined member does not create a role/)
            failOnWarning(/Binding loop detected/)
            tracksList.cupData = makeCupData();
            gates = findWithFunction(tracksList, "switchFlag");
            verify(gates !== null, "gate table not found");
            // the polygon table of the category is next to the gate table
            polygons = gates.parent.children.find((c) => c !== gates && c.selection !== undefined);
            categoryChooser = tracksList.children.find((c) => c instanceof ComboBox);
            categoryChooser.currentIndex = 0;
            gates.selection.clear();
            newTracksSpy.clear();
        }

        function gatesView() {
            return gates.children.find((c) => c instanceof ListView);
        }

        function select(rows) {
            gates.selection.clear();
            rows.forEach(function(row) { gates.selection.select(row); });
        }

        function trigger(text) {
            var item = findMenuItem(tracksList, qsTrId(text));
            verify(item !== null, text + " not found");
            verify(item.enabled, text + " is disabled");
            item.triggered();
        }

        function test_addPointToEmptyCategory() {
            categoryChooser.currentIndex = 1;
            trigger("tracks-list-points-table-add");
            compare(pids(1), [1]);
            var c = track(1).conn[0];
            compare(c.flags, -1);
            compare(c.radius, -1);
            compare(c.type, "line");
            compare(pids(0), [1, 2, 4], "the other category changed");
        }

        function test_appendAllPoints() {
            categoryChooser.currentIndex = 1;
            trigger("tracks-list-points-table-add-all");
            compare(pids(1), [1, 2, 3, 4]);
            compare(track(1).conn.map((c) => c.tid), [1, 2, 3, 4]);
        }

        // Before the selected gate P4: the point nearest to the middle of P2 and P4 that is not one of them.
        function test_addBeforeSelected() {
            select([2]);
            gates.selectionChangedHanlder();
            trigger("tracks-list-points-table-add-before");
            compare(pids(0), [1, 2, 3, 4]);
            compare(track(0).conn[2].tid, 4);
        }

        // After the last gate: the point with the next pid.
        function test_addAfterSelected() {
            select([1]);
            trigger("tracks-list-points-table-add-after");
            compare(pids(0), [1, 2, 3, 4]);
        }

        function test_append10AfterSelected() {
            select([2]);
            trigger("tracks-list-points-table-add-10");
            compare(track(0).conn.length, 13);
            compare(pids(0).slice(0, 3), [1, 2, 4]);
        }

        function test_removePoints() {
            gatesView().currentIndex = 0;
            select([0, 2]);
            trigger("tracks-list-points-table-remove");
            compare(pids(0), [2]);
        }

        // Each flag of the menu switches its bit of the selected gates; default_flags 3 is TP and TG.
        function test_flags_data() {
            return [
                {tag: "TP", id: "point-detail-turn-point-checkbox", bit: 0},
                {tag: "TG", id: "point-detail-time-gate-checkbox", bit: 1},
                {tag: "SG", id: "point-detail-space-gate-checkbox", bit: 2},
                {tag: "alt min", id: "point-detail-altitude-min-checkbox", bit: 3},
                {tag: "alt max", id: "point-detail-altitude-max-checkbox", bit: 4},
                {tag: "sss", id: "point-detail-section_speed_start-checkbox", bit: 7},
                {tag: "sse", id: "point-detail-section_speed_end-checkbox", bit: 8},
                {tag: "sas", id: "point-detail-section_alt_start-checkbox", bit: 9},
                {tag: "sae", id: "point-detail-section_alt_end-checkbox", bit: 10},
                {tag: "sws", id: "point-detail-section_space_start-checkbox", bit: 11},
                {tag: "swe", id: "point-detail-section_space_end-checkbox", bit: 12},
                {tag: "sec_tp", id: "point-detail-secret_turn_point-checkbox", bit: 13},
                {tag: "sec_tg", id: "point-detail-secret_time_gate-checkbox", bit: 14},
                {tag: "sec_sg", id: "point-detail-secret_space_gate-checkbox", bit: 15},
            ];
        }

        function test_flags(data) {
            gatesView().currentIndex = 1;
            select([1, 2]);
            trigger(data.id);
            compare(track(0).conn[0].flags, -1, "a gate that is not selected changed");
            compare(track(0).conn[1].flags, 3 ^ (1 << data.bit));
            compare(track(0).conn[2].flags, 3 ^ (1 << data.bit));
            select([1, 2]);
            trigger(data.id);
            compare(track(0).conn[1].flags, 3);
        }

        function test_resetFlags() {
            gatesView().currentIndex = 0;
            select([0]);
            trigger("point-detail-space-gate-checkbox");
            compare(track(0).conn[0].flags, 7);
            select([0]);
            trigger("point-detail-reset-flags");
            compare(track(0).conn[0].flags, -1);
        }

        function test_addAndRemovePolygon() {
            trigger("tracks-list-polygons-table-add");
            compare(track(0).poly, [{"did": 1, "cid": 7, "score": 0}]);
            compare(track(1).poly, [], "the other category changed");
            polygons.selection.select(0);
            trigger("tracks-list-polygons-table-remove");
            compare(track(0).poly, []);
        }

        // Preferences: Ok writes the values of the dialog to the category, Cancel shows the values of the category.
        function test_preferences() {
            var button = findButton(qsTrId("track-list-preferences"));
            var dialog = button.resources.find((r) => r.preparation_time !== undefined);
            verify(dialog !== undefined, "preferences dialog not found");
            button.clicked();
            tryCompare(dialog, "visible", true);
            dialog.tg_max_score = 150;
            dialog.default_radius = 525;
            dialog.preparation_time = 1800;
            dialog.updateDefaultFlagsIndex(2, true);
            dialog.canceled();
            compare(dialog.tg_max_score, 200);
            compare(dialog.default_radius, 225);
            compare(newTracksSpy.count, 0);

            dialog.tg_max_score = 150;
            dialog.default_radius = 525;
            dialog.preparation_time = 1800;
            dialog.updateDefaultFlagsIndex(2, true);
            dialog.accepted();
            compare(track(0).tg_max_score, 150);
            compare(track(0).default_radius, 525);
            compare(Number(track(0).preparation_time), 1800);
            compare(track(0).default_flags, 7);
            compare(track(0).sg_max_score, 50);
            compare(pids(0), [1, 2, 4]);
            compare(track(1).tg_max_score, 200, "the other category changed");
            dialog.close();
        }

        // Statistics counts the gates by their flags; Ok writes the scoring values back to the category.
        function test_statistics() {
            var button = findButton(qsTrId("track-list-statistics"));
            var dialog = button.resources.find((r) => r.tp_count !== undefined);
            verify(dialog !== undefined, "statistics dialog not found");
            select([2]);
            trigger("point-detail-time-gate-checkbox");
            button.clicked();
            tryCompare(dialog, "visible", true);
            compare(dialog.tp_count, "3");
            compare(dialog.tg_count, "2");
            compare(dialog.sg_count, "0");
            dialog.tp_max_score = "60";
            dialog.accepted();
            compare(track(0).tp_max_score, 60);
            compare(track(0).tg_max_score, 200);
            dialog.close();
        }

        // the editor of the gate cell; a selected row shows editors, they come with the next layout
        function cellEditor(row, role) {
            var view = gatesView();
            view.currentIndex = row;
            select([row]);
            var found = null;
            function walk(item) {
                for (var i = 0; i < item.children.length; i++) {
                    var child = item.children[i];
                    if (child.role === role && child.changeModel !== undefined) {
                        found = child;
                    }
                    walk(child);
                }
            }
            tryVerify(function() {
                found = null;
                var rowItem = view.itemAtIndex(row);
                if (rowItem === null) {
                    return false;
                }
                walk(rowItem);
                return found !== null && found.row === row && textEditor(found) !== undefined;
            });
            return textEditor(found);
        }

        // the cell has a Loader for each kind of editor; the text one has newValue()
        function textEditor(cellItem) {
            var loader = cellItem.children.find((c) => (c instanceof Loader) && c.item && c.item.newValue !== undefined);
            return (loader !== undefined) ? loader.item : undefined;
        }

        // Enter in a gate cell writes the value; the angle is shown and typed in degrees of the gate line.
        function test_editGateCells_data() {
            return [
                {tag: "radius", role: "radius", text: "300", value: 300},
                {tag: "radius default", role: "radius", text: "", value: -1},
                {tag: "distance", role: "distance", text: "2724", value: 2724},
                {tag: "alt min", role: "alt_min", text: "150", value: 150},
                {tag: "alt max", role: "alt_max", text: "900", value: 900},
                {tag: "time seconds", role: "addTime", text: "90", value: 90},
                {tag: "time h:m:s", role: "addTime", text: "0:04:00", value: 240},
                {tag: "angle", role: "angle", text: "45", value: 135},
                {tag: "angle 300", role: "angle", text: "300", value: 30},
                {tag: "angle computed", role: "angle", text: "", value: -1},
            ];
        }

        function test_editGateCells(data) {
            var editor = cellEditor(1, data.role);
            editor.text = data.text;
            editor.accepted();
            compare(track(0).conn[1][data.role], data.value);
            compare(track(0).conn[0][data.role], gate(1, 1)[data.role], "another gate changed");
            if (data.role === "angle" && data.value >= 0) {
                compare(cellEditor(1, "angle").text, data.text, "the angle is not shown as typed");
            }
        }

        function test_categoryChooser() {
            categoryChooser.currentIndex = 1;
            compare(gatesView().count, 0);
            categoryChooser.currentIndex = 0;
            compare(gatesView().count, 3);
        }
    }
}
