.pragma library

// Says in words what an edit changed in the document, for editor.log: a bug report then shows what the user did.

var MAX_LINES = 20;

// Points, polygons, gates, and categories are found by their ID or name, not by their place in the list.
function keyOf(item) {
    if (item === null || typeof item !== "object") {
        return undefined;
    }
    var names = ["tid", "pid", "cid", "name"];
    for (var i = 0; i < names.length; i++) {
        if (item[names[i]] !== undefined) {
            return names[i] + " " + item[names[i]];
        }
    }
    return undefined;
}

function text(value) {
    var str = String(JSON.stringify(value));
    return (str.length > 200) ? str.substring(0, 200) + "..." : str;
}

function compareLists(path, before, after, lines) {
    var oldItems = {};
    var newItems = {};
    var oldKeys = before.map(keyOf);
    var newKeys = after.map(keyOf);
    var i;
    for (i = 0; i < before.length; i++) {
        oldItems[oldKeys[i]] = before[i];
    }
    for (i = 0; i < after.length; i++) {
        newItems[newKeys[i]] = after[i];
    }
    // no keys or a key twice (corners of a polygon): the place in the list decides
    if (Object.keys(oldItems).length !== before.length || Object.keys(newItems).length !== after.length
            || oldItems["undefined"] !== undefined || newItems["undefined"] !== undefined) {
        for (i = 0; i < Math.max(before.length, after.length); i++) {
            compareValues(path + " [" + i + "]", before[i], after[i], lines);
        }
        return;
    }
    oldKeys.forEach(function(key) {
        compareValues(path + " " + key, oldItems[key], newItems[key], lines);
    });
    newKeys.forEach(function(key) {
        if (oldItems[key] === undefined) {
            compareValues(path + " " + key, undefined, newItems[key], lines);
        }
    });
    var sameItems = oldKeys.slice().sort().join() === newKeys.slice().sort().join();
    if (sameItems && oldKeys.join() !== newKeys.join()) {
        lines.push(path + ": new order " + newKeys.join(", "));
    }
}

function compareValues(path, before, after, lines) {
    if (before === undefined && after === undefined) {
        return;
    }
    if (before === undefined) {
        lines.push(path + ": added " + text(after));
    } else if (after === undefined) {
        lines.push(path + ": removed " + text(before));
    } else if (Array.isArray(before) && Array.isArray(after)) {
        compareLists(path, before, after, lines);
    } else if (before !== null && after !== null && typeof before === "object" && typeof after === "object") {
        var names = Object.keys(before);
        Object.keys(after).forEach(function(name) {
            if (before[name] === undefined) {
                names.push(name);
            }
        });
        names.forEach(function(name) {
            // the editor computes these from the rest of the document
            if (name.indexOf("computed_") !== 0) {
                compareValues(path === "" ? name : path + " " + name, before[name], after[name], lines);
            }
        });
    } else if (before !== after) {
        lines.push(path + ": " + text(before) + " -> " + text(after));
    }
}

function parse(str) {
    return JSON.parse(str);
}

// Compares the lists of the document (points, poly, tracks). Most edits change one item of one list: the text of the
// others is the same, which is much faster to see than to compare them value by value.
function compareItems(name, before, after, lines) {
    var i;
    var oldTexts = [];
    var newTexts = [];
    for (i = 0; i < before.length; i++) {
        oldTexts.push(JSON.stringify(before[i]));
    }
    for (i = 0; i < after.length; i++) {
        newTexts.push(JSON.stringify(after[i]));
    }
    if (oldTexts.length === newTexts.length) {
        var different = function(item, index) { return oldTexts[index] !== newTexts[index]; };
        compareLists(name, oldTexts.filter(different).map(parse), newTexts.filter(different).map(parse), lines);
        return;
    }
    compareLists(name, oldTexts.map(parse), newTexts.map(parse), lines);
}

// Returns a list of lines, such as "points pid 12 lat: 49.1 -> 49.2".
function changes(before, after) {
    var lines = [];
    ["points", "poly", "tracks"].forEach(function(name) {
        if (before[name] !== after[name]) {
            compareItems(name, before[name] || [], after[name] || [], lines);
        }
    });
    if (lines.length > MAX_LINES) {
        var more = lines.length - MAX_LINES;
        lines = lines.slice(0, MAX_LINES);
        lines.push("and " + more + " more changes");
    }
    return lines;
}
