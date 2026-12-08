import QtQuick
import QtTest

TestCase {
    name: "DocumentHistory"

    DocumentHistory {
        id: history
    }

    function init() {
        history.limit = 100;
        history.clear();
    }

    function test_undoRedo() {
        var a = {"points": [{"pid": 1, "name": "A"}]};
        var b = {"points": [{"pid": 1, "name": "B"}]};
        var c = {"points": [{"pid": 1, "name": "C"}]};
        compare(history.canUndo, false);
        history.record(a);
        history.record(b);
        compare(history.canUndo, true);
        compare(history.canRedo, false);

        var doc = history.undo(c);
        compare(doc.points[0].name, "B");
        doc = history.undo(doc);
        compare(doc.points[0].name, "A");
        compare(history.canUndo, false);
        compare(history.canRedo, true);

        doc = history.redo(doc);
        compare(doc.points[0].name, "B");
        doc = history.redo(doc);
        compare(doc.points[0].name, "C");
        compare(history.canRedo, false);
    }

    // The editor changes parts of the live document in place (computed values); a step must keep the old values.
    function test_changeInPlace() {
        var doc = {"points": [{"pid": 1, "name": "A"}]};
        history.record(doc);
        doc.points[0].name = "changed";
        compare(history.undo(doc).points[0].name, "A");
    }

    function test_newEditDropsRedo() {
        history.record({"n": 1});
        history.undo({"n": 2});
        compare(history.canRedo, true);
        history.record({"n": 1});
        compare(history.canRedo, false);
    }

    function test_limit() {
        history.limit = 3;
        for (var i = 0; i < 5; i++) {
            history.record({"n": i});
        }
        compare(history.undoSteps.length, 3);
        compare(history.undo({"n": 5}).n, 4);
        compare(history.undo({"n": 4}).n, 3);
        compare(history.undo({"n": 3}).n, 2);
        compare(history.canUndo, false);
    }
}
