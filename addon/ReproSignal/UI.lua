local _, RS = ...
local unpack = unpack or table.unpack
local plan, active, report, status, confirm
local german = GetLocale() == "deDE"
local function tr(de,en) return german and de or en end
local function esc(s) return (s:gsub("|","||")) end
local P = {
    bg={.035,.051,.078,1}, panel={.075,.098,.132,1}, edge={.25,.33,.41,1},
    ink={.94,.95,.93,1}, muted={.69,.75,.80,1}, mint={.51,.94,.76,1},
    green={.075,.22,.185,1}, amber={1,.69,.38,1}, brown={.25,.155,.10,1},
    gray={.12,.15,.19,1}, darkText={.04,.17,.13,1}
}
local function backdrop(f, fill, border)
    f:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8", edgeFile="Interface\\Buttons\\WHITE8X8", edgeSize=1})
    f:SetBackdropColor(unpack(fill))
    f:SetBackdropBorderColor(unpack(border))
end
local function label(parent, template, x,y,width)
    local f=parent:CreateFontString(nil,"ARTWORK",template)
    f:SetPoint("TOPLEFT",parent,"TOPLEFT",x,y)
    f:SetWidth(width)
    f:SetJustifyH("LEFT")
    f:SetNonSpaceWrap(true)
    f:SetTextColor(unpack(P.ink))
    return f
end
local function button(parent,width,height,x,y,caption,click,primary)
    local b=CreateFrame("Button",nil,parent,"BackdropTemplate")
    b:SetSize(width,height)
    b:SetPoint("TOPLEFT",parent,"TOPLEFT",x,y)
    backdrop(b,primary and P.mint or P.gray,primary and P.mint or P.edge)
    local s=b:CreateFontString(nil,"ARTWORK","GameFontHighlight")
    s:SetPoint("CENTER")
    s:SetTextColor(unpack(primary and P.darkText or P.ink))
    s:SetText(caption)
    b:SetScript("OnEnter",function(self) self:SetBackdropBorderColor(unpack(P.mint)) end)
    b:SetScript("OnLeave",function(self) self:SetBackdropBorderColor(unpack(primary and P.mint or P.edge)) end)
    b:SetScript("OnClick",click)
    return b,s
end

local W,H=680,552
local w=CreateFrame("Frame",nil,UIParent,"BackdropTemplate")
w:SetSize(W,H)
w:SetPoint("CENTER")
w:SetFrameStrata("DIALOG")
backdrop(w,P.bg,P.edge)
w:SetClampedToScreen(true)
w:EnableMouse(true)
w:SetMovable(true)
w:Hide()
local grip=CreateFrame("Frame",nil,w)
grip:SetPoint("TOPLEFT",w,"TOPLEFT",0,0)
grip:SetSize(W-56,51)
grip:EnableMouse(true)
grip:RegisterForDrag("LeftButton")
grip:SetScript("OnDragStart",function() w:StartMoving() end)
grip:SetScript("OnDragStop",function() w:StopMovingOrSizing() end)

local brand=label(grip,"GameFontNormalLarge",22,-16,570)
brand:SetText("REPROSIGNAL  /  "..tr("TESTLISTE","TEST CHECKLIST"))
brand:SetTextColor(unpack(P.mint))
button(w,32,28,626,-14,"×",function() confirm=false; w:Hide() end)
local title=label(w,"GameFontNormalLarge",22,-53,635)
title:SetMaxLines(2)
local meta=label(w,"GameFontHighlightSmall",22,-104,635)
meta:SetTextColor(unpack(P.muted))
local progress=label(w,"GameFontHighlight",22,-130,635)
local track=w:CreateTexture(nil,"BACKGROUND")
track:SetPoint("TOPLEFT",w,"TOPLEFT",22,-153)
track:SetSize(636,4)
track:SetColorTexture(unpack(P.gray))
local fill=w:CreateTexture(nil,"ARTWORK")
fill:SetPoint("TOPLEFT",track,"TOPLEFT",0,0)
fill:SetSize(1,4)
fill:SetColorTexture(unpack(P.mint))

