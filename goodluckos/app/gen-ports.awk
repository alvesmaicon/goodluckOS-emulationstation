# The launcher's Games tab as EmulationStation's ports: a launcher script each in `out`, and one line each
# on stdout (file, name, icon, description, tab-separated). The files come in the launcher's order, so the
# same entry (category and name) defined twice keeps the last one, as in the launcher:
#   awk -v out=DIR -v lang=PT-BR -f gen-ports.awk /usr/share/puppy/apps.puppy /home/player/apps.puppy ...
function trim(s) { sub(/^[ \t\r]+/, "", s); sub(/[ \t\r]+$/, "", s); return s }
function q(s,   r, i) {
    r = ""
    while ((i = index(s, "'")) > 0) { r = r substr(s, 1, i - 1) "'\\''"; s = substr(s, i + 1) }
    return "'" r s "'"
}
function get(k) { return (k in kv) ? kv[k] : "" }
function localized(k) {
    if (lang != "" && ((k "_" lang) in kv)) return kv[k "_" lang]
    if (short != "" && ((k "_" short) in kv)) return kv[k "_" short]
    return get(k)
}
function flush(   cat, name, cmd, icon, hide, key) {
    if (section == "ENTRY") {
        cat = get("CATEGORY")
        if (cat == "") cat = installed ? "Apps" : "Applications"
        if (installed && cat == "System") cat = "Apps"
        name = get("NAME"); cmd = get("COMMAND"); icon = get("ICON"); hide = get("HIDE_IF_EXISTS")
        if (name != "" && cmd != "" && (hide == "" || system("[ -e " q(hide) " ]") != 0)) {
            # An installed app runs in its own folder, as the launcher runs it
            if (installed) {
                cmd = "cd " q(dir) " && " cmd
                if (icon != "" && icon !~ /^\//) icon = dir "/" icon
            }
            key = cat SUBSEP name
            if (!(key in category)) order[++n] = key
            category[key] = cat; title[key] = name; command[key] = cmd; image[key] = icon
            desc[key] = localized("DESCRIPTION"); terminal[key] = get("TERMINAL") != ""
        }
    }
    split("", kv)
}
BEGIN { short = lang; sub(/-.*/, "", short); if (short == lang) short = "" }
FNR == 1 {
    flush(); section = ""
    installed = FILENAME ~ /^\/home\/player\/apps\/[^\/]+\/app\.puppy$/
    dir = FILENAME; sub(/\/[^\/]*$/, "", dir)
}
{ line = trim($0) }
line == "" || line ~ /^[#;]/ { next }
line ~ /^\[.*\]$/ { flush(); section = toupper(trim(substr(line, 2, length(line) - 2))); next }
index(line, "=") { kv[toupper(trim(substr(line, 1, index(line, "=") - 1)))] = trim(substr(line, index(line, "=") + 1)) }
END {
    flush()
    for (i = 1; i <= n; i++) {
        key = order[i]
        if (category[key] != "Games" || terminal[key]) continue
        # FAT has no room for these characters in a file name
        f = title[key]; gsub(/:/, " -", f); gsub(/[\/\\*?"<>|\t]/, "_", f); sub(/[. ]+$/, "", f)
        if (f == "") f = "port"
        while (f in used) f = f "_"
        used[f] = 1
        path = out "/" f ".sh"
        printf "#!/bin/sh\n# %s, from goodluckOS's Games tab\ncd /home/player || exit\n%s\n", title[key], command[key] > path
        close(path)
        printf "%s\t%s\t%s\t%s\n", f, title[key], image[key], desc[key]
    }
}
