
#!/bin/bash
set -o pipefail

# Linux Server Health Monitoring Toolkit
# Author: Yuvance
# Purpose: Monitor resources and save health reports

LOG_DIR="logs"
TIMESTAMP=$(date +"%Y-%m-%d_%H-%M-%S")
LOG_FILE="$LOG_DIR/health_$TIMESTAMP.log"

mkdir -p "$LOG_DIR"

main() {

echo "=========================================="
echo "       LINUX SERVER HEALTH REPORT"
echo "=========================================="

echo "Hostname : $(hostname)"
echo "Date     : $(date)"
echo "Uptime   : $(uptime -p)"

# CPU STATUS

echo ""
echo "--------------- CPU STATUS ---------------"

uptime

# MEMORY STATUS

echo ""
echo "-------------- MEMORY STATUS -------------"

free -h

MEMORY_USAGE=$(free | awk '/Mem:/ {
    printf "%.0f", (($2-$7)/$2)*100
}')

echo "Memory Usage: ${MEMORY_USAGE}%"

if [ "$MEMORY_USAGE" -ge 90 ]; then
    echo "CRITICAL: Memory usage is high"
elif [ "$MEMORY_USAGE" -ge 80 ]; then
    echo "WARNING: Memory usage is elevated"
else
    echo "HEALTHY: Memory usage is normal"
fi

# DISK STATUS

echo ""
echo "--------------- DISK STATUS --------------"

df -h /

DISK_USAGE=$(df -P / | awk 'NR==2 {gsub("%","",$5); print $5}')

echo "Root Disk Usage: ${DISK_USAGE}%"

if [ "$DISK_USAGE" -ge 90 ]; then
    echo "CRITICAL: Disk usage is high"
elif [ "$DISK_USAGE" -ge 80 ]; then
    echo "WARNING: Disk usage is elevated"
else
    echo "HEALTHY: Disk usage is normal"
fi

# TOP PROCESSES

echo ""
echo "----------- TOP CPU PROCESSES ------------"

ps -eo pid,comm,%cpu,%mem --sort=-%cpu | head -10

# SYSTEM STATUS

# SERVICE MONITORING

echo ""
echo "----------- SERVICE MONITORING ------------"

check_service() {
    SERVICE_NAME="$1"

    if systemctl is-active --quiet "$SERVICE_NAME"; then
        echo "HEALTHY: $SERVICE_NAME is running"
    else
        echo "WARNING: $SERVICE_NAME is not active"
    fi
}

# SSH service check
if systemctl list-unit-files ssh.service --no-legend 2>/dev/null | grep -q ssh.service; then
    check_service ssh
elif systemctl list-unit-files sshd.service --no-legend 2>/dev/null | grep -q sshd.service; then
    check_service sshd
else
    echo "INFO: SSH service not installed"
fi

# Failed system services
echo ""
echo "----------- FAILED SYSTEM UNITS ------------"

FAILED_UNITS=$(systemctl --failed --no-legend --plain)

if [ -z "$FAILED_UNITS" ]; then
    echo "HEALTHY: No failed system services detected"
else
    echo "WARNING: Failed system services detected"
    echo "$FAILED_UNITS"
fi

# Network connectivity check
echo ""
echo "----------- NETWORK STATUS ----------------"

if ip route show default | grep -q default; then
    echo "HEALTHY: Default network route is configured"
else
    echo "WARNING: No default network route detected"
fi

echo ""
echo "------------- SYSTEM STATUS --------------"

if [ -f /var/run/reboot-required ]; then
    echo "WARNING: System reboot required"
else
    echo "No reboot flag detected"
fi

# CPU UTILIZATION PERCENTAGE

echo ""
echo "----------- CPU UTILIZATION --------------"

CPU1=$(awk '/^cpu / {print $2+$3+$4+$5+$6+$7+$8, $5}' /proc/stat)

sleep 1

CPU2=$(awk '/^cpu / {print $2+$3+$4+$5+$6+$7+$8, $5}' /proc/stat)

read TOTAL1 IDLE1 <<< "$CPU1"
read TOTAL2 IDLE2 <<< "$CPU2"

CPU_USAGE=$(awk -v t1="$TOTAL1" -v t2="$TOTAL2" \
-v i1="$IDLE1" -v i2="$IDLE2" \
'BEGIN {
    total=t2-t1
    idle=i2-i1
    if(total>0)
        printf "%.1f", (total-idle)*100/total
    else
        print 0
}')

echo "CPU Utilization: ${CPU_USAGE}%"

# OVERALL SERVER HEALTH

echo ""
echo "----------- OVERALL HEALTH ---------------"

CPU_STATUS=$(awk -v v="$CPU_USAGE" 'BEGIN {
    if(v>=90) print "CRITICAL"
    else if(v>=80) print "WARNING"
    else print "HEALTHY"
}')

MEM_STATUS=$(awk -v v="$MEMORY_USAGE" 'BEGIN {
    if(v>=90) print "CRITICAL"
    else if(v>=80) print "WARNING"
    else print "HEALTHY"
}')

DISK_STATUS=$(awk -v v="$DISK_USAGE" 'BEGIN {
    if(v>=90) print "CRITICAL"
    else if(v>=80) print "WARNING"
    else print "HEALTHY"
}')

echo "CPU Health    : $CPU_STATUS"
echo "Memory Health : $MEM_STATUS"
echo "Disk Health   : $DISK_STATUS"

if [[ "$CPU_STATUS" == "CRITICAL" || \
      "$MEM_STATUS" == "CRITICAL" || \
      "$DISK_STATUS" == "CRITICAL" ]]; then

    OVERALL_STATUS="CRITICAL"

elif [[ "$CPU_STATUS" == "WARNING" || \
        "$MEM_STATUS" == "WARNING" || \
        "$DISK_STATUS" == "WARNING" ]]; then

    OVERALL_STATUS="WARNING"

else
    OVERALL_STATUS="HEALTHY"
fi

echo ""
echo "FINAL SERVER STATUS: $OVERALL_STATUS"

echo ""
echo "=========================================="
echo "       HEALTH CHECK COMPLETED"
echo "=========================================="

echo ""
echo "Report saved to: $LOG_FILE"

}

# Display output and save report simultaneously

main 2>&1 | tee "$LOG_FILE"
