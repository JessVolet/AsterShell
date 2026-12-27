
var name = "V-Shell"
var creator = "JoseV."
var version = "0.1.0"
var repository = "JessVolet/AsterShell"

function versionParts(value) {
    var match = /^v?(\d+)\.(\d+)\.(\d+)$/.exec(String(value || "").trim())
    return match ? [Number(match[1]), Number(match[2]), Number(match[3])] : null
}

function compareVersions(a, b) {
    var left=versionParts(a), right=versionParts(b)
    if (!left || !right) return null
    for (var i=0; i<3; ++i) {
        if (left[i] > right[i]) return 1
        if (left[i] < right[i]) return -1
    }
    return 0
}

if (typeof module !== "undefined") module.exports={name,creator,version,repository,versionParts,compareVersions}
