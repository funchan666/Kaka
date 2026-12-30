#!/bin/sh
set +x
set -eu
umask 077

source_path="$SRCROOT/Kaka/KakaService.private.json"
resources="$TARGET_BUILD_DIR/${UNLOCALIZED_RESOURCES_FOLDER_PATH%/}"
case "$resources" in
    /*.app) ;;
    *) echo "error: Expected the Kaka app resources directory." >&2; exit 1 ;;
esac

/bin/rm -f "$resources/KakaVerse.key" "$resources/KakaService.private.json"
if [ ! -f "$source_path" ]; then
    exit 0
fi
relay="$(/usr/bin/plutil -extract relayURL raw -expect string -o - "$source_path")"
public_key="$(/usr/bin/plutil -extract publishableKey raw -expect string -o - "$source_path")"
scope="$(/usr/bin/plutil -extract scope raw -expect string -o - "$source_path")"
export LC_ALL=C
case "$relay$public_key$scope" in
    *[!a-zA-Z0-9_:/.-]*) echo "error: Invalid Vava bootstrap characters." >&2; exit 1 ;;
esac
if [ "$relay" != "https://jkabpqpnbskzhwchzplu.supabase.co/functions/v1/vava-gateway" ] ||
   ! printf '%s\n' "$public_key" | /usr/bin/grep -Eq '^sb_publishable_[A-Za-z0-9_-]{25,}$' ||
   ! printf '%s\n' "$scope" | /usr/bin/grep -Eq '^[a-f0-9]{64}$'; then
    echo "error: Invalid Vava gateway configuration." >&2
    exit 1
fi
/bin/mkdir -p "$resources"
printf '{"relayURL":"%s","publishableKey":"%s","scope":"%s"}\n' \
    "$relay" "$public_key" "$scope" > "$resources/KakaService.private.json"
