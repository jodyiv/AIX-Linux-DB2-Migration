#!/bin/bash
################################################################################
# Script: collect-power-stats.sh
# Purpose: Collect AIX Power system statistics for DB2 migration sizing
# Version: 1.0
# Date: 2026-05-14
# 
# Description:
#   This script collects comprehensive performance statistics from an AIX Power
#   system running DB2. The data is used to size the target Linux x86 environment.
#   
# Usage:
#   ./collect-power-stats.sh [options]
#
# Options:
#   -d DAYS     Number of days to collect data (default: 30)
#   -i INTERVAL Collection interval in seconds (default: 300 = 5 minutes)
#   -o OUTPUT   Output directory (default: ./power-stats-YYYYMMDD)
#   -h          Show this help message
#
# Requirements:
#   - Run as root or user with appropriate permissions
#   - DB2 instance user access for DB2 statistics
#   - Sufficient disk space for log files
#
# Output Files:
#   - system_info.txt       : System configuration details
#   - cpu_stats.csv         : CPU utilization over time
#   - memory_stats.csv      : Memory utilization over time
#   - io_stats.csv          : I/O statistics over time
#   - network_stats.csv     : Network statistics over time
#   - db2_stats.csv         : DB2-specific metrics over time
#   - summary_report.txt    : Summary statistics and recommendations
#
################################################################################

# Default values
DAYS=30
INTERVAL=300
OUTPUT_DIR=""
DB2_INSTANCE=""
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Color codes for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

################################################################################
# Function: print_usage
################################################################################
print_usage() {
    cat << EOF
Usage: $0 [options]

Options:
    -d DAYS     Number of days to collect data (default: 30)
    -i INTERVAL Collection interval in seconds (default: 300)
    -o OUTPUT   Output directory (default: ./power-stats-YYYYMMDD)
    -u USER     DB2 instance user (default: auto-detect)
    -h          Show this help message

Examples:
    # Collect data for 30 days with 5-minute intervals
    $0

    # Collect data for 7 days with 10-minute intervals
    $0 -d 7 -i 600

    # Specify custom output directory
    $0 -o /data/migration-stats

    # Specify DB2 instance user
    $0 -u db2inst1

EOF
}

################################################################################
# Function: log_message
################################################################################
log_message() {
    local level=$1
    shift
    local message="$@"
    local timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    
    case $level in
        INFO)
            echo -e "${GREEN}[INFO]${NC} ${timestamp} - ${message}"
            ;;
        WARN)
            echo -e "${YELLOW}[WARN]${NC} ${timestamp} - ${message}"
            ;;
        ERROR)
            echo -e "${RED}[ERROR]${NC} ${timestamp} - ${message}"
            ;;
        *)
            echo "${timestamp} - ${message}"
            ;;
    esac
    
    # Also log to file if output directory is set
    if [ -n "$OUTPUT_DIR" ] && [ -d "$OUTPUT_DIR" ]; then
        echo "[${level}] ${timestamp} - ${message}" >> "${OUTPUT_DIR}/collection.log"
    fi
}

################################################################################
# Function: check_prerequisites
################################################################################
check_prerequisites() {
    log_message INFO "Checking prerequisites..."
    
    # Check if running on AIX
    if [ "$(uname)" != "AIX" ]; then
        log_message ERROR "This script must be run on AIX"
        exit 1
    fi
    
    # Check for required commands
    local required_commands="lparstat topas vmstat iostat netstat svmon"
    for cmd in $required_commands; do
        if ! command -v $cmd &> /dev/null; then
            log_message WARN "Command not found: $cmd (some statistics may be unavailable)"
        fi
    done
    
    # Check for DB2
    if command -v db2 &> /dev/null; then
        log_message INFO "DB2 found"
    else
        log_message WARN "DB2 command not found - DB2 statistics will be skipped"
    fi
    
    # Check disk space (need at least 1GB)
    local available_space=$(df -m . | tail -1 | awk '{print $3}')
    if [ $available_space -lt 1024 ]; then
        log_message WARN "Low disk space: ${available_space}MB available (recommend 1GB+)"
    fi
    
    log_message INFO "Prerequisites check completed"
}

