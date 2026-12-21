.pragma library

// Map named UI roles only. Callers must never pass colors from a user's artwork,
// editable swatches or exports through this palette.
function color(night, source, role) {
    if (!night || typeof source !== "string" || source.charAt(0) !== "#") return source
    const a = source.length === 9 ? source.slice(1,3) : ""
    const x = source.slice(source.length - 6)
    const r = parseInt(x.slice(0,2),16) / 255
    const g = parseInt(x.slice(2,4),16) / 255
    const b = parseInt(x.slice(4,6),16) / 255
    const lum = .24*r + .60*g + .16*b
    const rose = r - b > .24 && g < r*.74
    const metal = r-b > .23 && g >= r*.68
    const green = g-r > .08 && g-b > .09
    const cooling = .72*r + .20*g + .08*b
    function blend(first, second, t) {
        const color = (n) => Math.round(n).toString(16).padStart(2,"0")
        const h = Math.max(0,Math.min(1,t))
        return "#" + a + color(first[0]*(1-h)+second[0]*h) +
             color(first[1]*(1-h)+second[1]*h) + color(first[2]*(1-h)+second[2]*h)
    }
    if (role === "accent") {
        if (green) return "#" + a + "8fc2b5"
        if (metal) return "#" + a + "c2a8b8"
        return blend([161,145,194],[210,160,191],r*.72)
    }
    if (role === "ink") {
        if (lum > .76) return "#" + a + "ece7f6"
        if (green) return "#" + a + "9bcdbb"
        if (metal) return "#" + a + "d4b8c5"
        if (rose) return blend([202,168,205],[225,191,211],lum)
        return blend([235,231,246],[177,169,200],lum / .79)
    }
    if (role === "edge") {
        if (metal) return blend([103,86,115],[157,133,156],lum)
        if (green) return "#" + a + "6f9d96"
        if (rose) return blend([80,67,103],[136,112,143],cooling)
        return blend([70,65,98],[110,101,140],Math.max(0,(.94-lum)*1.25))
    }
    if (role === "material") {
        if (metal) return blend([77,65,94],[128,108,132],lum)
        if (rose) return blend([71,57,90],[107,80,113],cooling)
        return blend([36,37,60],[67,61,92],lum)
    }
    if (green) return blend([37,69,72],[62,102,100],lum)
    if (lum >= .70) {
        if (metal) return blend([62,52,77],[36,37,60],(lum-.70)/.30)
        return blend([49,44,69],[29,31,51],(lum-.70)/.30)
    }
    if (rose && r > .53) return blend([57,46,76],[94,69,105],cooling)
    if (metal) return blend([56,46,71],[95,75,105],lum)
    return blend([20,22,38],[61,54,84],lum / .70)
}
