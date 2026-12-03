.pragma library
.import "geom.js" as G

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



// Copy of base with the keys of changes replaced. Keys the editor does not know stay in the data.
function mergeKeys(base, changes) {
    var result = {};
    var key;
    for (key in base) {
        result[key] = base[key];
    }
    for (key in changes) {
        result[key] = changes[key];
    }
    return result;
// Rows of the navigation table of one category: the points with a turn point, time gate or space gate.
// distance and addTime are summed since the previous row. direction is the bearing from the point
// toward the next gate of the track (hidden gates included), -1 for the last gate.
function navigationTableRows(trk, points) {
    function pointByPid(pid) {
        for (var i = 0; i < points.length; i++) {
            if (points[i].pid === pid) {
                return points[i];
            }
        }
        return undefined;
    }

    var rows = [];
    var conns = trk.conn;
    var cumulativeDistance = 0;
    var legDistance = 0;
    var legAddTime = 0;

    for (var i = 0; i < conns.length; i++) {
        var c = conns[i];
        var distance = (c.distance < 0) ? c.computed_distance : c.distance;
        var addTime = (c.addTime < 0) ? trk.default_addTime : c.addTime;

        cumulativeDistance += distance;
        legDistance += distance;
        legAddTime += addTime;

        var flags = ((c.flags < 0) ? trk.default_flags : c.flags);
        if (!getFlagsByIndex(0, flags) && !getFlagsByIndex(1, flags) && !getFlagsByIndex(2, flags)) {
            continue;
        }

        var pt = pointByPid(c.pid);
        var direction = -1;
        if (i + 1 < conns.length) {
            var next = pointByPid(conns[i + 1].pid);
            direction = G.getBearingTo(pt.lat, pt.lon, next.lat, next.lon);
        }

        rows.push({
            "name": pt.name,
            "direction": direction,
            "distance": legDistance,
            "cumulativeDistance": cumulativeDistance,
            "addTime": legAddTime
        });

        legDistance = 0;
        legAddTime = 0;
    }
    return rows;
}
