#!/bin/sh
# POSIX-compliant Network Monitoring Tool
# Author: (Your Name)
# Description: Monitors reachability and port status for hosts/ports from CLI or config file.

# ========== CONFIGURABLE DEFAULTS ==========
PING_ATTEMPTS=3
PORT_RETRIES=3
PORT_RETRY_DELAY=2
INTERVAL=60
RUN_ONCE=0
CONFIG_FILE=""
LOG_FILE="network_log.csv"
HOSTS_PORTS=""

# ========== USAGE & HELP ==========
print_usage() {
    cat << EOF
Usage: $0 [-c config_file] [-h host:port,...] [-a ping_attempts] [-r port_retries] [-d retry_delay] [-i interval] [-o] [-l log_file]

Options:
  -c FILE      Configuration file (one host:port per line)
  -h LIST      Comma-separated list of host:port pairs (e.g., host1:80,host2:443)
  -a NUM       Ping attempts per host (default: 3)
  -r NUM       Port check retries (default: 3)
  -d NUM       Delay (seconds) between port retries (default: 2)
  -i NUM       Interval (seconds) between monitoring cycles (default: 60)
  -o           Run once (default: loop indefinitely)
  -l FILE      Log file (default: network_log.csv)
  -?           Show this help and exit
EOF
}

# ========== ERROR TRAPPING ==========
cleanup() {
    echo "[$(date -u +%Y-%m-%dT%H:%M:%SZ)] Script interrupted or error occurred" >> "$LOG_FILE"
    exit 1
}
trap cleanup INT TERM ERR

# ========== LOGGING FUNCTION ==========
log_csv() {
    # $1: timestamp, $2: host, $3: ping_status, $4: port, $5: port_status, $6: retries, $7: notes
    printf '%s,%s,%s,%s,%s,%s,%s\n' "$1" "$2" "$3" "$4" "$5" "$6" "$7" >> "$LOG_FILE"
}

# ========== PING CHECK FUNCTION ==========
ping_check() {
    # $1: host, $2: attempts
    host="$1"
    attempts="$2"
    if ping -c "$attempts" -W 2 "$host" >/dev/null 2>&1; then
        echo "Up"
    else
        echo "Down"
    fi
}

# ========== PORT CHECK FUNCTION (RECURSIVE) ==========
port_check() {
    # $1: host, $2: port, $3: retries_left
    host="$1"
    port="$2"
    retries_left="$3"

    if nc -z -w 2 "$host" "$port" >/dev/null 2>&1; then
        echo "Open:$((PORT_RETRIES - retries_left))"
    else
        if [ "$retries_left" -gt 0 ]; then
            sleep "$PORT_RETRY_DELAY"
            port_check "$host" "$port" $((retries_left - 1))
        else
            echo "Closed:$PORT_RETRIES"
        fi
    fi
}

# ========== INPUT VALIDATION ==========
validate_hostport() {
    # $1: host:port
    hp="$1"
    host="${hp%%:*}"
    port="${hp##*:}"
    # Basic validation
    if [ -z "$host" ] || [ -z "$port" ]; then
        echo "Invalid host:port '$hp'" >&2
        return 1
    fi
    case "$port" in
        ''|*[!0-9]*)
            echo "Invalid port '$port' in '$hp'" >&2
            return 1
            ;;
        *)
            if [ "$port" -lt 1 ] || [ "$port" -gt 65535 ]; then
                echo "Port out of range in '$hp'" >&2
                return 1
            fi
            ;;
    esac
    return 0
}

# ========== ARGUMENT PARSING ==========
while getopts "c:h:a:r:d:i:ol:?" opt; do
    case "$opt" in
        c) CONFIG_FILE="$OPTARG" ;;
        h) HOSTS_PORTS="$OPTARG" ;;
        a) PING_ATTEMPTS="$OPTARG" ;;
        r) PORT_RETRIES="$OPTARG" ;;
        d) PORT_RETRY_DELAY="$OPTARG" ;;
        i) INTERVAL="$OPTARG" ;;
        o) RUN_ONCE=1 ;;
        l) LOG_FILE="$OPTARG" ;;
        ?)
            print_usage
            exit 0
            ;;
    esac
done
shift $((OPTIND-1))

# ========== COLLECT HOST:PORT PAIRS ==========
PAIRS=""
if [ -n "$CONFIG_FILE" ]; then
    if [ ! -r "$CONFIG_FILE" ]; then
        echo "Cannot read config file: $CONFIG_FILE" >&2
        exit 1
    fi
    while IFS= read -r line || [ -n "$line" ]; do
        line=$(echo "$line" | sed 's/#.*//;s/^[[:space:]]*//;s/[[:space:]]*$//')
        [ -z "$line" ] && continue
        validate_hostport "$line" || continue
        PAIRS="$PAIRS $line"
    done < "$CONFIG_FILE"
fi
if [ -n "$HOSTS_PORTS" ]; then
    IFS=','
    for hp in $HOSTS_PORTS; do
        validate_hostport "$hp" || continue
        PAIRS="$PAIRS $hp"
    done
    unset IFS
fi

if [ -z "$PAIRS" ]; then
    print_usage
    echo "Error: No hosts/ports specified!" >&2
    exit 1
fi

# ========== LOG FILE HEADER ==========
if [ ! -f "$LOG_FILE" ]; then
    echo "Timestamp,Host,Ping Status,Port,Port Status,Retries Attempted,Notes" > "$LOG_FILE"
fi

# ========== MAIN MONITORING LOOP ==========
run_monitor() {
    while :; do
        for hp in $PAIRS; do
            host="${hp%%:*}"
            port="${hp##*:}"
            timestamp=$(date -u +%Y-%m-%dT%H:%M:%SZ)
            notes=""
            ping_status=$(ping_check "$host" "$PING_ATTEMPTS")
            if [ "$ping_status" = "Up" ]; then
                port_result=$(port_check "$host" "$port" "$PORT_RETRIES")
                port_status="${port_result%%:*}"
                retries="${port_result##*:}"
            else
                port_status="N/A"
                retries="0"
                notes="Host unreachable"
            fi
            log_csv "$timestamp" "$host" "$ping_status" "$port" "$port_status" "$retries" "$notes"
        done
        [ "$RUN_ONCE" -eq 1 ] && break
        sleep "$INTERVAL"
    done
}

# ========== START MONITORING ==========
run_monitor
