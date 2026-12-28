#!/bin/zsh
# Opt-in only. Never launch SleepWatcher or run a hook during installation.
set -eu
setopt NO_CLOBBER
umask 077
cd "$(dirname "$0")"
if (( EUID == 0 )); then
  print -u2 '请用当前登录用户运行，无需 sudo。'
  exit 1
fi
for name in sleep wakeup; do
  if [[ -e "$HOME/.$name" || -L "$HOME/.$name" ]]; then
    print -u2 "检测到 ~/.$name，未安装任何脚本。请先备份并手动合并。"
    exit 1
  fi
  /bin/zsh -f -o NO_BG_NICE -n "$name.zsh"
done
for name in sleep wakeup; do
  /bin/cat "$name.zsh" > "$HOME/.$name"
  /bin/chmod 700 "$HOME/.$name"
done
print '已安装 ~/.sleep 与 ~/.wakeup。请确认 SleepWatcher 以当前用户启动。'
