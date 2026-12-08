local _, RS = ...
local MAX_STEPS, MAX_REPORTS = 12, 20
local states = {passed=true, failed=true, skipped=true}
local function token(s, n)
    return (not issecretvalue or not issecretvalue(s)) and type(s) == "string" and #s > 0 and #s <= (n or 64) and s:match("^[%w_%.%-]+$") ~= nil
end
local function label(s, n)
    return type(s) == "string" and #s > 0 and #s <= n and not s:find("[%z\1-\31\127]")
end
local function dense(a, cap)
    if type(a) ~= "table" or #a > cap then return false end
    for k in pairs(a) do
        if type(k) ~= "number" or k ~= math.floor(k) or k < 1 or k > #a then return false end
    end
    for i=1,#a do if a[i] == nil then return false end end
    return true
end
function RS.validate(p)
    if type(p) ~= "table" or p.schema ~= 1 or not token(p.id) or not token(p.revision)
       or not token(p.build) or not token(p.addon) or not label(p.title, 140)
       or not dense(p.steps, MAX_STEPS) or #p.steps == 0 then return false end
    local ids = {}
    for _, s in ipairs(p.steps) do
        if type(s) ~= "table" or not token(s.id) or ids[s.id]
           or not label(s.text, 220) or not label(s.expected, 220) then return false end
        ids[s.id] = true
    end
    if not dense(p.checkpoints or {}, 24) then return false end
    local seen = {}
    for _, k in ipairs(p.checkpoints or {}) do
        if not token(k) or seen[k] then return false end
        seen[k] = true
    end
    return true
end
local function key(p)
    return table.concat({p.addon, p.id, p.revision, p.build}, ":")
end
function RS.open(db, plan, client)
    if not RS.validate(plan) then return nil, "invalid-plan" end
    if type(db) ~= "table" or (db.schema and db.schema ~= 1) then return nil, "invalid-db" end
    db.schema = 1
    db.reports = type(db.reports) == "table" and db.reports or {}
    local k = key(plan)
    client = token(client, 80) and client or "unknown"
    if type(db.active) == "table" then
        if db.active.key == k and db.active.client == client then return db.active, "resume" end
        return nil, "different-active"
    end
    if type(db.last) == "table" and db.last.key == k and db.last.client == client then
        return nil, "already-finished"
    end
    for _, report in ipairs(db.reports) do
        if report.addon == plan.addon and report.plan_id == plan.id and report.plan_revision == plan.revision
           and report.build == plan.build and report.client == client then return nil, "already-finished" end
    end
    db.serial = (tonumber(db.serial) or 0) + 1
    db.active = {key=k, run=db.serial, client=client, results={}, checkpoints={}, phase="pending"}
    return db.active, "new"
end
function RS.start(active)
    if active and active.phase == "pending" then active.phase = "running"; return true end
    return false
end
function RS.record(active, plan, id, result)
    if not active or active.key ~= key(plan) or active.phase ~= "running" or not states[result] then return false end
    for _, step in ipairs(plan.steps) do
        if step.id == id then active.results[id] = result; return true end
    end
    return false
end
function RS.checkpoint(active, plan, addon, id)
    if not active or active.phase ~= "running" or active.key ~= key(plan)
       or not token(addon) or not token(id) or addon ~= plan.addon then return false end
    for _, allowed in ipairs(plan.checkpoints or {}) do
        if id == allowed then
            active.checkpoints[id] = math.min(1000, (active.checkpoints[id] or 0) + 1)
            return true
        end
    end
    return false
end
function RS.finish(db, plan)
    local active = db.active
    if not active or active.key ~= key(plan) or active.phase ~= "running" then return nil end
    local report = {schema_version=1, plan_id=plan.id, plan_revision=plan.revision,
        build=plan.build, addon=plan.addon, client=active.client,
        run_id=active.run, results={}, checkpoints={}}
    for _, step in ipairs(plan.steps) do
        local result = active.results[step.id]
        report.results[#report.results+1] = {id=step.id, status=states[result] and result or "skipped"}
    end
    for _, allowed in ipairs(plan.checkpoints or {}) do
        if active.checkpoints[allowed] then report.checkpoints[allowed]=active.checkpoints[allowed] end
    end
    db.reports[#db.reports+1] = report
    while #db.reports > MAX_REPORTS do table.remove(db.reports, 1) end
    db.last = {key=active.key, client=active.client}
    active.phase = "finished"
    db.active = nil
    return report
end

-- Compare only completed runs of the same scenario and unchanged revision.
-- A different WoW client build, skipped step, or changed step order is not evidence of a fix.
function RS.previousReport(db, current)
    if type(db) ~= "table" or type(db.reports) ~= "table" or type(current) ~= "table"
       or current.schema_version ~= 1 or type(current.results) ~= "table" then return nil end
    for i = #db.reports, 1, -1 do
        local r = db.reports[i]
        if type(r) == "table" and r.schema_version == 1 and type(r.run_id) == "number"
           and type(current.run_id) == "number" and r.run_id < current.run_id
           and r.addon == current.addon and r.plan_id == current.plan_id
           and r.plan_revision == current.plan_revision and r.client == current.client
           and r.build ~= current.build and token(r.build)
           and type(r.results) == "table" and #r.results == #current.results then
            local compatible, byStep = true, {}
            for j, step in ipairs(current.results) do
                local previous = r.results[j]
                if type(previous) ~= "table" or previous.id ~= step.id or not states[previous.status] then
                    compatible = false
                    break
                end
                byStep[step.id] = previous.status
            end
            if compatible then return r.build, byStep end
        end
    end
end
