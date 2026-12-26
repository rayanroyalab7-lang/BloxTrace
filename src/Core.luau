-- Pure logic. Keep asset IDs as strings, including those beyond double precision.
local Core = {}

function Core.id(value)
    local s = tostring(value):match("^%s*(%d+)%s*$")
    if s and #s <= 20 and not s:match("^0") then return s end
end

function Core.ids(text, emit)
    local lower = string.lower(text)
    for id in lower:gmatch("rbxassetid://(%d+)") do emit(id) end
    for id in lower:gmatch("[?&]id=(%d+)") do emit(id) end
    for id in lower:gmatch("roblox%.com/library/(%d+)") do emit(id) end
    for id in lower:gmatch("roblox%.com/store/asset/(%d+)") do emit(id) end
end

local function classify(s)
    if s:find("archiv") then return "archived" end
    if s:find("permission") or s:find("authorized") or s:find("autorisé")
        or s:find("403") or s:find("access denied") or s:find("not trusted") then
        return "access"
    end
    if s:find("not found") or s:find("404") or s:find("introuvable") then return "missing" end
    if s:find("failed") or s:find("unable to load") or s:find("could not load")
        or s:find("error") or s:find("échec") or s:find("erreur") then return "load" end
end

function Core.ingest(log, message)
    for line in message:gmatch("[^\r\n]+") do
        local s = line:lower()
        local seen = {}
        local function add(raw)
            local id = Core.id(raw)
            if not id or seen[id] then return end
            seen[id] = true
            -- Do not let digits in the ID trigger an HTTP status diagnosis.
            local clean = s:gsub("rbxassetid://%d+", "resource"):gsub("[?&]id=%d+", "")
                :gsub("asset%s*id%s*[:=]?%s*%d+", "asset"):gsub("asset%s+%d+", "asset")
                :gsub("roblox%.com/library/%d+", ""):gsub("roblox%.com/store/asset/%d+", "")
                :gsub("%d%d%d%d+", "")
            local reason = classify(clean)
            if not reason then return end
            local item = log[id] or {count=0}
            item.count = item.count + 1
            if reason ~= "load" or not item.reason then item.reason = reason end
            log[id] = item
        end
        Core.ids(s, add)
        for id in s:gmatch("asset%s*id%s*[:=]?%s*(%d+)") do add(id) end
        for id in s:gmatch("asset%s+(%d+)") do add(id) end
    end
end

function Core.source(text, log, emit)
    local lineNo = 0
    for line in (text .. "\n"):gmatch("(.-)\n") do
        lineNo = lineNo + 1
        local seen = {}
        local function add(id)
            if Core.id(id) and not seen[id] then
                seen[id] = true
                emit(id, lineNo)
            end
        end
        Core.ids(line, add)
        for id in line:gmatch("%f[%w_](%d+)%f[^%w_]") do
            if log[id] then add(id) end
        end
    end
end

function Core.join(rows, log)
    local linked, flagged, unknown = {}, 0, 0
    for _,r in ipairs(rows) do
        local e = log[r.id]
        r.reason, r.count = e and e.reason or "reference", e and e.count or 0
        if e then flagged = flagged + 1 end
        linked[r.id] = true
    end
    for id,e in pairs(log) do
        if not linked[id] then
            unknown = unknown + 1
            table.insert(rows,{id=id, reason=e.reason, count=e.count,
                path="Output", kind="Log", field=""})
        end
    end
    table.sort(rows, function(a,b)
        if a.count ~= b.count then return a.count > b.count end
        if a.id ~= b.id then return a.id < b.id end
        if a.path ~= b.path then return a.path < b.path end
        if a.field ~= b.field then return a.field < b.field end
        return (a.line or 0) < (b.line or 0)
    end)
    return flagged, unknown
end

function Core.filter(rows, query, mode)
    local out = {}
    local q = query:lower()
    for _,r in ipairs(rows) do
        local keep = mode == 1 or (mode == 2 and r.count > 0) or
            (mode == 3 and not r.object) or (mode == 4 and r.line)
        if keep and (q == "" or table.concat({r.id,r.path,r.field,r.kind,r.reason}," "):lower():find(q,1,true)) then
            table.insert(out,r)
        end
    end
    return out
end

function Core.report(rows)
    local result = {}
    for _,r in ipairs(rows) do
        table.insert(result, {id=r.id, path=r.path, property=r.field, kind=r.kind,
            line=r.line, signal=r.reason, messages=r.count})
    end
    return result
end

function Core.change(row, input, history, finish, root)
    local id = Core.id(input)
    if not id or id == row.id or not row.editable then return false,"invalid" end
    local obj = row.object
    if not obj:IsDescendantOf(root) or obj:GetFullName() ~= row.path
        or obj[row.field] ~= row.original then return false,"stale" end
    local rec = history:TryBeginRecording("BloxTraceReplace","BloxTrace • Replace asset")
    if not rec then return false,"busy" end
    local ok = pcall(function() obj[row.field] = "rbxassetid://" .. id end)
    history:FinishRecording(rec, ok and finish.Commit or finish.Cancel)
    if not ok then return false,"locked" end
    return true,"done"
end

return Core
