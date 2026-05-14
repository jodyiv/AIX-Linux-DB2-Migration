# DB2 Migration from AIX Power to Linux x86 - Sizing Toolkit

## Overview

This toolkit provides comprehensive resources for sizing a Linux x86 environment when migrating IBM DB2 from AIX on Power architecture. It includes documentation, worksheets, scripts, and instructions to help you accurately determine the hardware requirements for your target environment.

## Contents

### 📄 Documentation Files

1. **DB2-Migration-Sizing-Guide.md** (583 lines)
   - Comprehensive guide covering architecture differences, sizing methodology, and best practices
   - Core conversion ratios (Power to x86)
   - Memory and storage considerations
   - Hardware recommendations
   - Migration approach and risk mitigation

2. **Statistics-Collection-Instructions.md** (738 lines)
   - Detailed instructions for collecting performance statistics from AIX
   - Step-by-step setup guide
   - Troubleshooting tips
   - Best practices for data collection

3. **README.md** (This file)
   - Quick start guide
   - File descriptions
   - Usage overview

### 📊 Worksheets

4. **DB2-Migration-Sizing-Worksheet.csv** (207 lines)
   - Comprehensive sizing worksheet with 14 sections
   - Automated calculations for x86 core requirements
   - Memory and storage sizing
   - Cost analysis template
   - Risk assessment checklist
   - Example calculations included

### 🔧 Scripts

5. **collect-power-stats.sh** (663 lines)
   - Automated statistics collection script for AIX Power systems
   - Collects CPU, memory, I/O, network, and DB2 metrics
   - Generates summary reports with sizing recommendations
   - Configurable collection duration and intervals

## Quick Start Guide

### Step 1: Review the Documentation

Start by reading the main sizing guide:

```bash
# Open the comprehensive sizing guide
open DB2-Migration-Sizing-Guide.md
# or
cat DB2-Migration-Sizing-Guide.md
```

**Key sections to review:**
- Architecture Differences (understand Power vs x86)
- Core Conversion Ratios (1:3 to 1:4 for DB2)
- Sizing Methodology (step-by-step approach)

### Step 2: Collect Statistics from AIX Power System

Transfer and run the statistics collection script on your AIX system:

```bash
# On your workstation, transfer the script to AIX
scp collect-power-stats.sh user@aix-server:/home/user/

# On the AIX server, make it executable
chmod +x collect-power-stats.sh

# Run the script (30 days recommended)
nohup ./collect-power-stats.sh > collection.out 2>&1 &

# Monitor progress
tail -f collection.out
```

**For detailed instructions**, see `Statistics-Collection-Instructions.md`

### Step 3: Complete the Sizing Worksheet

After collecting statistics:

```bash
# Open the worksheet in Excel, LibreOffice, or Google Sheets
open DB2-Migration-Sizing-Worksheet.csv
```

**Fill in the following sections:**
1. Current Power Environment (from system_info.txt)
2. Performance Metrics (from summary_report.txt)
3. Workload Characterization
4. Sizing Calculations (formulas provided)
5. Configuration Summary

### Step 4: Review Recommendations

The script generates a summary report with sizing recommendations:

```bash
# View the summary report
cat power-stats-YYYYMMDD/summary_report.txt
```

This report includes:
- Average and peak CPU utilization
- Recommended x86 core counts (conservative, moderate, aggressive)
- Memory recommendations
- Next steps

## File Descriptions

### DB2-Migration-Sizing-Guide.md

**Purpose**: Comprehensive reference guide for the entire migration sizing process

**Key Topics:**
- Architecture differences between Power and x86
- Core conversion ratios and factors affecting them
- Step-by-step sizing methodology
- Memory and storage considerations
- Hardware recommendations (Intel Xeon, AMD EPYC)
- Migration phases and approach
- Risk mitigation strategies
- Performance tuning checklist

**When to Use**: 
- Before starting the migration project
- When making architectural decisions
- For understanding sizing rationale
- As a reference throughout the project

### DB2-Migration-Sizing-Worksheet.csv

**Purpose**: Structured worksheet for documenting and calculating sizing requirements

