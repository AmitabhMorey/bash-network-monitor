# Bash Network Monitor

A POSIX-compliant, modular Bash script for monitoring the reachability and port status of multiple hosts and services. Suitable for both quick checks and continuous production monitoring.

## Features
- Accepts hosts/ports via command-line or config file (`host:port` per line)
- Configurable ping attempts, port retries, retry delay, monitoring interval, and log file
- Uses `ping` for host reachability and recursive `nc` (netcat) for port checks with retry logic
- Logs results to a CSV file with timestamp, host, ping/port status, retries, and notes
- Supports continuous monitoring (default) or one-off runs (`-o`)
- Robust input validation and error trapping
- Modular functions with clear comments for maintainability

## Requirements
- Bash (POSIX shell)
- `ping` and `nc` (netcat) utilities

## Usage

```sh
./network_monitor.sh [options]
```

### Options
- `-c FILE`      Configuration file (one host:port per line)
- `-h LIST`      Comma-separated list of host:port pairs (e.g., host1:80,host2:443)
- `-a NUM`       Ping attempts per host (default: 3)
- `-r NUM`       Port check retries (default: 3)
- `-d NUM`       Delay (seconds) between port retries (default: 2)
- `-i NUM`       Interval (seconds) between monitoring cycles (default: 60)
- `-o`           Run once (default: loop indefinitely)
- `-l FILE`      Log file (default: network_log.csv)
- `-?`           Show help and exit

### Example: Using a Config File

Create a file `production_hosts.txt`:
```
server1.example.com:22
192.168.1.10:80
mywebsite.com:443
```

Run the monitor every minute and log to `network_log.csv`:
```sh
chmod +x network_monitor.sh
./network_monitor.sh -c production_hosts.txt -a 3 -r 3 -d 2 -i 60 -l network_log.csv
```

### Example: One-off Quick Check
```sh
./network_monitor.sh -h "example.com:80,google.com:443" -o
```

## Output
Logs are written in CSV format:
```
Timestamp,Host,Ping Status,Port,Port Status,Retries Attempted,Notes
2025-09-07T21:25:29Z,example.com,Up,80,Open,0,
```

## Running in Background
For production, run in the background with `nohup`:
```sh
nohup ./network_monitor.sh -c production_hosts.txt &
```

## Stopping the Monitor
Find the process:
```sh
ps aux | grep network_monitor.sh
```
Kill it with:
```sh
kill <PID>
```

## Customization & Automation
- Add to `crontab` or use a systemd service for auto-start on boot
- Extend logging or add alerting (email, SMS, etc.) as needed

---

**Portfolio Quality:**
This script demonstrates advanced Bash scripting: modularity, recursion, error handling, POSIX compliance, and practical network monitoring.