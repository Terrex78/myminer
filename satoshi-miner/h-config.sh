
#!/usr/bin/env bash

[[ -z $CUSTOM_TEMPLATE ]] && echo -e "${YELLOW}CUSTOM_TEMPLATE is empty${NOCOLOR}" && return 1

[[ -z $CUSTOM_URL ]] && echo -e "${YELLOW}CUSTOM_URL is empty${NOCOLOR}" && return 1

conf=" --url $CUSTOM_URL --user $CUSTOM_TEMPLATE"

[[ ! -z $CUSTOM_PASS ]] && conf+=" --pass $CUSTOM_PASS"

[[ ! -z $CUSTOM_USER_CONFIG ]] && conf+=" $CUSTOM_USER_CONFIG"

[[ -z $CUSTOM_CONFIG_FILENAME ]] && echo -e "${RED}No CUSTOM_CONFIG_FILENAME is set${NOCOLOR}" && return 1

echo "$conf" > $CUSTOM_CONFIG_FILENAME

