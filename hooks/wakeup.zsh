#!/bin/zsh

# Clash may re-apply its saved proxy state while the session wakes.
# Retry after a short delay, then record the actual resulting state.
# VPNNap: skip automatic disconnect when paused.
[[ -e "$HOME/.clash-sleep-disconnect.disabled" ]] && exit 0

log_file="$HOME/.clash-sleep-disconnect.log"
printf '%s wake event; retrying disconnect\n' "$(date '+%Y-%m-%d %H:%M:%S%z')" >> "$log_file"
(
  /bin/sleep 5
  [[ -e "$HOME/.clash-sleep-disconnect.disabled" ]] && exit 0
  verge_config="$HOME/Library/Application Support/io.github.clash-verge-rev.clash-verge-rev/verge.yaml"
  system_proxy_enabled=$(/usr/bin/awk '$1 == "enable_system_proxy:" {print $2; exit}' "$verge_config")
  tun_enabled=$(/usr/bin/awk '$1 == "enable_tun_mode:" {print $2; exit}' "$verge_config")
  if [[ "$system_proxy_enabled" == "true" ]]; then
    /usr/bin/osascript -e 'tell application "System Events" to keystroke "u" using {command down}' >> "$log_file" 2>&1
    printf 'wake UI System Proxy shortcut exit=%s\n' "$?" >> "$log_file"
    /bin/sleep 1
  fi
  if [[ "$tun_enabled" == "true" ]]; then
    /usr/bin/osascript -e 'tell application "System Events" to keystroke "t" using {command down}' >> "$log_file" 2>&1
    printf 'wake UI TUN shortcut exit=%s\n' "$?" >> "$log_file"
    /bin/sleep 1
  fi
  for subcommand in setwebproxystate setsecurewebproxystate setsocksfirewallproxystate; do
    /usr/sbin/networksetup "$subcommand" "Wi-Fi" off >> "$log_file" 2>&1
    printf '%s wake_retry_exit=%s\n' "$subcommand" "$?" >> "$log_file"
  done
  socket="/tmp/verge/verge-mihomo.sock"
  if [[ -S "$socket" ]]; then
    /usr/bin/curl --silent --show-error --max-time 5 \
      --unix-socket "$socket" \
      -X PATCH "http://localhost/configs" \
      -H 'Content-Type: application/json' \
      --data '{"tun":{"enable":false}}' >/dev/null 2>>"$log_file"
    printf 'wake_retry_tun_curl_exit=%s\n' "$?" >> "$log_file"
  fi
  printf 'post-wake proxy states: ' >> "$log_file"
  /usr/sbin/networksetup -getwebproxy "Wi-Fi" 2>&1 | /usr/bin/grep '^Enabled:' | /usr/bin/tr '\n' ' ' >> "$log_file"
  /usr/sbin/networksetup -getsecurewebproxy "Wi-Fi" 2>&1 | /usr/bin/grep '^Enabled:' | /usr/bin/tr '\n' ' ' >> "$log_file"
  /usr/sbin/networksetup -getsocksfirewallproxy "Wi-Fi" 2>&1 | /usr/bin/grep '^Enabled:' | /usr/bin/tr '\n' ' ' >> "$log_file"
  printf '\n' >> "$log_file"
) &
