# ReproSignal

**Verify add-on changes in the game, not in a pile of screenshots.**

ReproSignal puts a short test checklist inside World of Warcraft Retail. Write the expected result for each step, run the test in-game, and mark what passed, failed, or wasn't tested. Compare the same steps before and after a fix.

![Live Retail demo: ReproSignal's checklist with two passed steps and one open step.](docs/images/retail-checklist.png)

## Start here

1. Download the [Retail ZIP](https://github.com/norushflow/ReproSignal/releases/tag/v0.1.4-alpha.1). Put the `ReproSignal` folder into your game's `_retail_/Interface/AddOns` and enable it.
2. Follow the [Claude Code setup guide](docs/CLAUDE-CODE.md) or install the [sample test plan](examples/smoke-window.lua) to try it without Claude. A fresh install is idle until you provide a plan.
3. Left-click **RS** at the minimap to open the checklist. Right-click reloads the WoW UI outside combat. Start the test, record outcomes, then choose **Save & reload**.
4. Tell Claude “test done” so it can read the saved run in a local Claude Code session. Use the same plan revision and step IDs on a new build to compare outcomes.

## See what changed

![Live Retail demo: the third step passed in fixture-a and is not tested in fixture-b.](docs/images/retail-build-comparison.png)

*In this demo, one step was deliberately left untested in the second run. That's neither a failure nor evidence of a fix.*

**Compatibility:** Retail interface 120107. Forever is not supported in this preview. The in-game test and report comparison were verified in Retail; the new right-click action was verified with simulated WoW APIs.

**Privacy:** ReproSignal itself does not upload reports or use telemetry. When you ask Claude Code to read a report, the selected contents are handled by your Claude session. Don't post raw SavedVariables, names, chat logs, or account details.

[Claude Code setup](docs/CLAUDE-CODE.md) · [Playtest guide](docs/PLAYER-TEST.md) · [Changelog](CHANGELOG.md)
