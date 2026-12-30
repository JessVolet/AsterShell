// Keyboard rows use weighted widths so controller focus follows the visual keys.
function text(value, weight) { return { label: value, text: value, weight: weight || 1 } }
function action(label, name, weight) { return { label: label, action: name, weight: weight || 1 } }
function letters(s) { return Array.from(s).map(function(c) { return text(c) }) }
function rows(page, shifted) {
    var top, middle, lower
    if (page === 0) {
        top = letters("qwertyuiop")
        middle = letters("asdfghjklñ")
        lower = letters("zxcvbnm")
    } else if (page === 1) {
        top = letters("1234567890")
        middle = letters("@#$%&-+()")
        lower = letters("!?\"':;/")
    } else {
        top = letters("áéíóúüñ¿¡")
        middle = letters("àèìòùâê")
        lower = letters("çäëïö")
    }
    if (shifted && page !== 1) {
        ;[top, middle, lower].forEach(function(row) {
            row.forEach(function(key) { key.text = key.text.toUpperCase(); key.label = key.text })
        })
    }
    return [
        top,
        middle,
        [action("⇧", "shift", 1.5)].concat(lower, [action("⌫", "backspace", 1.5)]),
        [action(page === 0 ? "123" : "ABC", "page", 1.6), text(",", 1),
         action("Espacio", "space", 5), text(".", 1), action("Intro", "enter", 1.8)]
    ]
}
function center(row, index) {
    var total = 0, before = 0
    for (var i = 0; i < row.length; i++) {
        var weight = row[i].weight || 1
        if (i < index) before += weight
        total += weight
    }
    return total ? (before + (row[index].weight || 1) / 2) / total : 0
}
function move(layout, row, col, dx, dy) {
    if (!layout.length) return [0, 0]
    if (dy) {
        var next = Math.max(0, Math.min(layout.length - 1, row + dy))
        var x = center(layout[row], col), best = 0, distance = Infinity
        for (var i = 0; i < layout[next].length; i++) {
            var d = Math.abs(center(layout[next], i) - x)
            if (d < distance) { distance = d; best = i }
        }
        return [next, best]
    }
    return [row, Math.max(0, Math.min(layout[row].length - 1, col + dx))]
}
if (typeof module !== "undefined") module.exports = { rows: rows, center: center, move: move }
