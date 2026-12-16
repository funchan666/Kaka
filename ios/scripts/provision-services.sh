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

# Clear stale outputs before validating the online bootstrap.
/bin/rm -f "$resources/KakaVerse.key" "$resources/KakaService.private.json"
if [ ! -f "$source_path" ]; then
    exit 0
fi
# Never copy the source file wholesale. Older configurations contained gateway secrets.
relay="$(/usr/bin/plutil -extract relayURL raw -expect string -o - "$source_path")"
public_key="$(/usr/bin/plutil -extract publishableKey raw -expect string -o - "$source_path")"
scope="$(/usr/bin/plutil -extract scope raw -expect string -o - "$source_path")"
export LC_ALL=C
case "$relay$public_key$scope" in
    *[!a-zA-Z0-9_:/.-]*) echo "error: Invalid Vava bootstrap characters." >&2; exit 1 ;;
esac
if ! printf '%s\n' "$relay" | /usr/bin/grep -Eq '^https://[a-z0-9]+[.]supabase[.]co/functions/v1/vava-gateway$' ||
   ! printf '%s\n' "$public_key" | /usr/bin/grep -Eq '^sb_publishable_[A-Za-z0-9_-]{25,}$' ||
   ! printf '%s\n' "$scope" | /usr/bin/grep -Eq '^[a-f0-9]{64}$'; then
    echo "error: Invalid Vava gateway configuration." >&2
    exit 1
fi
/bin/mkdir -p "$resources"
printf '{"relayURL":"%s","publishableKey":"%s","scope":"%s"}\n' \
    "$relay" "$public_key" "$scope" > "$resources/KakaService.private.json"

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
