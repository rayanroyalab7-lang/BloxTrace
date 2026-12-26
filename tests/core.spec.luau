local Core
if script then
    Core = require(script.Parent.Core)
else
    Core = require("../src/Core")
end
local passed = 0
local function check(value, label)
    assert(value,label)
    passed = passed + 1
end
local log = {}
Core.ingest(log, [[Failed to load sound rbxassetid://390457804: Requested asset is archived
Failed to load sound rbxassetid://390457804 (rbxassetid://390457804)
Failed to load https://www.roblox.com/asset/?id=12345678: 403 Forbidden
Failed to load asset id: 7777 (not found)
Failed to load rbxassetid://94040001
Loaded rbxassetid://403
Loaded rbxassetid://149403989
ordinary message without an ID]])
check(log["390457804"].reason=="archived","specific reason retained")
check(log["390457804"].count==2,"per-line deduplication")
check(log["12345678"].reason=="access","query URL")
check(log["7777"].reason=="missing","bare ID in diagnostic")
check(log["94040001"].reason=="load","embedded 404")
check(not log["403"] and not log["149403989"],"success ignored")
check(Core.id(" 9876543210123456789 ")=="9876543210123456789","exact large integer")
check(not Core.id("0") and not Core.id("-1") and not Core.id("12.0"),"invalid IDs")
check(not Core.id("123; print()") and not Core.id("001"),"literal only")
local hits = {}
Core.source("x=7777\n\nx='rbxassetid://12345678' -- 12345678\nx=9999\ny=17777",log,function(id,n)
    table.insert(hits,id.."@"..n)
end)
check(#hits==2 and hits[1]=="7777@1" and hits[2]=="12345678@3","line mapping")
local obj = {SoundId="rbxassetid://390457804"}
function obj:IsDescendantOf(root) return root=="game" end
function obj:GetFullName() return "Demo.[Rain]" end
local r = {id="390457804",object=obj,field="SoundId",path=obj:GetFullName(),kind="Sound",
    editable=true,original=obj.SoundId}
local rows = {r,{id="12345678",object={},field="Source",path="Script",kind="Script",line=5},
    {id="33",object={},field="Image",path="Icon",kind="ImageLabel"}}
local linked,unknown = Core.join(rows,log)
check(linked==2 and unknown==2 and #rows==5,"unmatched log IDs")
check(#Core.filter(rows,"",2)==4,"flagged filter")
check(#Core.filter(rows,"",3)==2,"unmatched filter")
check(#Core.filter(rows,"",4)==1,"scripts filter")
check(#Core.filter(rows,"[rain]",1)==1,"literal search")
check(rows[1]==r and rows[#rows].id=="33","rank by count")
local report = Core.report(rows)
check(report[1].object==nil and report[1].original==nil and report[1].path==r.path,"safe projection")
local h = {started=0}
function h:TryBeginRecording()
    self.started = self.started + 1
    if not self.busy then return "rec" end
end
function h:FinishRecording(rec,op)
    assert(rec=="rec")
    self.last = op
end
local function change(id)
    return Core.change(r,id,h,{Commit="commit",Cancel="cancel"},"game")
end
check(not change("abc") and not change(r.id) and h.started==0,"reject bad edits")
obj.SoundId = "moved"
check(not change("1234") and h.started==0,"reject stale result")
obj.SoundId = r.original
h.busy = true
check(not change("1234") and obj.SoundId==r.original,"busy history")
h.busy = false
check(change("1234") and obj.SoundId=="rbxassetid://1234" and h.last=="commit","commit")
r.editable = false
check(not change("5678"),"read only")
r.editable = true
r.object = setmetatable({}, {__index=obj,__newindex=function() error("locked") end})
r.original = obj.SoundId
check(not change("5678") and h.last=="cancel","cancel on failed write")
print("BloxTrace: "..passed.." checks passed")
