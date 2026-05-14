# AIX Power Statistics Collection Instructions

## Overview

This document provides detailed instructions for collecting performance statistics from your AIX Power system running DB2. These statistics are essential for accurately sizing the target Linux x86 environment.

---

## Table of Contents

1. [Prerequisites](#prerequisites)
2. [Quick Start](#quick-start)
3. [Detailed Setup Instructions](#detailed-setup-instructions)
4. [Running the Script](#running-the-script)
5. [Monitoring Collection Progress](#monitoring-collection-progress)
6. [Understanding the Output](#understanding-the-output)
7. [Troubleshooting](#troubleshooting)
8. [Best Practices](#best-practices)
9. [Alternative Manual Collection](#alternative-manual-collection)

---

## Prerequisites

### System Requirements

- **Operating System**: AIX 6.1 or later
- **User Access**: Root or user with appropriate permissions
- **DB2 Access**: Access to DB2 instance user account
- **Disk Space**: Minimum 1 GB free space for statistics storage
- **Duration**: Plan for 30 days of continuous collection (recommended)

### Required Commands

The script uses the following AIX commands. Verify they are available:

```bash
# Check command availability
which lparstat topas vmstat iostat netstat svmon db2
```

If any commands are missing, contact your system administrator.

### Permissions Required

```bash
# The user running the script needs:
# - Read access to system statistics
# - Write access to output directory
# - Ability to switch to DB2 instance user (for DB2 stats)

# Verify permissions
ls -la /usr/bin/lparstat
ls -la /usr/bin/iostat
```

---

## Quick Start

### For Experienced Users

```bash
# 1. Download the script
# (Transfer collect-power-stats.sh to your AIX system)

# 2. Make it executable
chmod +x collect-power-stats.sh

# 3. Run with defaults (30 days, 5-minute intervals)
nohup ./collect-power-stats.sh > collection.out 2>&1 &

# 4. Check progress
tail -f collection.out

# 5. After 30 days, review the summary report
cat power-stats-YYYYMMDD/summary_report.txt
```

---

## Detailed Setup Instructions

### Step 1: Transfer the Script to AIX

**Option A: Using SCP (from your workstation)**
```bash
scp collect-power-stats.sh user@aix-server:/home/user/
```

**Option B: Using FTP**
```bash
ftp aix-server
> cd /home/user
> binary
> put collect-power-stats.sh
> quit
```

**Option C: Copy and Paste**
```bash
# On AIX system
vi collect-power-stats.sh
# Paste the script content
# Save and exit (:wq)
```

### Step 2: Verify the Script

```bash
# Check the script was transferred correctly
ls -l collect-power-stats.sh

# View the first few lines
head -20 collect-power-stats.sh

# Verify it's a bash script
file collect-power-stats.sh
```

### Step 3: Make the Script Executable

```bash
chmod +x collect-power-stats.sh

# Verify permissions
ls -l collect-power-stats.sh
# Should show: -rwxr-xr-x
```

### Step 4: Identify DB2 Instance User

```bash
# List potential DB2 users
grep -i db2 /etc/passwd

# Common DB2 instance names:
# - db2inst1
# - db2inst2
# - db2admin

# Verify DB2 instance
su - db2inst1 -c "db2level"
```

### Step 5: Test the Script

```bash
# Run a short test (1 hour with 1-minute intervals)
./collect-power-stats.sh -d 0.042 -i 60 -o ./test-stats

# Check if files are being created
ls -l test-stats/

# Verify data is being collected
head test-stats/cpu_stats.csv
```

---

## Running the Script

### Standard Collection (Recommended)

**30 days with 5-minute intervals:**
```bash
nohup ./collect-power-stats.sh > collection.out 2>&1 &

# Note the process ID
echo $! > collection.pid
```

### Custom Collection Periods

**7 days with 5-minute intervals:**
```bash
nohup ./collect-power-stats.sh -d 7 > collection.out 2>&1 &
```

**30 days with 10-minute intervals (less frequent sampling):**
```bash
nohup ./collect-power-stats.sh -d 30 -i 600 > collection.out 2>&1 &
```

**14 days with 2-minute intervals (more frequent sampling):**
```bash
nohup ./collect-power-stats.sh -d 14 -i 120 > collection.out 2>&1 &
```

### Specifying Output Directory

```bash
# Use a specific directory
nohup ./collect-power-stats.sh -o /data/migration-stats > collection.out 2>&1 &

# Use a mounted filesystem with more space
nohup ./collect-power-stats.sh -o /mnt/stats/power-data > collection.out 2>&1 &
```

### Specifying DB2 Instance

```bash
# If auto-detection fails, specify the DB2 instance user
nohup ./collect-power-stats.sh -u db2inst1 > collection.out 2>&1 &
```

### Complete Example

```bash
# 30 days, 5-minute intervals, custom output, specific DB2 instance
nohup ./collect-power-stats.sh \
  -d 30 \
  -i 300 \
  -o /data/db2-migration-stats \
  -u db2inst1 \
  > collection.out 2>&1 &

# Save the process ID
echo $! > /data/db2-migration-stats/collection.pid
```

---

## Monitoring Collection Progress

### Check if Script is Running

```bash
# Check process status
ps -ef | grep collect-power-stats.sh

# Or use the saved PID
cat collection.pid
ps -p $(cat collection.pid)
```

### Monitor Progress in Real-Time

```bash
# Watch the output log
tail -f collection.out

# Check the latest entries in CSV files
tail power-stats-*/cpu_stats.csv
tail power-stats-*/memory_stats.csv
```

### Check Disk Space Usage

```bash
# Monitor disk space
df -g .

# Check size of output directory
du -sh power-stats-*
```

### View Collection Statistics

```bash
# Count number of samples collected
wc -l power-stats-*/cpu_stats.csv

# Calculate collection progress
# (Number of lines - 1 for header) / Expected samples
```

### Expected File Sizes

For 30 days with 5-minute intervals (8,640 samples):

| File | Approximate Size |
|------|-----------------|
| cpu_stats.csv | 1-2 MB |
| memory_stats.csv | 1-2 MB |
| io_stats.csv | 5-10 MB |
| network_stats.csv | 2-5 MB |
| db2_stats.csv | 2-5 MB |
| system_info.txt | 10-50 KB |
| collection.log | 1-5 MB |

---

## Understanding the Output

### Output Directory Structure

```
power-stats-20260514/
├── system_info.txt          # System configuration snapshot
├── cpu_stats.csv            # CPU utilization over time
├── memory_stats.csv         # Memory utilization over time
├── io_stats.csv             # I/O statistics over time
├── network_stats.csv        # Network statistics over time
├── db2_stats.csv            # DB2-specific metrics over time
├── collection.log           # Script execution log
└── summary_report.txt       # Summary and recommendations (generated at end)
```

### File Descriptions

#### system_info.txt
Contains static system information collected at the start:
- LPAR configuration
- Processor details
- Memory configuration
- Storage layout
- Network interfaces
- DB2 version and databases

#### cpu_stats.csv
Time-series CPU utilization data:
- **Timestamp**: When the sample was taken
- **User%**: User CPU percentage
- **System%**: System CPU percentage
- **Idle%**: Idle CPU percentage
- **Wait%**: I/O wait percentage
- **PhysicalCPU**: Physical CPUs consumed
- **Entitlement**: Entitled capacity
- **VirtualCPUs**: Virtual CPUs
- **PoolIdle%**: Shared pool idle percentage

#### memory_stats.csv
Time-series memory utilization data:
- **Timestamp**: When the sample was taken
- **TotalMB**: Total memory in MB
- **UsedMB**: Used memory in MB
- **FreeMB**: Free memory in MB
- **UsedPct**: Memory utilization percentage
- **PageFaults**: Page faults per second
- **PageIns**: Pages read from disk
- **PageOuts**: Pages written to disk

#### io_stats.csv
Time-series I/O statistics per device:
- **Timestamp**: When the sample was taken
- **Device**: Storage device name
- **ReadIOPS**: Read I/O operations per second
- **WriteIOPS**: Write I/O operations per second
- **ReadMBps**: Read throughput in MB/s
- **WriteMBps**: Write throughput in MB/s
- **AvgLatencyMs**: Average latency in milliseconds
- **QueueDepth**: I/O queue depth

#### network_stats.csv
Time-series network statistics per interface:
- **Timestamp**: When the sample was taken
- **Interface**: Network interface name
- **InPackets**: Incoming packets
- **OutPackets**: Outgoing packets
- **InErrors**: Incoming errors
- **OutErrors**: Outgoing errors
- **Collisions**: Network collisions

#### db2_stats.csv
Time-series DB2 database statistics:
- **Timestamp**: When the sample was taken
- **Database**: Database name
- **Connections**: Active connections
- **TotalSortTime**: Total sort time
- **TotalSorts**: Total number of sorts
- **PoolDataReads**: Buffer pool data reads
- **PoolDataWrites**: Buffer pool data writes
- **PoolIndexReads**: Buffer pool index reads
- **PoolIndexWrites**: Buffer pool index writes
- **BufferPoolHitRatio**: Buffer pool hit ratio

#### summary_report.txt
Generated at the end of collection, contains:
- Collection period summary
- Average and peak CPU utilization
- Average and peak memory utilization
- **Sizing recommendations** for x86 environment
- Next steps for migration planning

---

## Troubleshooting

### Script Won't Start

**Problem**: Permission denied
```bash
# Solution: Make script executable
chmod +x collect-power-stats.sh
```

**Problem**: Command not found
```bash
# Solution: Use full path or check PATH
/bin/bash ./collect-power-stats.sh
```

### Script Stops Unexpectedly

**Problem**: Disk space full
```bash
# Check disk space
df -g .

# Solution: Clean up space or use different directory
./collect-power-stats.sh -o /path/with/more/space
```

**Problem**: Process killed
```bash
# Check system logs
errpt | more

# Solution: Use nohup and redirect output
nohup ./collect-power-stats.sh > collection.out 2>&1 &
```

### Missing DB2 Statistics

**Problem**: DB2 stats not collected
```bash
# Check if DB2 instance user is correct
grep db2 /etc/passwd

# Solution: Specify DB2 instance explicitly
./collect-power-stats.sh -u db2inst1
```

**Problem**: Permission denied for DB2 commands
```bash
# Solution: Ensure script user can su to DB2 instance
# Or run script as DB2 instance user
su - db2inst1
./collect-power-stats.sh
```

### High CPU Usage from Script

**Problem**: Script consuming too much CPU
```bash
# Solution: Increase collection interval
./collect-power-stats.sh -i 600  # 10 minutes instead of 5
```

### Incomplete Data Collection

**Problem**: Some CSV files are empty
```bash
# Check which commands are failing
./collect-power-stats.sh -d 0.001 -i 10 -o ./debug-test
cat debug-test/collection.log

# Solution: Install missing commands or run with appropriate permissions
```

---

## Best Practices

### Collection Duration

**Minimum Recommended**: 7 days
- Captures weekly patterns
- Includes weekend vs. weekday differences

**Recommended**: 30 days
- Captures monthly patterns
- Includes month-end processing
- Provides statistical significance
- Accounts for periodic batch jobs

**Extended**: 90 days
- Captures quarterly patterns
- Better for seasonal businesses
- More accurate for capacity planning

### Collection Interval

**High-Frequency (1-2 minutes)**
- Pros: Captures short-duration spikes
- Cons: Larger data files, more overhead
- Use for: Critical systems, detailed analysis

**Standard (5 minutes)**
- Pros: Good balance of detail and overhead
- Cons: May miss very short spikes
- Use for: Most migrations (recommended)

**Low-Frequency (10-15 minutes)**
- Pros: Lower overhead, smaller files
- Cons: Less detailed data
- Use for: Long-term trends, less critical systems

### Timing Considerations

**Start Collection**:
- Beginning of month (captures month-end processing)
- After major batch windows
- During normal business operations

**Avoid Starting**:
- During planned maintenance
- During known outages
- During atypical workload periods

### Data Validation

**During Collection**:
```bash
# Verify data is being collected (check daily)
ls -lh power-stats-*/
tail power-stats-*/cpu_stats.csv

# Check for gaps in data
awk -F, 'NR>1 {print $1}' power-stats-*/cpu_stats.csv | tail -20
```

**After Collection**:
```bash
# Verify all files exist
ls power-stats-*/*.csv

# Check for reasonable data ranges
awk -F, 'NR>1 {print $2}' power-stats-*/cpu_stats.csv | sort -n | head -5
awk -F, 'NR>1 {print $2}' power-stats-*/cpu_stats.csv | sort -n | tail -5
```

### Backup and Archive

```bash
# Create compressed archive
tar -czf power-stats-$(date +%Y%m%d).tar.gz power-stats-*/

# Copy to safe location
scp power-stats-*.tar.gz backup-server:/backups/

# Verify archive integrity
tar -tzf power-stats-*.tar.gz | head
```

---

## Alternative Manual Collection

If you cannot run the automated script, collect statistics manually:

### Daily Manual Collection Script

```bash
#!/bin/bash
# Run this script once per day

DATE=$(date +%Y%m%d-%H%M%S)
OUTPUT_DIR="./manual-stats"
mkdir -p $OUTPUT_DIR

# CPU stats
lparstat -i > ${OUTPUT_DIR}/lparstat-${DATE}.txt
lparstat 5 12 > ${OUTPUT_DIR}/lparstat-detail-${DATE}.txt

# Memory stats
svmon -G > ${OUTPUT_DIR}/svmon-${DATE}.txt
vmstat 5 12 > ${OUTPUT_DIR}/vmstat-${DATE}.txt

# I/O stats
iostat -DlT 5 12 > ${OUTPUT_DIR}/iostat-${DATE}.txt

# Network stats
netstat -i > ${OUTPUT_DIR}/netstat-${DATE}.txt

# DB2 stats (run as DB2 instance user)
su - db2inst1 -c "db2 get snapshot for database on DBNAME" > ${OUTPUT_DIR}/db2snap-${DATE}.txt
```

### One-Time System Information Collection

```bash
# Collect comprehensive system information once
{
    echo "=== System Information ==="
    uname -a
    oslevel -s
    
    echo -e "\n=== LPAR Configuration ==="
    lparstat -i
    
    echo -e "\n=== Processor Information ==="
    lsattr -El proc0
    prtconf | grep -i processor
    
    echo -e "\n=== Memory Information ==="
    lsattr -El sys0 -a realmem
    svmon -G
    
    echo -e "\n=== Storage Information ==="
    lspv
    df -g
    
    echo -e "\n=== DB2 Information ==="
    su - db2inst1 -c "db2level"
    su - db2inst1 -c "db2 list db directory"
    
} > system-info-$(date +%Y%m%d).txt
```

---

## Next Steps After Collection

### 1. Review the Summary Report

```bash
cat power-stats-*/summary_report.txt
```

Key items to note:
- Average and peak CPU utilization
- Recommended x86 core counts
- Memory recommendations
- Any warnings or anomalies

### 2. Complete the Sizing Worksheet

Open `DB2-Migration-Sizing-Worksheet.csv` and fill in:
- Section 1: Current Power Environment (from system_info.txt)
- Section 2: Performance Metrics (from summary_report.txt)
- Section 3: Workload Characterization
- Section 4-8: Sizing calculations and recommendations

### 3. Analyze the Data

Use spreadsheet software to:
- Import CSV files
- Create charts of CPU/memory utilization over time
- Identify peak usage periods
- Look for trends and patterns

### 4. Plan Proof of Concept

Based on sizing recommendations:
- Provision test x86 environment
- Plan performance testing
- Prepare test workloads

### 5. Document Findings

Create a report including:
- Current environment baseline
- Sizing recommendations
- Risk assessment
- Migration timeline

---

## Support and Questions

### Common Questions

**Q: Can I stop and restart the collection?**
A: Yes, but you'll have gaps in the data. It's better to run continuously.

**Q: What if I need to reboot the system?**
A: The script will stop. Restart it after reboot. Note the gap in your documentation.

**Q: Can I run this on multiple LPARs?**
A: Yes, run a separate instance on each LPAR with different output directories.

**Q: How much overhead does the script add?**
A: Minimal - typically <1% CPU and <100MB memory.

**Q: Can I collect for longer than 30 days?**
A: Yes, adjust the `-d` parameter. Example: `-d 90` for 90 days.

### Getting Help

If you encounter issues:

1. Check the collection.log file for errors
2. Review the troubleshooting section above
3. Verify all prerequisites are met
4. Test with a short collection period first
5. Contact your system administrator for AIX-specific issues

---

## Appendix: Command Reference

### Script Options

```
-d DAYS     Number of days to collect data (default: 30)
-i INTERVAL Collection interval in seconds (default: 300)
-o OUTPUT   Output directory (default: ./power-stats-YYYYMMDD)
-u USER     DB2 instance user (default: auto-detect)
-h          Show help message
```

### Example Commands

```bash
# Standard 30-day collection
./collect-power-stats.sh

# Quick 1-day test
./collect-power-stats.sh -d 1

# High-frequency collection (2-minute intervals)
./collect-power-stats.sh -i 120

# Custom everything
./collect-power-stats.sh -d 14 -i 600 -o /data/stats -u db2inst1

# Background with logging
nohup ./collect-power-stats.sh -d 30 > collection.out 2>&1 &
```

---

## Document Version

- **Version**: 1.0
- **Date**: 2026-05-14
- **Author**: Bob

---

**End of Instructions**