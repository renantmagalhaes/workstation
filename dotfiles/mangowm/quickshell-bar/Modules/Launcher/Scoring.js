.pragma library

// Fuzzy-ish relevance scores for launcher search. Higher is better, 0 means
// "no match". An empty query matches everything with a neutral score.

function subsequence(haystack, query) {
    let qi = 0;
    for (let i = 0; i < haystack.length && qi < query.length; i++) {
        if (haystack[i] === query[qi]) qi++;
    }
    return qi === query.length;
}

function anyWordStartsWith(text, query) {
    const words = text.split(/[\s\-_\/]+/);
    for (let i = 0; i < words.length; i++) {
        if (words[i].startsWith(query)) return true;
    }
    return false;
}

function scoreWindow(win, query) {
    if (!query) return 1;
    const title = (win.title || "").toLowerCase();
    const appid = (win.appid || "").toLowerCase();
    if (title === query) return 1000;
    if (title.startsWith(query)) return 500;
    if (appid.startsWith(query)) return 400;
    if (anyWordStartsWith(title, query)) return 300;
    if (title.includes(query)) return 200;
    if (appid.includes(query)) return 150;
    if (subsequence(title, query)) return 30;
    return 0;
}

function scoreApp(app, query) {
    if (!query) return 1;
    const name = (app.name || "").toLowerCase();
    const generic = (app.genericName || "").toLowerCase();
    const comment = (app.comment || "").toLowerCase();
    const id = (app.id || "").toLowerCase();
    const keywords = (app.keywords || []).join(" ").toLowerCase();

    if (name === query) return 1000;
    if (name.startsWith(query)) return 500;
    if (id.startsWith(query)) return 400;
    if (anyWordStartsWith(name, query)) return 300;
    if (generic.startsWith(query)) return 250;
    if (name.includes(query)) return 200;
    if (generic.includes(query)) return 150;
    if (keywords.includes(query)) return 100;
    if (comment.includes(query)) return 80;
    if (id.includes(query)) return 50;
    if (subsequence(name, query)) return 30;
    return 0;
}
