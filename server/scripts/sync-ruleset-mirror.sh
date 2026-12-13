#!/bin/sh
# Sync per-category .mrs rule sets from MetaCubeX/meta-rules-dat into
# the getbesthubs.com mirror. Clients fetch
# https://aaa.getbesthubs.com/ruleset/geo/<kind>/<category>.mrs instead
# of GitHub, which is unreliable from mainland networks.
#
# Usage: sync-ruleset-mirror.sh [target-dir]
# Default target: /var/www/getbesthubs/ruleset
# Run from cron/systemd-timer twice a day; upstream rebuilds daily.
set -eu

TARGET="${1:-/var/www/getbesthubs/ruleset}"
UPSTREAM="https://raw.githubusercontent.com/MetaCubeX/meta-rules-dat/meta/geo"

GEOSITE_CATEGORIES="cn private geolocation-!cn google youtube telegram github microsoft apple netflix category-ai-!cn"
GEOIP_CATEGORIES="cn private telegram"

mkdir -p "$TARGET/geo/geosite" "$TARGET/geo/geoip"
MANIFEST="$TARGET/manifest.json"
TMP_MANIFEST="$(mktemp)"
trap 'rm -f "$TMP_MANIFEST"' EXIT
printf '{\n  "synced_at": "%s",\n  "files": {\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)" > "$TMP_MANIFEST"
FIRST=1
FAILED=0

sync_one() {
    kind="$1"
    category="$2"
    url="$UPSTREAM/$kind/$category.mrs"
    dest="$TARGET/geo/$kind/$category.mrs"
    tmp="$dest.tmp.$$"
    if ! curl -fsSL --retry 3 --connect-timeout 15 --max-time 120 \
            -o "$tmp" "$url"; then
        echo "WARN: fetch failed $url" >&2
        rm -f "$tmp"
        # cn is load-bearing (domestic direct); anything else may
        # simply not exist upstream under that name.
        [ "$category" = "cn" ] && FAILED=1
        return 0
    fi
    size="$(stat -c%s "$tmp")"
    magic="$(head -c4 "$tmp" | od -An -tx1 | tr -d ' \n')"
    # .mrs payloads are zstd frames (magic 28b52ffd).
    if [ "$size" -lt 1024 ] || [ "$magic" != "28b52ffd" ]; then
        echo "WARN: invalid .mrs $url size=$size magic=$magic" >&2
        rm -f "$tmp"
        [ "$category" = "cn" ] && FAILED=1
        return 0
    fi
    mv "$tmp" "$dest"
    sha="$(sha256sum "$dest" | cut -d' ' -f1)"
    [ "$FIRST" -eq 1 ] || printf ',\n' >> "$TMP_MANIFEST"
    FIRST=0
    printf '    "geo/%s/%s.mrs": {"sha256": "%s", "size": %s}' \
        "$kind" "$category" "$sha" "$size" >> "$TMP_MANIFEST"
    echo "OK geo/$kind/$category.mrs $size bytes"
}

for category in $GEOSITE_CATEGORIES; do
    sync_one geosite "$category"
done
for category in $GEOIP_CATEGORIES; do
    sync_one geoip "$category"
done

printf '\n  }\n}\n' >> "$TMP_MANIFEST"
mv "$TMP_MANIFEST" "$MANIFEST"
trap - EXIT
exit "$FAILED"