**Sections:**
1. Current Power Environment
2. Performance Metrics (30-day average)
3. Workload Characterization
4. Sizing Calculations
5. Memory Sizing
6. Storage Sizing
7. Processor Selection
8. Configuration Summary
9. Cost Analysis
10. Risk Assessment
11. Validation Checklist
12. Example Calculation
13. Notes and Assumptions
14. Approval Signatures

**When to Use**:
- After collecting performance statistics
- During sizing analysis
- For documenting decisions
- For stakeholder approval

### collect-power-stats.sh

**Purpose**: Automated collection of performance statistics from AIX Power systems

**Features:**
- Collects CPU, memory, I/O, network, and DB2 metrics
- Configurable duration and intervals
- Generates CSV files for analysis
- Creates summary report with recommendations
- Minimal system overhead (<1% CPU)

**Output Files:**
- `system_info.txt` - System configuration
- `cpu_stats.csv` - CPU utilization over time
- `memory_stats.csv` - Memory utilization over time
- `io_stats.csv` - I/O statistics over time
- `network_stats.csv` - Network statistics over time
- `db2_stats.csv` - DB2 metrics over time
- `summary_report.txt` - Summary and recommendations

**When to Use**:
- At the beginning of the migration project
- Run for 30 days (recommended)
- Before sizing the target environment

### Statistics-Collection-Instructions.md

**Purpose**: Detailed instructions for running the statistics collection script

**Contents:**
- Prerequisites and requirements
- Step-by-step setup instructions
- Running the script (various scenarios)
- Monitoring collection progress
- Understanding the output files
- Troubleshooting common issues
- Best practices
- Alternative manual collection methods

**When to Use**:
- Before running the collection script
- When troubleshooting collection issues
- For understanding output files
- As a reference during collection

## Sizing Methodology Summary

### Core Conversion Ratios

```
Power to x86 Core Conversion:

Conservative:  1 Power Core = 2-3 x86 Cores
Moderate:      1 Power Core = 3-4 x86 Cores  ← RECOMMENDED for DB2
Aggressive:    1 Power Core = 4-6 x86 Cores
```

### Sizing Formula

```
Step 1: Calculate Effective Cores
Effective Cores = Active Power Cores × Peak Utilization %

Step 2: Apply Conversion Factor
Base x86 Cores = Effective Cores × Conversion Factor (3.5 for DB2)

Step 3: Add Headroom
Final x86 Cores = Base x86 Cores × 1.25 (25% headroom)

Step 4: Round Up
Recommended Cores = Round up to processor configuration
```

### Example Calculation

```
Current Environment:
- 16 Power8 cores
- 85% peak utilization
- Mixed OLTP/OLAP workload

Calculation:
- Effective cores: 16 × 0.85 = 13.6 cores
- Base x86 cores: 13.6 × 3.5 = 47.6 cores
- With headroom: 47.6 × 1.25 = 59.5 cores
- Recommended: 64 cores (2× 32-core processors)
```

## Memory Sizing

```
Target x86 Memory = Current Power Memory × Memory Factor

Memory Factors:
- Conservative: 1.5x current memory
- Moderate: 1.3x current memory  ← RECOMMENDED
- Minimum: 1.2x current memory

Memory-to-Core Ratio:
- Minimum: 4 GB per core
- Recommended: 8 GB per core
- High-performance: 16 GB per core
```

## Hardware Recommendations

### Intel Xeon Scalable (4th Gen - Sapphire Rapids)

| Model | Cores | Base Freq | Use Case |
|-------|-------|-----------|----------|
| Platinum 8480+ | 56 | 2.0 GHz | Large DB2 instances |
| Platinum 8460Y+ | 40 | 2.3 GHz | Balanced performance |
| Gold 6448Y | 32 | 2.1 GHz | Good price/performance |
| Gold 5416S | 16 | 2.0 GHz | Smaller workloads |

### AMD EPYC (4th Gen - Genoa)

| Model | Cores | Base Freq | Use Case |
|-------|-------|-----------|----------|
| EPYC 9654 | 96 | 2.4 GHz | Maximum density |
| EPYC 9554 | 64 | 3.1 GHz | High frequency |
| EPYC 9374F | 32 | 3.85 GHz | High single-thread perf |