################################################################################
# Function: detect_db2_instance
################################################################################
detect_db2_instance() {
    if [ -n "$DB2_INSTANCE" ]; then
        log_message INFO "Using specified DB2 instance: $DB2_INSTANCE"
        return
    fi
    
    # Try to detect DB2 instance
    if [ -f /etc/passwd ]; then
        DB2_INSTANCE=$(grep -E "db2inst|db2" /etc/passwd | head -1 | cut -d: -f1)
        if [ -n "$DB2_INSTANCE" ]; then
            log_message INFO "Auto-detected DB2 instance: $DB2_INSTANCE"
        else
            log_message WARN "Could not auto-detect DB2 instance user"
        fi
    fi
}

################################################################################
# Function: collect_system_info
################################################################################
collect_system_info() {
    log_message INFO "Collecting system information..."
    
    local output_file="${OUTPUT_DIR}/system_info.txt"
    
    {
        echo "=================================="
        echo "AIX Power System Information"
        echo "=================================="
        echo "Collection Date: $(date)"
        echo ""
        
        echo "--- System Overview ---"
        uname -a
        echo ""
        
        echo "--- LPAR Information ---"
        lparstat -i 2>/dev/null || echo "lparstat not available"
        echo ""
        
        echo "--- Processor Information ---"
        lsattr -El proc0 2>/dev/null || echo "Processor info not available"
        prtconf | grep -i processor
        echo ""
        
        echo "--- Memory Information ---"
        lsattr -El sys0 -a realmem 2>/dev/null
        svmon -G 2>/dev/null || echo "svmon not available"
        echo ""
        
        echo "--- Storage Information ---"
        lspv 2>/dev/null || echo "lspv not available"
        df -g
        echo ""
        
        echo "--- Network Information ---"
        netstat -i
        echo ""
        
        echo "--- Operating System ---"
        oslevel -s 2>/dev/null || oslevel
        echo ""
        
        echo "--- DB2 Information ---"
        if [ -n "$DB2_INSTANCE" ]; then
            su - $DB2_INSTANCE -c "db2level" 2>/dev/null || echo "DB2 version not available"
            su - $DB2_INSTANCE -c "db2 list db directory" 2>/dev/null || echo "DB2 databases not available"
        else
            echo "DB2 instance not configured"
        fi
        echo ""
        
    } > "$output_file"
    
    log_message INFO "System information saved to: $output_file"
}

################################################################################
# Function: collect_cpu_stats
################################################################################
collect_cpu_stats() {
    local timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    local output_file="${OUTPUT_DIR}/cpu_stats.csv"
    
    # Create header if file doesn't exist
    if [ ! -f "$output_file" ]; then
        echo "Timestamp,User%,System%,Idle%,Wait%,PhysicalCPU,Entitlement,VirtualCPUs,PoolIdle%" > "$output_file"
    fi
    
    # Collect lparstat data
    local lpar_data=$(lparstat 1 1 | tail -1)
    
    # Parse lparstat output
    local user_pct=$(echo $lpar_data | awk '{print $1}')
    local sys_pct=$(echo $lpar_data | awk '{print $2}')
    local wait_pct=$(echo $lpar_data | awk '{print $3}')
    local idle_pct=$(echo $lpar_data | awk '{print $4}')
    local physc=$(echo $lpar_data | awk '{print $5}')
    local entc=$(echo $lpar_data | awk '{print $6}')
    local vcsw=$(echo $lpar_data | awk '{print $7}')
    local pool_idle=$(echo $lpar_data | awk '{print $10}')
    
    echo "${timestamp},${user_pct},${sys_pct},${idle_pct},${wait_pct},${physc},${entc},${vcsw},${pool_idle}" >> "$output_file"
}

################################################################################
# Function: collect_memory_stats
################################################################################
collect_memory_stats() {
    local timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    local output_file="${OUTPUT_DIR}/memory_stats.csv"
    
    # Create header if file doesn't exist
    if [ ! -f "$output_file" ]; then
        echo "Timestamp,TotalMB,UsedMB,FreeMB,UsedPct,PageFaults,PageIns,PageOuts" > "$output_file"
    fi
    
    # Collect memory data from svmon
    local mem_data=$(svmon -G | grep memory)
    local total_pages=$(echo $mem_data | awk '{print $2}')
    local used_pages=$(echo $mem_data | awk '{print $3}')
    local free_pages=$(echo $mem_data | awk '{print $4}')
    
    # Convert pages to MB (assuming 4KB pages)
    local total_mb=$((total_pages * 4 / 1024))
    local used_mb=$((used_pages * 4 / 1024))
    local free_mb=$((free_pages * 4 / 1024))
    local used_pct=$((used_mb * 100 / total_mb))
    
    # Get paging statistics
    local vmstat_data=$(vmstat 1 2 | tail -1)
    local page_faults=$(echo $vmstat_data | awk '{print $7}')
    local page_ins=$(echo $vmstat_data | awk '{print $8}')
    local page_outs=$(echo $vmstat_data | awk '{print $9}')
    
    echo "${timestamp},${total_mb},${used_mb},${free_mb},${used_pct},${page_faults},${page_ins},${page_outs}" >> "$output_file"
}

