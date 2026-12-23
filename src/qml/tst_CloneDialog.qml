import QtQuick
import QtTest

Item {
    // set by main.cpp in the app
    property string localeBcp: "en"

    CloneDialog {
        id: dialog
        cupData: {
            "points": [],
            "poly": [],
            "tracks": ["A", "B", "C", "D", "E"].map(function(name) { return {"name": name, "conn": [], "poly": []}; })
        }
    }

    SignalSpy {
        id: tracksUpdatedSpy
        target: dialog
        signalName: "tracksUpdated"
    }

    TestCase {
        name: "CloneDialog"
        when: windowShown

        function destinationList() {
            var lists = [];
            function walk(item) {
                for (var i = 0; i < item.children.length; i++) {
                    var child = item.children[i];
                    if (child instanceof ListView) {
                        lists.push(child);
                    }
                    walk(child);
                }
            }
            walk(dialog.contentItem);
            return lists[1]; // the first list is the source category
        }

        function selectedRows(list) {
            var rows = [];
            for (var i = 0; i < list.count; i++) {
                if (list.itemAtIndex(i).selected) {
                    rows.push(i);
                }
            }
            return rows;
        }

        function test_selection() {
            dialog.show();
            waitForRendering(dialog.contentItem);
            var list = destinationList();
            verify(list !== undefined);

            mouseClick(list.itemAtIndex(1));
            compare(selectedRows(list), [1]);

            // Shift selects the range, both ends included
            mouseClick(list.itemAtIndex(3), undefined, undefined, Qt.LeftButton, Qt.ShiftModifier);
            compare(selectedRows(list), [1, 2, 3]);

            // Ctrl adds or removes one category
            mouseClick(list.itemAtIndex(2), undefined, undefined, Qt.LeftButton, Qt.ControlModifier);
            compare(selectedRows(list), [1, 3]);
            mouseClick(list.itemAtIndex(0), undefined, undefined, Qt.LeftButton, Qt.ControlModifier);
            compare(selectedRows(list), [0, 1, 3]);

            // a plain click selects only one
            mouseClick(list.itemAtIndex(4));
            compare(selectedRows(list), [4]);
            dialog.close();
        }

        // Ok copies the gates and polygons of the source to the destinations; the names and,
        // without "Including preferences", the scoring values of the destinations stay.
        function test_ok() {
            var a = {"name": "A", "tg_max_score": 100, "conn": [{"tid": 1, "pid": 5}], "poly": [{"did": 1, "cid": 2, "score": 10}]};
            var doc = {"points": [], "poly": [], "tracks": [a]};
            ["B", "C", "D"].forEach(function(name) {
                doc.tracks.push({"name": name, "tg_max_score": 200, "conn": [], "poly": []});
            });
            var oldDoc = dialog.cupData;
            dialog.cupData = doc;
            dialog.show();
            waitForRendering(dialog.contentItem);
            tracksUpdatedSpy.clear();
            var source = dialog.contentData[0];
            var destination = dialog.contentData[1];
            destination.clearSelection();
            source.select(source.model.index(0, 0), ItemSelectionModel.Select);
            destination.select(destination.model.index(1, 0), ItemSelectionModel.Select);
            destination.select(destination.model.index(3, 0), ItemSelectionModel.Select);
            okButton().clicked();
            compare(tracksUpdatedSpy.count, 1);
            var tracks = tracksUpdatedSpy.signalArguments[0][0];
            compare(tracks.map((t) => t.name), ["A", "B", "C", "D"]);
            compare(tracks[1].conn, a.conn);
            compare(tracks[1].poly, a.poly);
            compare(tracks[1].tg_max_score, 200);
            compare(tracks[2].conn, [], "a category that is not selected changed");
            compare(tracks[3].conn, a.conn);
            verify(!dialog.visible);
            dialog.cupData = oldDoc;
        }

        function okButton() {
            var buttons = [];
            function walk(item) {
                for (var i = 0; i < item.children.length; i++) {
                    var child = item.children[i];
                    if (child.text === qsTrId("clone-dialog-ok")) {
                        buttons.push(child);
                    }
                    walk(child);
                }
            }
            walk(dialog.contentItem);
            return buttons[0];
        }
    }
}
