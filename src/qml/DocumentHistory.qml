import QtQuick

// Undo and redo of the whole document. A step keeps the document as a JSON string,
// so a later change of the live object in place cannot change the step.
QtObject {
    property int limit: 100
    property var undoSteps: []
    property var redoSteps: []
    readonly property bool canUndo: undoSteps.length > 0
    readonly property bool canRedo: redoSteps.length > 0

    // Call with the document before an edit replaces it.
    function record(doc) {
        var steps = undoSteps.slice();
        steps.push(JSON.stringify(doc));
        if (steps.length > limit) {
            steps.shift();
        }
        undoSteps = steps;
        redoSteps = [];
    }

    // Returns the document before the last edit; current goes to the redo steps.
    function undo(current) {
        var steps = undoSteps.slice();
        var previous = steps.pop();
        undoSteps = steps;
        redoSteps = redoSteps.concat([JSON.stringify(current)]);
        return JSON.parse(previous);
    }

    // Returns the document of the last undone edit; current goes to the undo steps.
    function redo(current) {
        var steps = redoSteps.slice();
        var next = steps.pop();
        redoSteps = steps;
        undoSteps = undoSteps.concat([JSON.stringify(current)]);
        return JSON.parse(next);
    }

    function clear() {
        undoSteps = [];
        redoSteps = [];
    }
}
