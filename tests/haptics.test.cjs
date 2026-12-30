const test = require("node:test")
const assert = require("node:assert/strict")
const {profile} = require("../quickshell/Services/Input/HapticProfiles.js")

test("haptic profiles respect intensity and device limits", () => {
    assert.equal(profile("focus", 0), null)
    assert.equal(profile("unknown", 100), null)
    assert.equal(profile("confirm", -1), null)
    for (const kind of ["focus", "confirm", "limit"]) {
        const full=profile(kind, 100)
        const half=profile(kind, 50)
        assert.deepEqual(profile(kind, 500), full)
        assert.equal(half.strong, Math.round(full.strong/2))
        assert.equal(half.weak, Math.round(full.weak/2))
        assert.ok(full.strong <= 65535 && full.weak <= 65535)
        assert.ok(full.duration_ms > 0 && full.duration_ms <= 50)
    }
})
