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

// Adds the extension to a file name that does not end with it. Some file dialogs do not apply defaultSuffix.
function addExtension(fileUrl, extension) {
    var name = String(fileUrl);
    if (name.toLowerCase().endsWith("." + extension)) {
        return name;
    }
    return name + "." + extension;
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
}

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
        if (pt === undefined) {
            continue;
        }
        var direction = -1;
        if (i + 1 < conns.length) {
            var next = pointByPid(conns[i + 1].pid);
            if (next !== undefined) {
                direction = G.getBearingTo(pt.lat, pt.lon, next.lat, next.lon);
            }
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

// Distances of the gates of one category with each leg total kept and spread over its gates.
// A leg ends at a known point (turn point or time gate). The organizer sets a rounded distance
// of the leg; the hidden gates in the leg get their share in proportion to the real length, so
// the times at the hidden gates fit the rounded distance. Returns one distance per conn.
function interpolateLegDistances(trk) {
    var conns = trk.conn;
    var result = [];
    var legStart = 0;
    var usedSum = 0; // distance used by the editor since the start
    var knownSum = 0; // rounded distance of the previous known point

    for (var i = 0; i < conns.length; i++) {
        var c = conns[i];
        result.push(c.distance);
        usedSum += (c.distance < 0) ? c.computed_distance : c.distance;

        var flags = (c.flags < 0) ? trk.default_flags : c.flags;
        var known = getFlagsByIndex(0, flags) || getFlagsByIndex(1, flags);
        if (!known) {
            continue;
        }

        // rounding the sum since the start, not each leg, so the rounding errors do not add up
        var target = Math.round(usedSum) - knownSum;
        knownSum = Math.round(usedSum);

        var real = 0;
        var j;
        for (j = legStart; j <= i; j++) {
            real += conns[j].computed_distance;
        }

        if (i > legStart && real > 0) {
            var assigned = 0;
            for (j = legStart; j < i; j++) {
                result[j] = Math.round(conns[j].computed_distance * target / real);
                assigned += result[j];
            }
            result[i] = target - assigned;
        }
        legStart = i + 1;
    }
    return result;
}

// Category dst with the gates and polygons of src. With includePreferences the settings of src
// are copied too. The time at the entry point (preparation_time) is the same for all categories,
// so it is always copied. Fields the editor does not know are kept.
function cloneCategory(src, dst, includePreferences) {
    var result = JSON.parse(JSON.stringify(includePreferences ? src : dst));
    result.name = dst.name;
    if (src.preparation_time !== undefined) {
        result.preparation_time = src.preparation_time;
    }
    result.conn = JSON.parse(JSON.stringify(src.conn));
    result.poly = JSON.parse(JSON.stringify(src.poly));
    return result;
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
