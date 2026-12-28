
#!/usr/bin/env bash

cd $(dirname $0)

[ -t 1 ] && . colors

. h-manifest.conf

[[ -z $CUSTOM_LOG_BASENAME ]] && exit 1

[[ ! -f $CUSTOM_CONFIG_FILENAME ]] && exit 1

mkdir -p $(dirname "$CUSTOM_LOG_BASENAME")

./satoshi-miner $(< $CUSTOM_CONFIG_FILENAME) 2>&1 | tee --append "${CUSTOM_LOG_BASENAME}.log"