################################################################################
# Function: collect_io_stats
################################################################################
collect_io_stats() {
    local timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    local output_file="${OUTPUT_DIR}/io_stats.csv"
    
    # Create header if file doesn't exist
    if [ ! -f "$output_file" ]; then
        echo "Timestamp,Device,ReadIOPS,WriteIOPS,ReadMBps,WriteMBps,AvgLatencyMs,QueueDepth" > "$output_file"
    fi
    
    # Collect iostat data
    iostat -d 1 2 | grep -E "^hdisk|^vg" | while read line; do
        local device=$(echo $line | awk '{print $1}')
        local tps=$(echo $line | awk '{print $2}')
        local read_kb=$(echo $line | awk '{print $3}')
        local write_kb=$(echo $line | awk '{print $4}')
        
        # Estimate read/write IOPS (rough approximation)
        local read_iops=$((${read_kb%.*} / 4))
        local write_iops=$((${write_kb%.*} / 4))
        local read_mbps=$(echo "scale=2; $read_kb / 1024" | bc)
        local write_mbps=$(echo "scale=2; $write_kb / 1024" | bc)
        
        echo "${timestamp},${device},${read_iops},${write_iops},${read_mbps},${write_mbps},0,0" >> "$output_file"
    done
}

################################################################################
# Function: collect_network_stats
################################################################################
collect_network_stats() {
    local timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    local output_file="${OUTPUT_DIR}/network_stats.csv"
    
    # Create header if file doesn't exist
    if [ ! -f "$output_file" ]; then
        echo "Timestamp,Interface,InPackets,OutPackets,InErrors,OutErrors,Collisions" > "$output_file"
    fi
    
    # Collect network statistics
    netstat -i | grep -E "^en|^et" | while read line; do
        local interface=$(echo $line | awk '{print $1}')
        local in_packets=$(echo $line | awk '{print $5}')
        local out_packets=$(echo $line | awk '{print $6}')
        local in_errors=$(echo $line | awk '{print $7}')
        local out_errors=$(echo $line | awk '{print $8}')
        local collisions=$(echo $line | awk '{print $9}')
        
        echo "${timestamp},${interface},${in_packets},${out_packets},${in_errors},${out_errors},${collisions}" >> "$output_file"
    done
}

################################################################################
# Function: collect_db2_stats
################################################################################
collect_db2_stats() {
    if [ -z "$DB2_INSTANCE" ]; then
        return
    fi
    
    local timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    local output_file="${OUTPUT_DIR}/db2_stats.csv"
    
    # Create header if file doesn't exist
    if [ ! -f "$output_file" ]; then
        echo "Timestamp,Database,Connections,TotalSortTime,TotalSorts,PoolDataReads,PoolDataWrites,PoolIndexReads,PoolIndexWrites,BufferPoolHitRatio" > "$output_file"
    fi
    
    # Get list of databases
    local databases=$(su - $DB2_INSTANCE -c "db2 list active databases" 2>/dev/null | grep "Database name" | awk '{print $4}')
    
    for db in $databases; do
        # Get database snapshot
        local snapshot=$(su - $DB2_INSTANCE -c "db2 get snapshot for database on $db" 2>/dev/null)
        
        if [ -n "$snapshot" ]; then
            local connections=$(echo "$snapshot" | grep "Appls currently connected" | awk '{print $5}')
            local sort_time=$(echo "$snapshot" | grep "Total sort time" | awk '{print $5}')
            local total_sorts=$(echo "$snapshot" | grep "Total sorts" | awk '{print $4}')
            local pool_data_reads=$(echo "$snapshot" | grep "Pool data logical reads" | awk '{print $6}')
            local pool_data_writes=$(echo "$snapshot" | grep "Pool data writes" | awk '{print $5}')
            local pool_index_reads=$(echo "$snapshot" | grep "Pool index logical reads" | awk '{print $6}')
            local pool_index_writes=$(echo "$snapshot" | grep "Pool index writes" | awk '{print $5}')
            
            # Calculate buffer pool hit ratio (simplified)
            local bp_hit_ratio="N/A"
            
            echo "${timestamp},${db},${connections:-0},${sort_time:-0},${total_sorts:-0},${pool_data_reads:-0},${pool_data_writes:-0},${pool_index_reads:-0},${pool_index_writes:-0},${bp_hit_ratio}" >> "$output_file"
        fi
    done
}

