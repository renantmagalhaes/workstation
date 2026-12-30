.pragma library

// Formatting helpers shared by the system page tabs. Colours are passed in so
// this stays a plain library with no Theme dependency.

function tempText(celsius) {
    return celsius === null || celsius === undefined ? "--" : Math.round(celsius) + "°";
}

function dayNameFromDate(dateStr) {
    if (!dateStr) return "";
    const parts = dateStr.split("-");
    if (parts.length < 3) return dateStr;
    const d = new Date(parts[0], parts[1] - 1, parts[2]);
    return d.toLocaleDateString(Qt.locale(), "ddd");
}
