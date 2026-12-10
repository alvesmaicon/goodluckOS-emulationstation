# EmulationStation's gamelist for the ports, as the launcher shows them: the entry's name; the rest from the
# scraper's HOME/ports/gamelist.xml (keyed by that name), with its text from the gamelist in the interface
# language; the entry's description and icon where the scraper has nothing; play counts and favorites from
# EmulationStation's own last one:
#   awk -v media=/home/player/ports -v old=OLD -v scraped=SCRAPED -v local=LOCAL -f gen-ports-gamelist.awk \
#       LIST OLD SCRAPED LOCAL
function unxml(s) {
    gsub(/&lt;/, "<", s); gsub(/&gt;/, ">", s); gsub(/&quot;/, "\"", s); gsub(/&apos;/, "'", s)
    gsub(/&#39;/, "'", s); gsub(/&amp;/, "\\&", s); return s
}
function xml(s) { gsub(/&/, "\\&amp;", s); gsub(/</, "\\&lt;", s); gsub(/>/, "\\&gt;", s); return s }
function q(s,   r, i) {
    r = ""
    while ((i = index(s, "'")) > 0) { r = r substr(s, 1, i - 1) "'\\''"; s = substr(s, i + 1) }
    return "'" r s "'"
}
function dotless(p) { sub(/^\.\//, "", p); return p }
# The tags of one <game> block: names in tn[], text as written in tv[]
function tags(b,   a, e, t, c) {
    nt = 0
    while ((a = index(b, "<")) > 0) {
        b = substr(b, a + 1)
        if ((e = index(b, ">")) == 0) break
        t = substr(b, 1, e - 1); b = substr(b, e + 1)
        if (t ~ /^[\/?!]/ || t ~ /\/$/ || t ~ /^game([ \t]|$)/) continue
        sub(/[ \t].*/, "", t)
        if ((c = index(b, "</" t ">")) == 0) continue
        tn[++nt] = t; tv[nt] = substr(b, 1, c - 1)
        b = substr(b, c + length(t) + 3)
    }
}
function put(name, t, v) {
    if (!((name SUBSEP t) in listed)) { listed[name SUBSEP t] = 1; list[name] = list[name] " " t }
    meta[name SUBSEP t] = v
}
function game(   name, i, t, v) {
    tags(buf)
    for (i = 1; i <= nt; i++) if (tn[i] == "path") name = unxml(dotless(tv[i]))
    if (name == "") return
    for (i = 1; i <= nt; i++) {
        t = tn[i]; v = tv[i]
        if (FILENAME == old) {
            if (t ~ /^(favorite|playcount|lastplayed|gametime|hidden)$/) kept[name] = kept[name] "\t\t<" t ">" v "</" t ">\n"
        } else if (t == "path" || t == "name" || !(name in file)) {
            continue
        } else if (t ~ /^(image|thumbnail|video|marquee|fanart|titleshot|manual|magazine|map|bezel|cartridge|boxart|boxback|wheel|mix|screenshot)$/) {
            # the scraper's pictures sit next to its gamelist; the other language's only fill a gap
            if (FILENAME == local && ((name SUBSEP t) in meta)) continue
            v = unxml(v); if (v !~ /^\//) v = media "/" dotless(v)
            put(name, t, xml(v))
        } else {
            put(name, t, v)
        }
    }
}
BEGIN { FS = "\t"; print "<?xml version=\"1.0\"?>"; print "<gameList>" }
FNR == 1 { inblock = 0 }
FILENAME != old && FILENAME != scraped && FILENAME != local {
    if (NF >= 2) { file[$2] = $1; order[++n] = $2; icon[$2] = $3; about[$2] = $4 }
    next
}
!inblock && /<game([ \t>]|$)/ { inblock = 1; buf = "" }
inblock {
    buf = buf $0 "\n"
    if (index($0, "</game>")) { game(); inblock = 0 }
}
END {
    for (i = 1; i <= n; i++) {
        name = order[i]; f = file[name]; k = name SUBSEP
        if (!((k "desc") in meta) && about[name] != "") put(name, "desc", xml(about[name]))
        if ((k "image") in meta && system("[ -f " q(unxml(meta[k "image"])) " ]") != 0) delete meta[k "image"]
        if (!((k "image") in meta) && icon[name] != "") put(name, "image", xml(icon[name]))
        print "\t<game>"
        print "\t\t<path>./" xml(f) ".sh</path>"
        print "\t\t<name>" xml(name) "</name>"
        m = split(substr(list[name], 2), ts, " ")
        for (j = 1; j <= m; j++) if ((k ts[j]) in meta) print "\t\t<" ts[j] ">" meta[k ts[j]] "</" ts[j] ">"
        printf "%s", kept[f ".sh"]
        print "\t</game>"
    }
    print "</gameList>"
}
