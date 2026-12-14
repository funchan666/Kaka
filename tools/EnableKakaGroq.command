#!/bin/zsh -f
# Explicit one-time import for an already installed Kaka Debug simulator build.
unsetopt XTRACE VERBOSE
set -eu
export PATH=/usr/bin:/bin:/usr/sbin:/sbin

fail() {
    print -u2 -- "$1"
    exit 1
}

bundle='im.seex.lobo'
udidPattern='^[0-9A-Fa-f-]{36}$'
keyPattern='^gsk_[A-Za-z0-9_-]{30,200}$'
device="$(xcrun simctl list devices booted | awk -F '[()]' '/\(Booted\)/ {print $(NF-3)}')"
[[ "$device" =~ $udidPattern ]] || fail '请只保留一个已启动的 iPhone 模拟器，然后重新打开本脚本。'
app="$(xcrun simctl get_app_container "$device" "$bundle" app 2>/dev/null)" ||
    fail '请先在该模拟器上通过 Xcode 安装 Kaka 的 Debug 版本。'
[[ "$app" == */Kaka.app && -f "$app/Kaka" ]] || fail '未找到 Kaka。'
# Modern Xcode places Debug Swift code in a separate dylib.
if ! grep -aFq 'KAKA_VERSE_IMPORT' "$app/Kaka" &&
   ! grep -aFq 'KAKA_VERSE_IMPORT' "$app/Kaka.debug.dylib" 2>/dev/null; then
    fail '当前版本未启用 Groq 本机导入，请先在 Xcode 中运行新版 Debug。'
fi

print '此操作将重新打开模拟器中的 Kaka。请先保存草稿并退出通话。'
read -r '?按回车继续，按 Ctrl+C 取消。'
# Do not export to the parent shell, pass as command-line text or write into a scheme.
key="$(security find-generic-password -s 'Kaka Verse - Groq' -a GROQ_API_KEY -w)" ||
    fail '无法从登录钥匙串读取 Kaka Verse - Groq。'
[[ "$key" =~ $keyPattern ]] || fail '密钥格式不正确，请检查钥匙串条目。'
SIMCTL_CHILD_KAKA_VERSE_IMPORT="$key" xcrun simctl launch --terminate-running-process "$device" "$bundle" >/dev/null 2>&1 ||
    fail '未能重新打开 Kaka，请确认模拟器仍在运行。'
unset key
print 'Kaka 已重新打开。请用自己的账号生成一次歌词，再退出 App。'
