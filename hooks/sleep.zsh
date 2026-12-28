#!/bin/zsh

# Disconnect Clash Verge routing before macOS enters sleep.
# This script is intentionally only invoked by SleepWatcher; it is not run at install time.
set -u

# VPNNap: skip automatic disconnect when paused.
[[ -e "$HOME/.clash-sleep-disconnect.disabled" ]] && exit 0

log_file="$HOME/.clash-sleep-disconnect.log"
printf '%s sleep event\n' "$(date '+%Y-%m-%d %H:%M:%S%z')" >> "$log_file"

# Ask Clash Verge itself to update both UI switches first.
# The configured global hotkeys are Cmd+U (System Proxy) and Cmd+T (TUN).
verge_config="$HOME/Library/Application Support/io.github.clash-verge-rev.clash-verge-rev/verge.yaml"
system_proxy_enabled=$(/usr/bin/awk '$1 == "enable_system_proxy:" {print $2; exit}' "$verge_config")
tun_enabled=$(/usr/bin/awk '$1 == "enable_tun_mode:" {print $2; exit}' "$verge_config")
if [[ "$system_proxy_enabled" == "true" ]]; then
  /usr/bin/osascript -e 'tell application "System Events" to keystroke "u" using {command down}' >> "$log_file" 2>&1
  printf 'UI System Proxy shortcut exit=%s\n' "$?" >> "$log_file"
  /bin/sleep 1
fi
if [[ "$tun_enabled" == "true" ]]; then
  /usr/bin/osascript -e 'tell application "System Events" to keystroke "t" using {command down}' >> "$log_file" 2>&1
  printf 'UI TUN shortcut exit=%s\n' "$?" >> "$log_file"
  /bin/sleep 1
fi

# Disable the three macOS proxy slots used by Clash's System Proxy mode.
for subcommand in setwebproxystate setsecurewebproxystate setsocksfirewallproxystate; do
  /usr/sbin/networksetup "$subcommand" "Wi-Fi" off >> "$log_file" 2>&1
  printf '%s exit=%s\n' "$subcommand" "$?" >> "$log_file"
done

# Disable Mihomo TUN through Clash Verge's existing Unix control socket.
socket="/tmp/verge/verge-mihomo.sock"
if [[ -S "$socket" ]]; then
  response=$(/usr/bin/curl --silent --show-error --max-time 5 \
    --unix-socket "$socket" \
    -X PATCH "http://localhost/configs" \
    -H 'Content-Type: application/json' \
    --data '{"tun":{"enable":false}}' 2>&1)
  curl_status=$?
  printf 'TUN curl_exit=%s response=%s\n' "$curl_status" "${response:-<empty>}" >> "$log_file"
else
  printf 'TUN socket unavailable: %s\n' "$socket" >> "$log_file"
fi

printf 'post-sleep proxy states: ' >> "$log_file"
/usr/sbin/networksetup -getwebproxy "Wi-Fi" 2>&1 | /usr/bin/grep '^Enabled:' | /usr/bin/tr '\n' ' ' >> "$log_file"
/usr/sbin/networksetup -getsecurewebproxy "Wi-Fi" 2>&1 | /usr/bin/grep '^Enabled:' | /usr/bin/tr '\n' ' ' >> "$log_file"
/usr/sbin/networksetup -getsocksfirewallproxy "Wi-Fi" 2>&1 | /usr/bin/grep '^Enabled:' | /usr/bin/tr '\n' ' ' >> "$log_file"
printf '\n' >> "$log_file"