## Typical Configurations

### Small DB2 Instance (< 500 GB)
- **Cores**: 32-48 (2× 16-24 core processors)
- **Memory**: 256-512 GB
- **Storage**: 2-4 TB NVMe SSD

### Medium DB2 Instance (500 GB - 2 TB)
- **Cores**: 48-64 (2× 24-32 core processors)
- **Memory**: 512 GB - 1 TB
- **Storage**: 4-8 TB NVMe SSD

### Large DB2 Instance (2 TB - 10 TB)
- **Cores**: 64-96 (2× 32-48 core processors)
- **Memory**: 1-2 TB
- **Storage**: 8-20 TB NVMe SSD

### Very Large DB2 Instance (> 10 TB)
- **Cores**: 96-128 (2× 48-64 core processors)
- **Memory**: 2-4 TB
- **Storage**: 20+ TB NVMe SSD

## Migration Phases

### Phase 1: Assessment (2-4 weeks)
- Run statistics collection (30 days)
- Complete sizing worksheet
- Document current architecture
- Create migration plan

### Phase 2: Proof of Concept (4-6 weeks)
- Provision test x86 environment
- Install and configure DB2
- Run performance tests
- Validate sizing

### Phase 3: Pilot Migration (4-8 weeks)
- Migrate non-critical database
- Run parallel for validation
- Monitor performance
- Document lessons learned

### Phase 4: Production Migration (Timeline varies)
- Execute migration plan
- Perform cutover
- Monitor and optimize

## Best Practices

### Data Collection
✅ **DO:**
- Collect for 30 days minimum
- Use 5-minute intervals (standard)
- Include month-end processing
- Verify data daily
- Backup collected data

❌ **DON'T:**
- Start during maintenance windows
- Collect during atypical periods
- Ignore gaps in data
- Skip validation steps

### Sizing
✅ **DO:**
- Start with conservative ratios (1:3)
- Add 25% headroom
- Conduct POC testing
- Consider growth (3-5 years)
- Document assumptions

❌ **DON'T:**
- Use aggressive ratios without testing
- Forget memory and I/O requirements
- Skip POC phase
- Ignore workload characteristics

### Migration
✅ **DO:**
- Test thoroughly in POC
- Plan for rollback
- Monitor closely post-migration
- Tune DB2 configuration
- Document everything

❌ **DON'T:**
- Rush the migration
- Skip performance testing
- Ignore application compatibility
- Forget about training

## Troubleshooting

### Common Issues

**Issue**: Script won't run on AIX
- **Solution**: Check permissions (`chmod +x`), verify bash is available

**Issue**: DB2 statistics not collected
- **Solution**: Verify DB2 instance user, check permissions

**Issue**: Disk space full during collection
- **Solution**: Use different output directory with more space

**Issue**: Sizing seems too high/low
- **Solution**: Review workload characterization, verify peak utilization, consider POC testing

## Support and Resources

### IBM Documentation
- IBM DB2 Documentation: https://www.ibm.com/docs/en/db2
- AIX Documentation: https://www.ibm.com/docs/en/aix
- Power Systems Documentation: https://www.ibm.com/power

### Additional Resources
- Review all files in this toolkit
- Consult with IBM support for DB2-specific guidance
- Engage migration specialists for complex environments
- Consider cloud providers for flexible sizing

## Version History

| Version | Date | Changes |
|---------|------|---------|
| 1.0 | 2026-05-14 | Initial release |

## License and Disclaimer

This toolkit is provided as-is for informational purposes. Always:
- Conduct thorough testing before production migration
- Validate sizing with proof of concept
- Consult with IBM and hardware vendors
- Consider your specific workload characteristics
- Plan for adequate contingency

## Contact

For questions or issues with this toolkit:
1. Review the documentation thoroughly
2. Check the troubleshooting sections
3. Consult with your system administrators
4. Engage IBM support for DB2-specific questions

---

**Ready to start?** Begin with `DB2-Migration-Sizing-Guide.md` and then run `collect-power-stats.sh` on your AIX system!