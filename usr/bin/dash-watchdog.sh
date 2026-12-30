#!/bin/sh

CFG="/etc/dash-watchdog.json"
STATE="/tmp/dash_watchdog_state.json"
LOG="/tmp/dash_watchdog.log"
MAX_LOG=80

log_msg() {
	local ts
	ts=$(date "+%Y-%m-%d %H:%M:%S")
	printf '[%s] %s\n' "$ts" "$1" >> "$LOG"
	if [ -f "$LOG" ]; then
		local lines
		lines=$(wc -l < "$LOG" 2>/dev/null || echo 0)
		if [ "$lines" -gt "$MAX_LOG" ]; then
			tail -n 50 "$LOG" > "${LOG}.tmp" && mv "${LOG}.tmp" "$LOG"
		fi
	fi
}

read_cfg_val() {
	jsonfilter -i "$CFG" -e "@.$1" 2>/dev/null
}

write_state() {
	local st="$1" ms="$2" host="$3" fail_s="$4" limit_s="$5" last_ok="$6"
	local now
	now=$(date +%s)
	[ -z "$ms" ] && ms="null"
	[ -z "$last_ok" ] && last_ok="0"
	printf '{"running":true,"status":"%s","last_check":%s,"last_ok":%s,"last_ms":%s,"last_host":"%s","fail_sec":%s,"limit_sec":%s}\n' \
		"$st" "$now" "$last_ok" "$ms" "$host" "$fail_s" "$limit_s" > "${STATE}.tmp" && mv "${STATE}.tmp" "$STATE"
}

fail_since=0
last_ok=0
log_msg "Watchdog khởi động"

while true; do
	if [ ! -s "$CFG" ]; then
		printf '{"enabled":true,"timeout_min":5,"interval_sec":30,"hosts":"1.1.1.1 8.8.8.8","startup_delay_sec":120,"action":"reboot"}\n' > "$CFG"
	fi

	enabled=$(read_cfg_val enabled)
	timeout_min=$(read_cfg_val timeout_min)
	interval_sec=$(read_cfg_val interval_sec)
	hosts=$(read_cfg_val hosts)
	startup_delay=$(read_cfg_val startup_delay_sec)
	action=$(read_cfg_val action)

	case "$timeout_min" in ''|*[!0-9]*) timeout_min=5 ;; esac
	[ "$timeout_min" -lt 1 ] && timeout_min=1
	case "$interval_sec" in ''|*[!0-9]*) interval_sec=30 ;; esac
	[ "$interval_sec" -lt 10 ] && interval_sec=10
	case "$startup_delay" in ''|*[!0-9]*) startup_delay=120 ;; esac
	[ -z "$hosts" ] && hosts="1.1.1.1 8.8.8.8"
	[ -z "$action" ] && action="reboot"

	limit_sec=$((timeout_min * 60))

	if [ "$enabled" = "false" ] || [ "$enabled" = "0" ]; then
		fail_since=0
		write_state "disabled" "null" "" "0" "$limit_sec" "$last_ok"
		sleep 10
		continue
	fi

	up_sec=$(cut -d. -f1 /proc/uptime 2>/dev/null || echo 999)
	if [ "$up_sec" -lt "$startup_delay" ]; then
		fail_since=0
		write_state "grace" "null" "" "0" "$limit_sec" "$last_ok"
		sleep 10
		continue
	fi

	ok=0
	reply_ms=""
	reply_host=""
	host_list=$(printf '%s' "$hosts" | tr ',;' '  ')
	for h in $host_list; do
		[ -z "$h" ] && continue
		out=$(ping -A -c 3 -W 2 -w 4 "$h" 2>/dev/null)
		ms=$(printf '%s\n' "$out" | awk '/time=[0-9.]+/{
			for(i=1;i<=NF;i++) if($i ~ /^time=/){ sub(/^time=/,"",$i); v=$i+0 }
		} END { if(v!="") printf "%.0f", v }')
		if [ -n "$ms" ]; then
			ok=1
			reply_ms="$ms"
			reply_host="$h"
			break
		fi
	done

	now=$(date +%s)
	if [ "$ok" = "1" ]; then
		if [ "$fail_since" -gt 0 ]; then
			log_msg "Có mạng trở lại ($reply_host: ${reply_ms}ms) sau $((now - fail_since))s mất kết nối"
		fi
		fail_since=0
		last_ok="$now"
		write_state "online" "$reply_ms" "$reply_host" "0" "$limit_sec" "$last_ok"
	else
		if [ "$fail_since" -eq 0 ]; then
			fail_since="$now"
			log_msg "Mất kết nối (ping thất bại: $host_list) — bắt đầu đếm ${timeout_min} phút"
		fi
		fail_sec=$((now - fail_since))
		write_state "offline" "null" "" "$fail_sec" "$limit_sec" "$last_ok"

		if [ "$fail_sec" -ge "$limit_sec" ]; then
			if [ "$action" = "reset_card" ]; then
				log_msg "Mất mạng quá ${timeout_min} phút (${fail_sec}s) — thực hiện reset card 5G (AT+CFUN=1,1)"
				at_port=$(uci -q get 5gmodem.@5gmodem[0].at_port || echo "/dev/ttyUSB1")
				/usr/share/5gmodem/atcmd.sh "$at_port" "AT+CFUN=1,1" 8 >/dev/null 2>&1
				fail_since=0
				sleep 45
			else
				log_msg "Mất mạng quá ${timeout_min} phút (${fail_sec}s) — tự động REBOOT modem!"
				sync
				sleep 2
				/sbin/reboot
				sleep 30
			fi
		fi
	fi

	sleep "$interval_sec"
done
