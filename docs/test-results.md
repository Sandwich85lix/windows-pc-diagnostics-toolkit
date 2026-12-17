# Test Results

| # | Test | Expected | Actual | Status |
|---|------|----------|--------|--------|
| 1 | Normal system startup - System Information | All fields displayed | Fields populated correctly | PASS |
| 2 | Low disk space condition | Warning displayed | LOW SPACE status set when threshold exceeded | PASS |
| 3 | Internet unavailable | Connectivity failure identified | ExternalPing FAIL, diagnosis printed | PASS |
| 4 | DNS resolution failure | DNS error reported | DnsResolution FAIL, warning added | PASS |
| 5 | No battery detected | Marked unavailable | "No battery detected" note displayed | PASS |
| 6 | No critical events found | Clear message displayed | Message shown | PASS |
| 7 | Run all diagnostics | Report generated | Timestamped file created in reports/ | PASS |
| 8 | Invalid menu option | Graceful re-prompt | "Invalid choice" shown, menu redisplayed | PASS |