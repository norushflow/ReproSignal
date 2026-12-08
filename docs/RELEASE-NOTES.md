# 0.1.4-alpha.1 · First Retail preview

Run a checklist inside WoW and compare the results before and after a fix.

- Checklist with visible expectations and passed, failed and not tested outcomes.
- Local reports and comparison across builds, without a separate desktop app.
- A movable **RS** minimap button: left-click for the checklist, right-click to reload outside combat.
- **Save & reload** writes completed outcomes to disk.
- Claude Code setup instructions and a sample test plan in the source.

**Install:** Download the Retail ZIP from Assets and copy its `ReproSignal` folder into `_retail_/Interface/AddOns`.

**Scope:** Retail interface 120107. Forever is not part of this preview. The checklist and report loop were playtested in Retail; the new right-click action was tested with simulated WoW APIs.
