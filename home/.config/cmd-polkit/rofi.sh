#!/usr/bin/env bash
# Rofi UI for cmd-polkit-agent.
#
# The agent talks to us in JSON, one message per line:
#   in : {"action":"request password","prompt":...,"message":...,"polkit action":...}
#   out: {"action":"authenticate","password":...}
#   in : {"action":"authorization response","authorized":true|false}
# After a failed attempt the agent sends a new "request password" message.
# Exit code 1 cancels the request (e.g. rofi closed with Escape).

set -uo pipefail

json() { # json <dotted.key> - read a field from the current $line
    python3 -c '
import json, sys
value = json.loads(sys.argv[1])
for key in sys.argv[2].split("."):
    value = value.get(key) if isinstance(value, dict) else None
print("" if value is None else value)
' "$line" "$1"
}

hint=""
while IFS= read -r line; do
    case "$(json action)" in
        "request password")
            prompt=$(json prompt)
            message=$(json message)
            password=$(rofi -dmenu -password \
                -p "${prompt:-Password}" \
                -mesg "${message}${hint}" 2>/dev/null)
            if [ $? -ne 0 ]; then
                exit 1
            fi
            hint=""
            python3 -c 'import json, sys; print(json.dumps({"action": "authenticate", "password": sys.argv[1]}), flush=True)' "$password"
            ;;
        "authorization response")
            if [ "$(json authorized)" = "True" ]; then
                exit 0
            fi
            hint=$'\n\nWrong password, try again.'
            ;;
    esac
done
