.pragma library

function arrayFromMask (nMask) {
    // nMask must be between -2147483648 and 2147483647
    if (nMask > 0x7fffffff || nMask < -0x80000000) { throw new TypeError("arrayFromMask - out of range"); }
    for (var nShifted = nMask, aFromMask = []; nShifted; aFromMask.push(Boolean(nShifted & 1)), nShifted >>>= 1);
    return aFromMask;
}

function basename(path) {
    return String(path).replace(/.*\/|\.[^.]*$/g, '');
}

function addSlashes(input) {
    return String(input).replace(/\\/g, '\\\\').replace(/"/g, '\\"');
}





function addTimeStrFormat(str) {
    var t = parseInt(str, 10);
    if (t >= 0) {
        var hours = Math.floor(t/3600)
        var minutes = Math.floor((t%3600)/60)
        var seconds = Math.floor(t%60);
        return pad2(hours) + ":" + pad2(minutes) + ":" + pad2(seconds)
    } else {
        return t
    }
}

function pad2(i) {
    if (i < 10) {
        return "0" + i;
    }
    return String(i);
}

function getPolyByCid(cid, poly) {
    for (var i = 0; i < poly.length; i++) {
        var item = poly[i];
        if (item.cid === cid) {
            return item;
        }
    }
}

function getFlagsByIndex(flag_index, value) {
    var mask = (0x1 << flag_index);
    return ((value & mask) === mask);
}


function getPtByPid(pid, points) {
    for (var i = 0; i < points.length; i++) {
        var item = points[i];
        if (item.pid === pid) {
            return item;
        }
    }
}

// Names of the categories whose track uses the point as a turn point or as the centre of an arc.
function categoriesUsingPoint(pid, tracks) {
    var arcTypes = ["arc1", "arc2", "arc3", "arc4"];
    var names = [];
    for (var i = 0; i < tracks.length; i++) {
        var conn = tracks[i].conn;
        for (var j = 0; j < conn.length; j++) {
            var c = conn[j];
            if ((c.pid === pid) || ((arcTypes.indexOf(c.type) !== -1) && (c.ptr === pid))) {
                names.push(tracks[i].name);
                break;
            }
        }
    }
    return names;
}

// Names of the categories that show the polygon or whose track follows it (connection type "polyline").
function categoriesUsingPolygon(cid, tracks) {
    var names = [];
    for (var i = 0; i < tracks.length; i++) {
        var used = false;
        var conn = tracks[i].conn;
        for (var j = 0; j < conn.length; j++) {
            if ((conn[j].type === "polyline") && (conn[j].ptr === cid)) {
                used = true;
            }
        }
        var poly = tracks[i].poly;
        if (poly !== undefined) {
            for (var k = 0; k < poly.length; k++) {
                if (poly[k].cid === cid) {
                    used = true;
                }
            }
        }
        if (used) {
            names.push(tracks[i].name);
        }
    }
    return names;
}
