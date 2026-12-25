#!/bin/bash

echo "=================================="
echo "    LINUX SERVER HEALTH REPORT"
echo "=================================="

echo "Hostname: $(hostname)"
echo "Date: $(date)"
echo "Uptime: $(uptime -p)"

echo ""
echo "----- CPU LOAD -----"
uptime

echo ""
echo "----- MEMORY -----"
free -h

echo ""
echo "----- DISK -----"
df -h

echo ""
echo "----- TOP CPU PROCESSES -----"
ps -eo pid,comm,%cpu,%mem --sort=-%cpu | head -10

echo ""
echo "----- HEALTH CHECK COMPLETE -----"
