#!/bin/sh
set -eu
cd "$(dirname "$0")/ios"

if [ ! -f Pods/Pods.xcodeproj/project.pbxproj ] || ! /usr/bin/cmp -s Podfile.lock Pods/Manifest.lock; then
    echo 'Missing or outdated Pods. Run bundle exec pod install --project-directory=ios from the repository root.' >&2
    exit 1
fi

exec /usr/bin/open -a Xcode "$PWD/Kaka.xcworkspace"