local scroll=CreateFrame("ScrollFrame",nil,w,"UIPanelScrollFrameTemplate")
scroll:SetPoint("TOPLEFT",w,"TOPLEFT",22,-171)
scroll:SetPoint("BOTTOMRIGHT",w,"BOTTOMRIGHT",-44,94)
local body=CreateFrame("Frame",nil,scroll)
body:SetSize(614,280)
scroll:SetScrollChild(body)
local notice=label(w,"GameFontHighlight",22,-182,620)
local footer=label(w,"GameFontHighlightSmall",22,-475,625)
footer:SetTextColor(unpack(P.muted))
local steps={}
local draw
local needsSave, reloadBlocked
local outcomes={
    {"passed",tr("Bestanden","Passed"),P.green,P.mint},
    {"failed",tr("Fehler","Failed"),P.brown,P.amber},
    {"skipped",tr("Nicht getestet","Not tested"),P.gray,P.muted}
}
for i=1,12 do
    local ix=i
    local row=CreateFrame("Frame",nil,body,"BackdropTemplate")
    row:SetSize(614,100)
    backdrop(row,P.panel,P.edge)
    local heading=label(row,"GameFontHighlight",13,-12,440)
    local badge=label(row,"GameFontHighlightSmall",457,-12,145)
    badge:SetJustifyH("RIGHT")
    local expected=label(row,"GameFontHighlightSmall",13,-35,584)
    expected:SetTextColor(unpack(P.muted))
    local previous=label(row,"GameFontHighlightSmall",13,-60,584)
    previous:SetTextColor(unpack(P.muted))
    local opts={}
    for j,item in ipairs(outcomes) do
        local state=item[1]
        local b,s=button(row,133,26,13+(j-1)*142,-60,item[2],function()
            if active and plan.steps[ix] and RS.record(active,plan,plan.steps[ix].id,state) then
                confirm=false
                draw()
            end
        end)
        opts[j]={b,s}
    end
    steps[i]={row=row,heading=heading,badge=badge,expected=expected,previous=previous,opts=opts}
end

local start=button(w,260,32,22,-503,tr("Test starten","Start test"),function()
    if RS.start(active) then draw() end
end,true)
local finish, finishText=button(w,310,32,22,-503,tr("Testlauf abschließen","Finish test run"),function()
    if not active or active.phase~="running" then return end
    if not confirm then
        for _,step in ipairs(plan.steps) do
            if not active.results[step.id] then confirm=true; draw(); return end
        end
    end
    report=RS.finish(ReproSignalDB,plan)
    if report then active=nil; confirm=false; needsSave=true; draw() end
end,true)
local back=button(w,145,32,345,-503,tr("Weiter testen","Keep testing"),function() confirm=false; draw() end)
local done=button(w,145,32,22,-503,tr("Schließen","Close"),function() w:Hide() end)

local saveReload=button(w,260,32,180,-503,tr("Speichern & neu laden","Save & reload"),function()
    if not needsSave then return end
    if not RS.reloadUI() then reloadBlocked=true; draw() end
end,true)

local function summary(count)
    return string.format(tr("%d bestanden  ·  %d Fehler  ·  %d nicht getestet", "%d passed  ·  %d failed  ·  %d not tested"),
        count.passed,count.failed,count.skipped)
