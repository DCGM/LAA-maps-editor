#!/bin/bash
# Write one HTML page with all screenshots embedded, so CI can show them without downloading a zip.
# Usage: screenshots-html.sh SCREENSHOT_DIR OUTPUT_HTML TITLE
set -e

function main() {
    local dir=$1
    local out=$2
    local title=$3
    local png

    {
        echo "<!doctype html><meta charset=\"utf-8\"><title>$title</title>"
        echo "<style>body{font-family:sans-serif;background:#eee}figure{display:inline-block;margin:8px;vertical-align:top}"
        echo "img{max-width:640px;border:1px solid #888;background:#fff}figcaption{font-weight:bold}</style>"
        echo "<h1>$title</h1>"
        for png in "$dir"/*.png; do
            [ -e "$png" ] || continue
            echo "<figure><figcaption>$(basename "$png" .png)</figcaption>"
            echo "<img src=\"data:image/png;base64,$(base64 -w0 "$png")\"></figure>"
        done
    } > "$out"
}

main "$@"
