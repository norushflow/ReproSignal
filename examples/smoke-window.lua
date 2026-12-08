local _, RS = ...
-- Dev-only fixture. Replace in a test install, not in a public release.
RS.plan = {
    schema = 1, id = "smoke-window", revision = "1", build = "fixture-a", addon = "ReproSignal",
    title = "ReproSignal smoke test",
    steps = {
        {id = "list", text = "Open /reprosignal.", expected = "The test checklist is visible."},
        {id = "resume", text = "Mark the first step, then /reload.", expected = "The marked result is still selected."},
        {id = "finish", text = "Finish this run, then /reload again.", expected = "No new run opens and the report is on disk."},
    },
    checkpoints = {},
}
