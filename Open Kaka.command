#!/bin/sh
set -eu
cd "$(dirname "$0")/ios"

if [ ! -f Pods/Pods.xcodeproj/project.pbxproj ] || ! /usr/bin/cmp -s Podfile.lock Pods/Manifest.lock; then
    echo 'Kaka 的 Pods 缺失或与锁文件不一致。请在仓库根目录执行 bundle exec pod install --project-directory=ios。' >&2
    exit 1
fi

exec /usr/bin/open -a Xcode "$PWD/Kaka.xcworkspace"