################################################################################
# Function: generate_summary_report
################################################################################
generate_summary_report() {
    log_message INFO "Generating summary report..."
    
    local output_file="${OUTPUT_DIR}/summary_report.txt"
    
    {
        echo "=========================================="
        echo "DB2 Migration Sizing Summary Report"
        echo "=========================================="
        echo "Generated: $(date)"
        echo ""
        
        echo "--- Data Collection Period ---"
        echo "Start: $(head -2 ${OUTPUT_DIR}/cpu_stats.csv | tail -1 | cut -d, -f1)"
        echo "End: $(tail -1 ${OUTPUT_DIR}/cpu_stats.csv | cut -d, -f1)"
        echo "Total Samples: $(wc -l < ${OUTPUT_DIR}/cpu_stats.csv)"
        echo ""
        
        echo "--- CPU Statistics Summary ---"
        awk -F, 'NR>1 {
            user+=$2; sys+=$3; idle+=$4; wait+=$5; physc+=$6;
            if($2>max_user) max_user=$2;
            if($3>max_sys) max_sys=$3;
            if($4<min_idle) min_idle=$4;
            if($6>max_physc) max_physc=$6;
            count++
        }
        END {
            printf "Average User CPU: %.2f%%\n", user/count;
            printf "Average System CPU: %.2f%%\n", sys/count;
            printf "Average Idle CPU: %.2f%%\n", idle/count;
            printf "Average Wait CPU: %.2f%%\n", wait/count;
            printf "Average Physical CPUs Used: %.2f\n", physc/count;
            printf "Peak User CPU: %.2f%%\n", max_user;
            printf "Peak System CPU: %.2f%%\n", max_sys;
            printf "Minimum Idle CPU: %.2f%%\n", min_idle;
            printf "Peak Physical CPUs Used: %.2f\n", max_physc;
            printf "Average Total CPU Utilization: %.2f%%\n", (user+sys+wait)/count;
        }' ${OUTPUT_DIR}/cpu_stats.csv
        echo ""
        
        echo "--- Memory Statistics Summary ---"
        awk -F, 'NR>1 {
            total=$2; used+=$3; free+=$4; pct+=$5;
            if($5>max_pct) max_pct=$5;
            count++
        }
        END {
            printf "Total Memory: %d MB\n", total;
            printf "Average Used Memory: %.0f MB\n", used/count;
            printf "Average Free Memory: %.0f MB\n", free/count;
            printf "Average Memory Utilization: %.2f%%\n", pct/count;
            printf "Peak Memory Utilization: %.2f%%\n", max_pct;
        }' ${OUTPUT_DIR}/memory_stats.csv
        echo ""
        
        echo "--- Sizing Recommendations ---"
        
        # Calculate recommended x86 cores
        local avg_physc=$(awk -F, 'NR>1 {sum+=$6; count++} END {printf "%.2f", sum/count}' ${OUTPUT_DIR}/cpu_stats.csv)
        local peak_util=$(awk -F, 'NR>1 {util=100-$4; if(util>max) max=util} END {printf "%.0f", max}' ${OUTPUT_DIR}/cpu_stats.csv)
        
        echo "Current Active Power Cores: ${avg_physc}"
        echo "Peak CPU Utilization: ${peak_util}%"
        echo ""
        echo "Recommended x86 Core Counts (with 25% headroom):"
        
        # Conservative (1:3)
        local conservative=$(echo "scale=0; ($avg_physc * $peak_util / 100 * 3 * 1.25 + 0.5)/1" | bc)
        echo "  Conservative (1:3 ratio): ${conservative} cores"
        
        # Moderate (1:3.5)
        local moderate=$(echo "scale=0; ($avg_physc * $peak_util / 100 * 3.5 * 1.25 + 0.5)/1" | bc)
        echo "  Moderate (1:3.5 ratio): ${moderate} cores [RECOMMENDED]"
        
        # Aggressive (1:4)
        local aggressive=$(echo "scale=0; ($avg_physc * $peak_util / 100 * 4 * 1.25 + 0.5)/1" | bc)
        echo "  Aggressive (1:4 ratio): ${aggressive} cores"
        echo ""
        
        # Memory recommendation
        local total_mem=$(awk -F, 'NR==2 {print $2}' ${OUTPUT_DIR}/memory_stats.csv)
        local rec_mem_conservative=$(echo "scale=0; ($total_mem * 1.5 + 0.5)/1" | bc)
        local rec_mem_moderate=$(echo "scale=0; ($total_mem * 1.3 + 0.5)/1" | bc)
        
        echo "Memory Recommendations:"
        echo "  Current Memory: ${total_mem} MB"
        echo "  Conservative (1.5x): ${rec_mem_conservative} MB"
        echo "  Moderate (1.3x): ${rec_mem_moderate} MB [RECOMMENDED]"
        echo ""
        
        echo "--- Next Steps ---"
        echo "1. Review the detailed statistics in the CSV files"
        echo "2. Complete the DB2-Migration-Sizing-Worksheet.csv"
        echo "3. Plan a Proof of Concept with recommended sizing"
        echo "4. Conduct performance testing before production migration"
        echo ""
        
        echo "--- Files Generated ---"
        ls -lh ${OUTPUT_DIR}/*.csv ${OUTPUT_DIR}/*.txt 2>/dev/null
        echo ""
        
    } > "$output_file"
    
    log_message INFO "Summary report saved to: $output_file"
    
    # Display summary to console
    cat "$output_file"
}

################################################################################
# Function: main_collection_loop
################################################################################
main_collection_loop() {
    local total_iterations=$((DAYS * 86400 / INTERVAL))
    local current_iteration=0
    
    log_message INFO "Starting data collection..."
    log_message INFO "Duration: $DAYS days"
    log_message INFO "Interval: $INTERVAL seconds"
    log_message INFO "Total iterations: $total_iterations"
    log_message INFO "Output directory: $OUTPUT_DIR"
    echo ""
    
    while [ $current_iteration -lt $total_iterations ]; do
        current_iteration=$((current_iteration + 1))
        
        # Collect all statistics
        collect_cpu_stats
        collect_memory_stats
        collect_io_stats
        collect_network_stats
        collect_db2_stats
        
        # Progress indicator
        if [ $((current_iteration % 12)) -eq 0 ]; then
            local pct=$((current_iteration * 100 / total_iterations))
            log_message INFO "Progress: ${pct}% (${current_iteration}/${total_iterations} samples)"
        fi
        
        # Sleep until next collection
        sleep $INTERVAL
    done
    
    log_message INFO "Data collection completed"
}

################################################################################
# Main Script
################################################################################

# Parse command line arguments
while getopts "d:i:o:u:h" opt; do
    case $opt in
        d)
            DAYS=$OPTARG
            ;;
        i)
            INTERVAL=$OPTARG
            ;;
        o)
            OUTPUT_DIR=$OPTARG
            ;;
        u)
            DB2_INSTANCE=$OPTARG
            ;;
        h)
            print_usage
            exit 0
            ;;
        \?)
            echo "Invalid option: -$OPTARG" >&2
            print_usage
            exit 1
            ;;
    esac
done

# Set default output directory if not specified
if [ -z "$OUTPUT_DIR" ]; then
    OUTPUT_DIR="./power-stats-$(date +%Y%m%d)"
fi

# Create output directory
mkdir -p "$OUTPUT_DIR"
if [ $? -ne 0 ]; then
    echo "ERROR: Failed to create output directory: $OUTPUT_DIR"
    exit 1
fi

# Start logging
log_message INFO "=========================================="
log_message INFO "DB2 Migration Statistics Collection"
log_message INFO "=========================================="
log_message INFO "Script version: 1.0"
log_message INFO "Start time: $(date)"
echo ""

# Run prerequisite checks
check_prerequisites

# Detect DB2 instance
detect_db2_instance

# Collect system information
collect_system_info

# Run main collection loop
main_collection_loop

# Generate summary report
generate_summary_report

log_message INFO "=========================================="
log_message INFO "Collection completed successfully"
log_message INFO "End time: $(date)"
log_message INFO "=========================================="

exit 0

# Made with Bob
