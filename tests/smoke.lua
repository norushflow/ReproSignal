local RS={}
assert(loadfile("addon/ReproSignal/Core.lua"))("ReproSignal",RS)
local function fixture(build)
  return {schema=1, id="demo", revision="1", build=build or "a", addon="Demo", title="Demo",
    steps={{id="one",text="Open",expected="Visible"},{id="two",text="Close",expected="Hidden"},{id="three",text="Repeat",expected="Visible"}},
    checkpoints={"opened"}}
end
local p,db=fixture(),{}
assert(RS.validate(p))
local a,status=RS.open(db,p,"120107.100")
assert(status=="new" and not RS.record(a,p,"one","passed"))
assert(RS.start(a))
assert(RS.record(a,p,"one","passed") and RS.record(a,p,"two","failed"))
assert(not RS.record(a,p,"other","passed") and not RS.record(a,p,"two","unknown"))
assert(RS.checkpoint(a,p,"Demo","opened"))
assert(not RS.checkpoint(a,p,"Other","opened") and not RS.checkpoint(a,p,"Demo","secret"))
local blocked,why=RS.open(db,fixture("b"),"120107.100")
assert(not blocked and why=="different-active")
local aa,how=RS.open(db,p,"120107.100")
assert(aa==a and how=="resume" and aa.results.one=="passed")
local report=RS.finish(db,p)
assert(report.run_id==1 and report.checkpoints.opened==1)
assert(report.results[1].status=="passed" and report.results[2].status=="failed" and report.results[3].status=="skipped")
assert(not RS.checkpoint(a,p,"Demo","opened") and db.active==nil)
assert(not RS.finish(db,p))
local x,finished=RS.open(db,p,"120107.100")
assert(not x and finished=="already-finished")
local p2=fixture("b")
local a2=assert(RS.open(db,p2,"120107.100"))
assert(RS.start(a2) and RS.record(a2,p2,"two","passed"))
local fixed = assert(RS.finish(db,p2))
assert(fixed.run_id==2)
local baseline, before = RS.previousReport(db,fixed)
assert(baseline=="a" and before.two=="failed" and fixed.results[2].status=="passed")
assert(before.three=="skipped")
assert(not RS.previousReport(db,report))
fixed.client = "120107.101"; assert(not RS.previousReport(db,fixed)); fixed.client="120107.100"
fixed.plan_revision="2"; assert(not RS.previousReport(db,fixed)); fixed.plan_revision="1"
fixed.results[1].id="other"; assert(not RS.previousReport(db,fixed)); fixed.results[1].id="one"
fixed.build="a"; assert(not RS.previousReport(db,fixed)); fixed.build="b"
assert(not RS.open(db,p,"120107.100"))
local dupe=fixture("dup")
dupe.steps[2].id="one"
assert(not RS.validate(dupe))
local ctrl=fixture("ctrl"); ctrl.steps[1].text="bad\nline"
assert(not RS.validate(ctrl))
local malformed=fixture("malformed"); malformed.steps[3]=nil; malformed.steps[4]={id="four",text="Do",expected="Done"}
assert(not RS.validate(malformed))
local long=fixture("wide"); long.steps[1].text=string.rep("x",221)
assert(not RS.validate(long))
-- Exercise real UI callbacks using a minimal WoW API stub.
local frames, fontStrings={},{}
local frameMT={__index=function(self,k)
    if k=="CreateFontString" or k=="CreateTexture" or k=="GetFontString" then
        return function() return setmetatable({shown=true},getmetatable(self)) end
    end
    if k=="SetScript" then return function(a,b,c) a[b]=c end end
    if k=="RegisterEvent" then return function(a,b) a.events[b]=true end end
    if k=="SetText" then return function(a,b) a.text=b end end
    if k=="Show" then return function(a) a.shown=true end end
    if k=="Hide" then return function(a) a.shown=false end end
    if k=="IsShown" then return function(a) return a.shown end end
    return function() end
end}
function CreateFrame(kind, name, parent)
    local x=setmetatable({shown=true,events={},parent=parent,name=name},frameMT)
    frames[#frames+1]=x
    return x
end
Minimap=setmetatable({},frameMT)
Minimap.GetWidth=function() return 140 end
Minimap.GetHeight=Minimap.GetWidth
Minimap.GetFrameLevel=function() return 1 end
Minimap.GetCenter=function() return 100,100 end
Minimap.GetEffectiveScale=function() return 1 end
function GetCursorPosition() return 160,130 end
local reloads, combat=0,false
function ReloadUI() reloads=reloads+1 end
function InCombatLockdown() return combat end
function GetLocale() return "deDE" end
function GetBuildInfo() return "12.1.7","100",nil,120107 end
SlashCmdList={}
local function boot(testBuild, fresh)
    frames,fontStrings={},{}
    local addon={}
    assert(loadfile("addon/ReproSignal/Core.lua"))("ReproSignal",addon)
    assert(loadfile("addon/ReproSignal/Plan.generated.lua"))("ReproSignal",addon)
    if not fresh then assert(loadfile("examples/smoke-window.lua"))("ReproSignal",addon) end
    if testBuild then addon.plan.build=testBuild end
    assert(loadfile("addon/ReproSignal/UI.lua"))("ReproSignal",addon)
    assert(loadfile("addon/ReproSignal/Minimap.lua"))("ReproSignal",addon)
    for _,f in ipairs(frames) do
        if f.events.PLAYER_LOGIN then f.OnEvent(f,"PLAYER_LOGIN") end
        if f.events.DISPLAY_SIZE_CHANGED then f.OnEvent(f,"DISPLAY_SIZE_CHANGED") end
    end
end
local function visible(f)
    while type(f)=="table" do
        if not f.shown then return false end
        f=rawget(f,"parent")
    end
    return true
end
local function press(label)
    for _,f in ipairs(frames) do
        if visible(f) and type(rawget(f,"OnClick"))=="function" then
            -- The label is the font string created by this button.
            if rawget(f,"caption") and f.caption.text==label then f.OnClick(f); return true end
        end
    end
    return false
end
local index=frameMT.__index
frameMT.__index=function(self,k)
    if k=="CreateFontString" then return function(parent)
        local f=setmetatable({shown=true,parent=parent},frameMT)
        fontStrings[#fontStrings+1]=f
        parent.caption=f
        return f
    end end
    return index(self,k)
end
boot(nil,true)
assert(not frames[1]:IsShown() and not ReproSignalDB.active)
SlashCmdList.REPROSIGNAL()
assert(frames[1]:IsShown() and not press("Test starten"))
boot()
assert(frames[1]:IsShown() and not press("Bestanden"))
assert(press("Test starten") and press("Bestanden"))
SlashCmdList.REPROSIGNAL(); assert(not frames[1]:IsShown())
SlashCmdList.REPROSIGNAL(); assert(frames[1]:IsShown())
boot()
assert(ReproSignalDB.active.results.list=="passed" and frames[1]:IsShown())
assert(press("Testlauf abschließen") and ReproSignalDB.active)
assert(press("Weiter testen") and ReproSignalDB.active)
assert(press("Testlauf abschließen") and press("Abschluss bestätigen"))
assert(ReproSignalDB.reports[1].results[2].status=="skipped")
local minimapButton
for _,frame in ipairs(frames) do
    if rawget(frame,"name")=="ReproSignalMinimapButton" then minimapButton=frame end
end
assert(minimapButton)
minimapButton.OnClick(minimapButton,"LeftButton")
assert(not frames[1]:IsShown() and reloads==0)
minimapButton.OnClick(minimapButton,"LeftButton")
assert(frames[1]:IsShown() and reloads==0)
minimapButton.OnDragStart(minimapButton)
minimapButton.OnUpdate()
minimapButton.OnDragStop(minimapButton)
assert(math.abs(ReproSignalDB.minimapAngle - math.atan(0.5)) < 0.00001)
combat=true
assert(press("Speichern & neu laden") and reloads==0)
combat=false
assert(press("Speichern & neu laden") and reloads==1)
combat=true
minimapButton.OnClick(minimapButton,"RightButton")
assert(reloads==1 and frames[1]:IsShown())
combat=false
minimapButton.OnClick(minimapButton,"RightButton")
assert(reloads==2 and frames[1]:IsShown())
boot()
assert(not frames[1]:IsShown())
SlashCmdList.REPROSIGNAL()
assert(frames[1]:IsShown() and press("Schließen"))
assert(not press("Test starten") and not press("Speichern & neu laden") and #ReproSignalDB.reports==1)
boot("fixture-b")
assert(press("Test starten") and press("Fehler"))
assert(press("Testlauf abschließen") and press("Abschluss bestätigen"))
local shownBaseline, shownPrevious = false, false
for _,frame in ipairs(fontStrings) do
    local value = rawget(frame,"text") or ""
    if visible(frame) and value:find("fixture-a  →  fixture-b",1,true) then shownBaseline=true end
    if visible(frame) and value=="Vorher: Bestanden" then shownPrevious=true end
end
assert(shownBaseline and shownPrevious)
print("PASS: core validation, outcomes, checkpoints, and mocked WoW checklist, resume, confirm, summary, build comparison, and guarded minimap reload")
