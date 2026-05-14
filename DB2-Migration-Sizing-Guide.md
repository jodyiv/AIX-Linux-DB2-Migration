# DB2 Migration Sizing Guide: AIX Power to Linux x86

## Executive Summary

This guide provides comprehensive sizing methodology for migrating IBM DB2 from AIX on Power architecture to Linux on x86 architecture. The migration requires careful consideration of architectural differences, performance characteristics, and workload patterns.

---

## Table of Contents

1. [Architecture Differences](#architecture-differences)
2. [Core Conversion Ratios](#core-conversion-ratios)
3. [Sizing Methodology](#sizing-methodology)
4. [Memory and Storage Considerations](#memory-and-storage-considerations)
5. [Recommended Hardware](#recommended-hardware)
6. [Migration Approach](#migration-approach)
7. [Risk Mitigation](#risk-mitigation)

---

## Architecture Differences

### Power Architecture (RISC)
- **SMT Threading**: 8 threads per core (SMT8)
- **Performance**: Higher per-core performance for database workloads
- **Memory Bandwidth**: Superior memory bandwidth per core
- **Cache**: Larger L3 cache per core
- **Optimization**: Designed for commercial/enterprise workloads
- **Instruction Set**: RISC-based, optimized for throughput

### x86 Architecture (CISC)
- **SMT Threading**: 2 threads per core (Hyper-Threading)
- **Performance**: Requires more cores for equivalent throughput
- **Memory Bandwidth**: Lower per-core bandwidth
- **Cache**: Smaller per-core cache, but improving with newer generations
- **Optimization**: General-purpose design
- **Instruction Set**: CISC-based, complex instruction handling

### Key Performance Factors

| Factor | Power Advantage | Impact on Sizing |
|--------|----------------|------------------|
| SMT Threads | 8 vs 2 | 4x threading advantage |
| Memory Bandwidth | 2-3x higher | Requires more x86 cores for memory-intensive workloads |
| Single-thread Performance | 20-40% higher | Affects OLTP workloads significantly |
| Cache Hierarchy | Larger L3 | Better for database operations |

---

## Core Conversion Ratios

### Industry Standard Ratios

```
Conservative Approach:  1 Power Core = 2-3 x86 Cores
Moderate Approach:      1 Power Core = 3-4 x86 Cores (RECOMMENDED for DB2)
Aggressive Approach:    1 Power Core = 4-6 x86 Cores
```

### DB2-Specific Recommendations

**OLTP Workloads (Transaction Processing):**
- Ratio: **1:3 to 1:3.5**
- Reasoning: High single-thread performance requirements
- Power's SMT8 provides significant advantage

**OLAP Workloads (Analytics/Reporting):**
- Ratio: **1:3.5 to 1:4.5**
- Reasoning: Parallel processing can leverage more x86 cores
- Better scalability across multiple cores

**Mixed Workloads:**
- Ratio: **1:3.5 to 1:4**
- Reasoning: Balance between OLTP and OLAP characteristics
- Most common scenario

### Factors Affecting Conversion Ratio

1. **Power Generation**
   - Power7: Use higher ratio (1:4-1:5)
   - Power8: Use moderate ratio (1:3.5-1:4)
   - Power9/Power10: Use lower ratio (1:3-1:3.5)

2. **x86 Processor Generation**
   - Older Xeon (Skylake): Use higher ratio
   - Current Xeon (Ice Lake/Sapphire Rapids): Use moderate ratio
   - AMD EPYC (Milan/Genoa): Use moderate to lower ratio

3. **Workload Characteristics**
   - CPU-bound: Use higher ratio
   - Memory-bound: Use higher ratio + more memory
   - I/O-bound: Focus on storage subsystem

---

## Sizing Methodology

### Step 1: Baseline Current Environment

Collect the following metrics over 30 days:

**CPU Metrics:**
- Number of active Power cores
- Average CPU utilization (%)
- Peak CPU utilization (%)
- CPU ready time (if virtualized)
- rPerf or CPW rating of Power system

**Memory Metrics:**
- Total memory allocated
- Average memory utilization
- Peak memory utilization
- Page faults/swapping activity

**I/O Metrics:**
- Disk read/write IOPS
- Disk throughput (MB/s)
- Average I/O latency
- Network throughput

**DB2 Metrics:**
- Database size
- Active connections (average/peak)
- Transaction rate (TPS)
- Query response times
- Buffer pool hit ratios

### Step 2: Calculate Base x86 Requirements

**Formula:**
```
Base x86 Cores = (Active Power Cores × Peak Utilization %) × Conversion Factor
```

**Example:**
```
Current: 16 Power8 cores
Peak Utilization: 85%
Conversion Factor: 3.5 (for DB2 mixed workload)

Calculation:
16 cores × 0.85 × 3.5 = 47.6 cores
Round up to: 48 cores
```

### Step 3: Add Headroom

Add 20-30% headroom for:
- Growth over next 3-5 years
- Performance variability
- Unexpected workload spikes
- Maintenance windows

**Formula:**
```
Final x86 Cores = Base x86 Cores × (1 + Headroom %)
```

**Example:**
```
48 cores × 1.25 = 60 cores
Recommended: 64 cores (2× 32-core processors)
```

### Step 4: Validate with POC Testing

**POC Environment Setup:**
1. Provision x86 environment with calculated cores
2. Restore DB2 backup to test environment
3. Run representative workload for 1-2 weeks
4. Monitor performance metrics
5. Adjust sizing based on results

**Key Metrics to Compare:**
- Transaction throughput (TPS)
- Query response times (p50, p95, p99)
- CPU utilization patterns
- Memory utilization
- I/O wait times

---

## Memory and Storage Considerations

### Memory Sizing

**Recommended Approach:**
```
Target x86 Memory = Current Power Memory × Memory Factor
```

**Memory Factors:**
- Conservative: 1.5x current memory
- Moderate: 1.3x current memory
- Minimum: 1.2x current memory

**Reasoning:**
- Power systems have better memory bandwidth
- x86 may require more memory for caching
- DB2 buffer pools may need adjustment

**Memory-to-Core Ratio:**
- Minimum: 4 GB per core
- Recommended: 8 GB per core
- High-performance: 16 GB per core

### Storage Sizing

**Capacity:**
- Match current storage capacity
- Add 20-30% for growth
- Consider compression differences

**Performance:**
- IOPS: Match or exceed current IOPS
- Throughput: Match or exceed current MB/s
- Latency: Target <1ms for critical workloads

**Storage Technology Recommendations:**

| Workload Type | Recommended Storage | IOPS Target |
|---------------|-------------------|-------------|
| OLTP (High) | NVMe SSD | 100K+ IOPS |
| OLTP (Medium) | SAS SSD | 50K+ IOPS |
| OLAP | NVMe or SAS SSD | 20K+ IOPS |
| Archive/Backup | SATA SSD or HDD | 5K+ IOPS |

---

## Recommended Hardware

### Intel Xeon Scalable Processors

**4th Generation (Sapphire Rapids) - Recommended:**
- **Platinum 8480+**: 56 cores, 2.0 GHz base, excellent for large DB2
- **Platinum 8460Y+**: 40 cores, 2.3 GHz base, balanced performance
- **Gold 6448Y**: 32 cores, 2.1 GHz base, good price/performance
- **Gold 5416S**: 16 cores, 2.0 GHz base, smaller workloads

**3rd Generation (Ice Lake) - Still Viable:**
- **Platinum 8380**: 40 cores, 2.3 GHz base
- **Gold 6338**: 32 cores, 2.0 GHz base
- **Gold 5318Y**: 24 cores, 2.1 GHz base

### AMD EPYC Processors

**4th Generation (Genoa) - Recommended:**
- **EPYC 9654**: 96 cores, 2.4 GHz base, maximum density
- **EPYC 9554**: 64 cores, 3.1 GHz base, high frequency
- **EPYC 9374F**: 32 cores, 3.85 GHz base, high single-thread performance

**3rd Generation (Milan) - Still Viable:**
- **EPYC 7763**: 64 cores, 2.45 GHz base, excellent value
- **EPYC 7543**: 32 cores, 2.8 GHz base, balanced
- **EPYC 7443**: 24 cores, 2.85 GHz base, smaller workloads

### Configuration Recommendations

**Small DB2 Instance (< 500 GB):**
- 2× 16-24 core processors (32-48 total cores)
- 256-512 GB RAM
- 2-4 TB NVMe SSD

**Medium DB2 Instance (500 GB - 2 TB):**
- 2× 24-32 core processors (48-64 total cores)
- 512 GB - 1 TB RAM
- 4-8 TB NVMe SSD

**Large DB2 Instance (2 TB - 10 TB):**
- 2× 32-48 core processors (64-96 total cores)
- 1-2 TB RAM
- 8-20 TB NVMe SSD

**Very Large DB2 Instance (> 10 TB):**
- 2× 48-64 core processors (96-128 total cores)
- 2-4 TB RAM
- 20+ TB NVMe SSD
- Consider scale-out architecture

---

## Migration Approach

### Phase 1: Assessment (2-4 weeks)

**Activities:**
1. Run statistics gathering script (30 days)
2. Complete sizing worksheet
3. Document current architecture
4. Identify dependencies and constraints
5. Create migration plan

**Deliverables:**
- Performance baseline report
- Sizing recommendations
- Risk assessment
- Migration timeline

### Phase 2: Proof of Concept (4-6 weeks)

**Activities:**
1. Provision test x86 environment
2. Install and configure DB2 on Linux
3. Restore database backup
4. Run performance tests
5. Tune configuration
6. Validate sizing

**Deliverables:**
- POC test results
- Performance comparison report
- Tuning recommendations
- Final sizing confirmation

### Phase 3: Pilot Migration (4-8 weeks)

**Activities:**
1. Select non-critical database for pilot
2. Perform migration
3. Run parallel for validation period
4. Monitor performance
5. Document lessons learned

**Deliverables:**
- Pilot migration report
- Updated procedures
- Performance validation
- Go/no-go decision

### Phase 4: Production Migration (Timeline varies)

**Activities:**
1. Schedule migration windows
2. Execute migration plan
3. Perform cutover
4. Monitor performance
5. Optimize as needed

**Deliverables:**
- Migration completion report
- Performance baseline on new platform
- Operational runbooks
- Support documentation

---

## Risk Mitigation

### Performance Risks

**Risk:** Insufficient CPU capacity
- **Mitigation:** Start with conservative sizing (1:3 ratio)
- **Mitigation:** Use cloud for easy scaling if needed
- **Mitigation:** Conduct thorough POC testing

**Risk:** Memory bottlenecks
- **Mitigation:** Size memory at 1.3-1.5x current
- **Mitigation:** Monitor page faults closely
- **Mitigation:** Tune DB2 buffer pools

**Risk:** I/O performance degradation
- **Mitigation:** Use NVMe storage for critical workloads
- **Mitigation:** Match or exceed current IOPS
- **Mitigation:** Test with production-like workload

### Compatibility Risks

**Risk:** DB2 version incompatibility
- **Mitigation:** Verify DB2 version supports Linux x86
- **Mitigation:** Plan for DB2 upgrade if needed
- **Mitigation:** Test all custom code and stored procedures

**Risk:** Application compatibility
- **Mitigation:** Test all applications in POC
- **Mitigation:** Update connection strings and drivers
- **Mitigation:** Validate endianness handling (Power is big-endian, x86 is little-endian)

**Risk:** Operational differences
- **Mitigation:** Train operations team on Linux
- **Mitigation:** Update monitoring and alerting
- **Mitigation:** Document new procedures

### Business Risks

**Risk:** Extended downtime during migration
- **Mitigation:** Use replication for minimal downtime
- **Mitigation:** Practice migration multiple times
- **Mitigation:** Have rollback plan ready

**Risk:** Cost overruns
- **Mitigation:** Get accurate quotes early
- **Mitigation:** Consider cloud for flexibility
- **Mitigation:** Plan for contingency budget (20%)

---

## Performance Tuning Checklist

### Post-Migration Tuning

**DB2 Configuration:**
- [ ] Adjust buffer pool sizes for x86 memory architecture
- [ ] Tune SORTHEAP and SHEAPTHRES for available memory
- [ ] Configure MAXAPPLS based on new core count
- [ ] Adjust LOCKLIST and MAXLOCKS
- [ ] Review and update registry variables
- [ ] Optimize table spaces and indexes

**Operating System:**
- [ ] Configure CPU governor (performance mode)
- [ ] Tune kernel parameters (shmmax, shmall, etc.)
- [ ] Configure huge pages
- [ ] Optimize network settings
- [ ] Configure I/O scheduler (noop or deadline for SSD)
- [ ] Set up NUMA awareness

**Storage:**
- [ ] Verify I/O scheduler settings
- [ ] Configure multipathing if applicable
- [ ] Tune filesystem parameters (ext4 or xfs)
- [ ] Implement storage QoS if needed
- [ ] Monitor and optimize I/O patterns

---

## Success Criteria

### Performance Metrics

**Must Meet:**
- Transaction throughput ≥ 95% of current
- Query response times ≤ 110% of current
- CPU utilization < 80% at peak
- Memory utilization < 85%
- I/O latency ≤ current baseline

**Should Meet:**
- Transaction throughput ≥ 100% of current
- Query response times ≤ 100% of current
- CPU utilization < 70% at peak
- Room for 3-5 years growth

### Business Metrics

- [ ] Zero data loss during migration
- [ ] Downtime within approved window
- [ ] All applications functioning correctly
- [ ] No performance degradation reported by users
- [ ] Cost within approved budget

---

## Appendices

### Appendix A: Useful Commands

**AIX Performance Monitoring:**
```bash
# CPU statistics
lparstat -i
topas -P

# Memory statistics
svmon -G
vmstat 5 10

# I/O statistics
iostat -DlT 5 10
```

**Linux Performance Monitoring:**
```bash
# CPU statistics
mpstat -P ALL 5
top -H

# Memory statistics
free -h
vmstat 5 10

# I/O statistics
iostat -x 5 10
```

### Appendix B: Sizing Worksheet

See `DB2-Migration-Sizing-Worksheet.csv` for detailed sizing calculations.

### Appendix C: Statistics Gathering

See `collect-power-stats.sh` for automated statistics collection script.
See `Statistics-Collection-Instructions.md` for detailed instructions.

---

## Document Version History

| Version | Date | Author | Changes |
|---------|------|--------|---------|
| 1.0 | 2026-05-14 | Bob | Initial version |

---

## Contact and Support

For questions or assistance with this migration:
- Review the sizing worksheet and statistics collection scripts
- Conduct thorough POC testing before production migration
- Engage IBM support for DB2-specific guidance
- Consider engaging migration specialists for large/complex environments

---

**End of Document**