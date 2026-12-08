# Use ReproSignal with Claude Code

ReproSignal shows a manual checklist in WoW Retail and saves the results locally. Claude Code prepares the checklist and reads the saved results. You play, mark each step, and decide what to ship. No desktop helper is required.

## Install once

1. Download the Retail preview ZIP from the release. Extract its `ReproSignal` folder into your game's `_retail_/Interface/AddOns` folder. Enable the add-on and log in or reload. If updating, back up your installed `Plan.generated.lua` first and restore it if you want to keep the current plan; don't replace a plan in the middle of a run.
2. Clone or download the **source from the same release tag** and open its root in a terminal. On macOS or Linux:

   ```sh
   mkdir -p "$HOME/.claude/skills/reprosignal"
   test ! -e "$HOME/.claude/skills/reprosignal/SKILL.md" && \
     cp .claude/skills/reprosignal/SKILL.md "$HOME/.claude/skills/reprosignal/SKILL.md"
   ```

   On Windows, copy `.claude/skills/reprosignal/SKILL.md` from the source to `%USERPROFILE%\.claude\skills\reprosignal\SKILL.md`. Don't replace an existing customized copy without reviewing it.
3. Open a **local** Claude Code session. If the command is missing, try a new session. Tell Claude where your ReproSignal source checkout and WoW Retail installation are. A cloud-only session does not automatically have those files. See the [Claude Code skill documentation](https://code.claude.com/docs/en/skills).

## Run and read a test

1. Try `/reprosignal vorbereiten Retail` in Claude Code and describe a specific add-on change or a small demo. Ask Claude to install the test plan when you're ready. This doesn't require changing your add-on's code. A fresh install is idle without a plan; the source includes [a sample](../examples/smoke-window.lua).
2. In WoW, **right-click RS** to reload the UI outside combat and load the new plan. **Left-click RS** to open or close the checklist; drag to move the button. Start the test, perform the steps and mark them. Finish and click **Save & reload**. Unmarked steps are recorded as not tested. ReproSignal itself does not upload reports.
3. Run `/reprosignal auswerten Retail`. Claude reads the completed report and distinguishes passed, failed and not tested. For a retest, use the same test plan revision and step IDs, but a different add-on build ID. ReproSignal can then show the previous results beside the new ones.

## Let Claude continue when you say “test done”

Optionally add this to your add-on project's `CLAUDE.md`:

> When I say “test done” after a ReproSignal run, read the matching completed report. If all steps passed, update the test notes and prepare the next check. If a step failed, investigate the cause and prepare the same steps on a new build when the fix is clear; ask for the observed discrepancy if the status alone is not enough. Keep untested steps open. Do not overwrite saved reports or publish anything.

Saving a report does not wake Claude. Send “test done” in your local session so it can continue.
