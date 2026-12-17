# Limitations

1. **No automatic repair.** The toolkit reports; it does not fix.
2. **Not a full hardware diagnostic.** Basic WMI specs only; no SMART,
   thermal, or memory tests.
3. **ICMP assumptions.** Failed pings may mean ICMP is blocked, not that the
   network is down.
4. **Battery data depends on vendor WMI.** Some laptops expose limited values;
   desktops expose none.
5. **Event logs require interpretation.** A critical/error event is a signal
   to investigate, not proof of failure.
6. **Windows only.** Linux/macOS are not supported.
7. **Privileges.** Some WMI classes require elevation; the tool degrades
   gracefully.
8. **No historical trend.** Reports are point-in-time snapshots.