end
draw=function()
    local running=active and active.phase=="running"
    local total=(active or report) and #plan.steps or 0
    local count={passed=0,failed=0,skipped=0}
    local result={}
    if active then result=active.results
    elseif report then
        for _,r in ipairs(report.results) do result[r.id]=r.status end
    end
    local baseline, before=RS.previousReport(ReproSignalDB,report)
    local answered=0
    for _,step in ipairs(total>0 and plan.steps or {}) do
        local s=result[step.id]
        if count[s] then count[s]=count[s]+1; answered=answered+1 end
    end
    title:SetText(total>0 and esc(plan.title) or tr("Deine Testliste","Your test checklist"))
    meta:SetText(total>0 and esc(plan.addon.."  ·  "..plan.id.."  ·  Build "..plan.build) or "")
    if baseline then meta:SetText(esc("Build "..baseline.."  →  "..plan.build.."  ·  "..plan.id)) end
    notice:SetText(not active and not report and (status or tr("Kein aktives Testpaket.","No active test pack.")) or "")
    progress:SetText(report and summary(count) or (active and
        (string.format(tr("%d/%d bewertet  ·  %d offen","%d/%d marked  ·  %d pending"),answered,total,total-answered)) or ""))
    fill:SetWidth(math.max(1,total>0 and 636*answered/total or 0))
    if total>0 then track:Show(); fill:Show(); scroll:Show() else track:Hide(); fill:Hide(); scroll:Hide() end

    local y=0
    for i,ui in ipairs(steps) do
        local step=i<=total and plan.steps[i]
        if step then
            local outcome
            for _,item in ipairs(outcomes) do if result[step.id]==item[1] then outcome=item end end
            ui.row:Show()
            backdrop(ui.row,outcome and outcome[3] or P.panel,outcome and outcome[4] or P.edge)
            ui.row:ClearAllPoints()
            ui.row:SetPoint("TOPLEFT",body,"TOPLEFT",0,-y)
            ui.heading:SetText(i..". "..esc(step.text))
            ui.badge:SetText(outcome and outcome[2] or tr("Offen","Pending"))
            ui.badge:SetTextColor(unpack(outcome and outcome[4] or P.muted))
            local detailY=18+math.max(18,ui.heading:GetStringHeight() or 0)
            ui.expected:ClearAllPoints()
            ui.expected:SetPoint("TOPLEFT",ui.row,"TOPLEFT",13,-detailY)
            ui.expected:SetText(tr("Erwartet: ","Expected: ")..esc(step.expected))
            local buttonsY=detailY+math.max(16,ui.expected:GetStringHeight() or 0)+8
            local was=before and before[step.id]
            if was then
                local prevText=""
                for _,item in ipairs(outcomes) do if was==item[1] then prevText=item[2] end end
                ui.previous:ClearAllPoints()
                ui.previous:SetPoint("TOPLEFT",ui.row,"TOPLEFT",13,-buttonsY)
                ui.previous:SetText(tr("Vorher: ","Before: ")..prevText)
                ui.previous:Show()
                buttonsY=buttonsY+math.max(16,ui.previous:GetStringHeight() or 0)+6
            else
                ui.previous:Hide()
            end
            for j,pair in ipairs(ui.opts) do
                local b,s=pair[1],pair[2]
                b:ClearAllPoints()
                b:SetPoint("TOPLEFT",ui.row,"TOPLEFT",13+(j-1)*142,-buttonsY)
                s:SetTextColor(unpack(result[step.id]==outcomes[j][1] and outcomes[j][4] or P.ink))
                if running then b:Show() else b:Hide() end
            end
            local height=buttonsY+(running and 36 or 4)
            ui.row:SetHeight(height)
            y=y+height+7
        else
            ui.row:Hide()
        end
    end
    body:SetHeight(math.max(1,y))
    if scroll:GetVerticalScroll() and scroll:GetVerticalScrollRange() then
        scroll:SetVerticalScroll(math.min(scroll:GetVerticalScroll(),math.max(0,scroll:GetVerticalScrollRange())))
    end
    if active and not running then start:Show() else start:Hide() end
    if running then finish:Show() else finish:Hide() end
    if confirm then back:Show() else back:Hide() end
    if not active then done:Show() else done:Hide() end
    if needsSave then saveReload:Show() else saveReload:Hide() end
    finishText:SetText(confirm and tr("Abschluss bestätigen","Confirm finish") or tr("Testlauf abschließen","Finish test run"))
    footer:SetText(reloadBlocked and tr("Im Kampf nicht verfügbar. Versuch es nach dem Kampf.", "Unavailable during combat. Try again after combat.")
        or needsSave and tr("Neu laden, um diesen Bericht auf die Festplatte zu schreiben.","Reload to write this report to disk.")
        or report and tr("Abgeschlossen. Der Bericht ist gespeichert.","Finished. The report is saved.")
        or confirm and tr("Offene Schritte werden als „Nicht getestet“ gespeichert.","Pending steps will be saved as “Not tested”.")
        or running and tr("Du kannst das Fenster schließen. Öffne es mit /reprosignal erneut.","You can close the window and reopen it with /reprosignal.")
        or active and tr("Lies die Liste und starte den Test, wenn du bereit bist.","Review the checklist and start the run when ready.") or "")
end

local function fit()
    if not UIParent then return end
    local sw,sh=UIParent:GetWidth(),UIParent:GetHeight()
    if sw and sh and sw>0 and sh>0 then w:SetScale(math.min(1,sw/(W+26),sh/(H+26))) end
end
local function show()
    fit(); w:Show(); draw()
end
local f=CreateFrame("Frame")
f:RegisterEvent("PLAYER_LOGIN")
f:RegisterEvent("DISPLAY_SIZE_CHANGED")
f:SetScript("OnEvent",function(_,event)
    if event=="DISPLAY_SIZE_CHANGED" then fit(); return end
    ReproSignalDB=ReproSignalDB or {schema=1}
    plan=RS.plan
    local _,build,_,toc=GetBuildInfo()
    local client=tostring(toc).."."..tostring(build)
    local state
    if not plan then return end
    active,state=RS.open(ReproSignalDB,plan,client)
    if state=="different-active" then
        status=tr("Ein anderer Test ist noch offen. Lade erst dessen Testpaket.","Another test is open. Load its original test pack first.")
    elseif state=="invalid-plan" or state=="invalid-db" then
        status=tr("Kein gültiges Testpaket oder Speicherformat.","No valid test pack or storage format.")
    elseif state=="already-finished" then
        for i=#ReproSignalDB.reports,1,-1 do
            local r=ReproSignalDB.reports[i]
            if r.plan_id==plan.id and r.plan_revision==plan.revision and r.build==plan.build and r.addon==plan.addon and r.client==client then report=r; break end
        end
        status=tr("Dieser Testlauf ist bereits abgeschlossen.","This test run is already finished.")
    end
    if active then show() end
end)
SLASH_REPROSIGNAL1="/reprosignal"
function RS.reloadUI()
    if InCombatLockdown and InCombatLockdown() then return false end
    ReloadUI()
    return true
end
RS.toggleWindow=function() if w:IsShown() then confirm=false; w:Hide() else show() end end
SlashCmdList.REPROSIGNAL=RS.toggleWindow
-- This accepts only IDs from the active plan. No traces or player data.
ReproSignalCheckpoint=function(addon,id) return active and RS.checkpoint(active,plan,addon,id) or false end
