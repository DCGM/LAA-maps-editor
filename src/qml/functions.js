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
