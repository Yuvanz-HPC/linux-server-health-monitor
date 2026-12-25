
#!/bin/bash

# Linux Server Health Monitoring Toolkit
# Author: Yuvance
# Purpose: Monitor Linux server resources and generate alerts

echo "=========================================="
echo "       LINUX SERVER HEALTH REPORT"
echo "=========================================="

echo "Hostname : $(hostname)"
echo "Date     : $(date)"
echo "Uptime   : $(uptime -p)"

# ---------------- CPU STATUS ----------------

echo ""
echo "--------------- CPU STATUS ---------------"

uptime

# ---------------- MEMORY STATUS ------------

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

# ---------------- DISK STATUS --------------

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

# ---------------- TOP PROCESSES ------------

echo ""
echo "----------- TOP CPU PROCESSES ------------"

ps -eo pid,comm,%cpu,%mem --sort=-%cpu | head -10

# ---------------- SYSTEM STATUS ------------

echo ""
echo "------------- SYSTEM STATUS --------------"

if [ -f /var/run/reboot-required ]; then
    echo "WARNING: System reboot required"
else
    echo "No reboot flag detected"
fi

echo ""
echo "=========================================="
echo "       HEALTH CHECK COMPLETED"
echo "=========================================="
