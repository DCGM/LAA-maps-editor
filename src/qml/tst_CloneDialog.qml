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
    }
}
