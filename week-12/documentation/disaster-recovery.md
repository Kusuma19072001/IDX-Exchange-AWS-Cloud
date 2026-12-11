# PropertyLite Disaster Recovery Test

## Test Overview

Date: December 11, 2026
Region: us-east-1
Application version: 1.3
Active environment: Green
Failure type: Controlled ECS task termination
Affected Availability Zone: us-east-1a

## Architecture

- Application Load Balancer
- ECS Fargate tasks across two Availability Zones
- Private subnets
- Amazon DynamoDB
- ECS automatic task replacement

## Test Procedure

1. Verified two healthy ALB targets.
2. Confirmed Green received 100% of traffic.
3. Captured database records and SHA-256 checksum.
4. Started continuous HTTP health monitoring.
5. Stopped one ECS task in us-east-1a.
6. Waited for ECS and ALB recovery.
7. Verified replacement target health.
8. Compared database records and checksums.
9. Calculated observed application availability.

## Measured Results

| Metric | Result |
|---|---|
| Monitoring start (UTC) | 21:45:01 |
| Failure initiated (UTC) | 21:49:33 |
| Recovery waiters completed (UTC) | 21:50:41 |
| Monitoring end (UTC) | 21:52:11 |
| Monitoring duration | 7 minutes 10 seconds |
| Infrastructure recovery time | 68 seconds |
| Total HTTP requests | 203 |
| Successful requests | 203 |
| Failed requests | 0 |
| Observed availability | 100% |
| Observed application downtime | None detected |
| Records before failure | 3 |
| Records after recovery | 3 |
| SHA-256 checksum comparison | Identical |
| Observed data loss | 0 records |
| Healthy targets after recovery | 2 |

## RTO and RPO Assessment

Infrastructure recovery was measured at 68 seconds.

No application downtime was detected by the
periodic HTTP health probes.

All three DynamoDB records remained unchanged.
The before and after SHA-256 checksums matched.

## Limitations

- This test simulated a single ECS task failure,
  not a complete Availability Zone outage.
- Periodic monitoring cannot detect every brief
  interruption between requests.
- No database failure or concurrent writes were tested.
- Zero observed data loss does not guarantee zero RPO.
- The single NAT Gateway remains a resilience limitation.

## Conclusion

PropertyLite demonstrated automatic ECS task
replacement, healthy load-balanced application
recovery, and data consistency during the
controlled task-failure simulation.
