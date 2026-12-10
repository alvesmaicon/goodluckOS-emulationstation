# apps.puppy's [ARCHIVE] sections as EmulationStation systems, one for each ROM folder that exists:
#   awk [-v ports=DIR] [-v folders="<the theme's folders>"] -f gen-systems.awk /usr/share/puppy/apps.puppy \
#       /home/player/apps.puppy > es_systems.cfg
function xml(s) { gsub(/&/, "\\&amp;", s); gsub(/</, "\\&lt;", s); gsub(/>/, "\\&gt;", s); return s }
# A ROM folder named otherwise than the themes' system: the first name the theme in use has
function themed(t,   c, n, i) {
    if (t in has || !(t in alias)) return t
    n = split(alias[t], c, " ")
    for (i = 1; i <= n; i++) if (c[i] in has) return c[i]
    return c[1]
}
function flush(   n, i, dirs, d, name, theme, full, exts, e, m, j, cmd) {
    if (kind != "ARCHIVE" || v["COMMAND"] == "" || v["ENTRY_DIRECTORIES"] == "") return
    m = split(v["ENTRY_EXTENSIONS"], e, ";"); exts = ""
    for (j = 1; j <= m; j++) if (e[j] != "") exts = exts " ." tolower(e[j]) " ." toupper(e[j])
    cmd = v["COMMAND"]; gsub(/%s/, "%ROM%", cmd)
    n = split(v["ENTRY_DIRECTORIES"], dirs, ";")
    for (i = 1; i <= n; i++) {
        d = dirs[i]
        if (d == "" || system("[ -d '" d "' ]") != 0) continue
        theme = d; sub(/.*\//, "", theme)
        name = theme; full = v["NAME"]; theme = themed(theme)
        if (d ~ /^\/media\//) { name = name "-card2"; full = full " (2nd card)" }
        if (name in done) continue
        done[name] = 1
        print "  <system>"
        print "    <name>" xml(name) "</name>"
        print "    <fullname>" xml(full) "</fullname>"
        print "    <path>" xml(d) "</path>"
        print "    <extension>" xml(substr(exts, 2)) "</extension>"
        print "    <command>" xml(cmd) "</command>"
        print "    <platform>" xml(theme) "</platform>"
        print "    <theme>" xml(theme) "</theme>"
        print "  </system>"
    }
}
BEGIN {
    m = split(folders, f, "\n"); for (i = 1; i <= m; i++) has[f[i]] = 1
    alias["sms"] = "mastersystem"; alias["gg"] = "gamegear"; alias["md"] = "megadrive"; alias["pce"] = "pcengine"
    alias["ps1"] = "psx"; alias["fbneo"] = "fbneo fbn fba"; alias["videos"] = "vhs"
    print "<?xml version=\"1.0\"?>"; print "<systemList>"
}
/^\[/ { flush(); kind = substr($0, 2, index($0, "]") - 2); split("", v); next }
/^#/ { next }
/=/ { k = toupper(substr($0, 1, index($0, "=") - 1)); v[k] = substr($0, index($0, "=") + 1) }
END {
    flush()
    # The launcher's Games tab (gen-ports.awk), when it has any
    if (ports != "") {
        print "  <system>"
        print "    <name>ports</name>"
        print "    <fullname>Ports</fullname>"
        print "    <path>" xml(ports) "</path>"
        print "    <extension>.sh</extension>"
        print "    <command>sh %ROM%</command>"
        print "    <platform>ports</platform>"
        print "    <theme>ports</theme>"
        print "  </system>"
    }
    print "</systemList>"
}
