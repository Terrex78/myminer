
#!/usr/bin/env bash

. /hive/miners/custom/satoshi-miner/h-manifest.conf

log_name="${CUSTOM_LOG_BASENAME}.log"

khs=0

if [[ -f $log_name ]]; then

    last_speed=$(tail -n 30 "$log_name" | grep -oE "[0-9]+(\.[0-9]+)?\s*GH/s" | tail -n 1 | awk '{print $1}')

    [[ ! -z $last_speed ]] && khs=$(awk "BEGIN {print $last_speed * 1000000}")

fi

uptime=$(ps -p $(pidof satoshi-miner) -o etimes= 2>/dev/null | tr -d ' ')

[[ -z $uptime ]] && uptime=0

stats=$(jq -nc --argjson hs "[$khs]" --arg hs_units "khs" --arg algo "pearlhash" --argjson uptime "$uptime" --arg ver "$CUSTOM_VERSION" '{hs: $hs, hs_units: $hs_units, algo: $algo, uptime: $uptime, ver: $ver}')

[[ -z $stats ]] && stats="null"

