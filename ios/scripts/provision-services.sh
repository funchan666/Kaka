#!/bin/sh
# Xcode runs this before code signing. A shared credential in an app is extractable.
set +x
set -eu
umask 077

source_path="$SRCROOT/Kaka/KakaService.private.json"
resources="$TARGET_BUILD_DIR/${UNLOCALIZED_RESOURCES_FOLDER_PATH%/}"
case "$resources" in
    /*.app) ;;
    *) echo "error: Expected the Kaka app resources directory." >&2; exit 1 ;;
esac

# Do not retain credentials from an earlier build if a configuration is removed.
/bin/rm -f "$resources/KakaVerse.key"
if [ ! -f "$source_path" ]; then
    /bin/rm -f "$resources/KakaService.private.json"
    exit 0
fi
/bin/mkdir -p "$resources"
/usr/bin/install -m 600 "$source_path" "$resources/KakaService.private.json"

# Only the Kaka-specific entry is eligible. Never print it or pass it as a process argument.
if key="$(/usr/bin/security find-generic-password -s 'Kaka Verse - Groq' -a GROQ_API_KEY -w 2>/dev/null)"; then
    case "$key" in
        *[!a-zA-Z0-9_-]*) ;;
        gsk_*)
            if [ "${#key}" -ge 34 ] && [ "${#key}" -le 204 ]; then
                printf '%s' "$key" > "$resources/KakaVerse.key"
                exit 0
            fi
            ;;
    esac
fi
echo "warning: Kaka Verse - Groq is unavailable or invalid in Keychain. Verse generation is disabled for this build." >&2
