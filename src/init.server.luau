if not plugin then return end
local Core = require(script.Core)
local Scan = require(script.Scan)
local U = require(script.UI)
local at, label, action = U.place, U.label, U.action
local history = game:GetService("ChangeHistoryService")
local run = game:GetService("RunService")
local toolbar = plugin:CreateToolbar("BloxTrace")
local button = toolbar:CreateButton("BloxTraceToggle","BloxTrace • Asset diagnostics","","BloxTrace")
button.ClickableWhenViewportHidden = true
local info = DockWidgetPluginGuiInfo.new(Enum.InitialDockState.Float,false,false,440,530,360,485)
local widget = plugin:CreateDockWidgetPluginGuiAsync("BloxTraceDock_v11",info)
widget.Title = "BloxTrace"
widget.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
-- Studio may ignore the declared minimum when stacking docks.
local viewport = at(U.make(widget,"ScrollingFrame",{
    BackgroundColor3=U.bg, BorderSizePixel=0, ScrollBarThickness=6,
    ScrollBarImageColor3=U.accent, ScrollingDirection=Enum.ScrollingDirection.XY,
    CanvasSize=UDim2.fromOffset(360,485),
}),0,0,0,0,0,0,1,1)
local root = U.frame(viewport,U.bg)
local function resize()
    local size = viewport.AbsoluteSize
    local width = math.max(360,size.X - (size.Y < 485 and 7 or 0))
    local height = math.max(485,size.Y - (size.X < 360 and 7 or 0))
    root.Size = UDim2.fromOffset(width,height)
    viewport.CanvasSize = root.Size
end
viewport:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
resize()
local fr = plugin:GetSetting("fr")
if fr == nil then fr = true end
local function T(a,b) if fr then return a else return b end end

local data = {rows={},total=0,skipped=0,scripts=0,linked=0,unknown=0}
local mode, page, perPage = 1,1,35
local query, pasted, useHistory = "","",true
local status, busy, generation, scanned = "",false,0,false
local scan, home, details, logs, report, render
local list, stats, counter, feedback, scanButton, filterButton
local function reasons()
    return {
        load=T("Échec du chargement","Load failed"),
        access=T("Accès à vérifier","Check access"),
        missing=T("Introuvable","Not found"),
        archived=T("Archivé","Archived"),
        reference=T("Référence","Reference"),
    }
end
local function hint(row)
    if not row.object then
        return T("Aucun emplacement trouvé. Vérifie les ressources créées en jeu et les identifiants calculés.",
            "No location found. Check runtime objects and dynamically constructed IDs.")
    end
    return ({
        load=T("Vérifie le type de ressource et reteste le chargement avant de modifier le projet.",
            "Verify the asset type and retry loading before editing."),
        access=T("Vérifie les autorisations de l’expérience dans le Creator Hub.",
            "Check the experience permissions in Creator Hub."),
        missing=T("Vérifie l’identifiant et la disponibilité de la ressource.",
            "Verify the ID and whether the asset is still available."),
        archived=T("Vérifie si la ressource peut être restaurée ou choisis un autre ID.",
            "Check whether you can restore this asset or use another ID."),
        reference=T("Aucune erreur associée dans les messages analysés. Disponibilité non vérifiée.",
            "No matching error in the scanned messages. Availability is unverified."),
    })[row.reason]
end
local function header(title)
    root:ClearAllChildren()
    at(action(root,"‹ "..T("Retour","Back"),home),12,12,85,31)
    at(label(root,title,17,U.ink,true),111,12,-123,31,0,0,1)
end
local function line(parent,str,y,h,color)
    local l = at(label(parent,str,13,color or U.dim),16,y,-32,h,0,0,1)
    l.TextWrapped = true
    return l
end
local function showRow(r)
    local card = at(action(list,"",function() if not busy then details(r) end end),0,0,-8,75,0,0,1)
    card.BackgroundColor3 = U.panel
    local tone = r.count == 0 and U.dim or (r.object and U.warning or U.red)
    at(U.round(U.frame(card,tone)),0,9,3,-18,0,0,0,1)
    at(label(card,r.kind.."   /   "..r.id,14,U.ink,true),13,6,-36,20,0,0,1)
    at(label(card,r.path,13,U.dim),13,27,-25,19,0,0,1)
    local tag = r.line and ("L"..r.line) or r.field
    if not r.object then tag = T("Sans source","Unmatched") end
    local count = r.count > 0 and ("  ×"..r.count) or ""
    at(label(card,tag.."   ·   "..reasons()[r.reason]..count,12,tone,true),13,48,-24,20,0,0,1)
    at(label(card,"›",22,U.dim),-23,5,20,20,1)
end
render = function()
    for _,child in ipairs(list:GetChildren()) do
        if not child:IsA("UIListLayout") then child:Destroy() end
    end
    local rows = Core.filter(data.rows,query,mode)
    local pages = math.max(1,math.ceil(#rows/perPage))
    page = math.clamp(page,1,pages)
    local modes = {T("Tout","All"),T("Signalés","Flagged"),T("Sans source","Unmatched"),"Scripts"}
    filterButton.Text = modes[mode].."  ›"
    counter.Text = #rows..(#rows==1 and T(" résultat   ·   "," result   ·   ") or T(" résultats   ·   "," results   ·   "))..page.." / "..pages
    stats.Text = data.total..T(" objets   ·   "," objects   ·   ")..data.linked..
        T(" liens signalés   ·   "," flagged refs   ·   ")..data.unknown..T(" sans source"," unmatched")
    feedback.Text = status
    for i=(page-1)*perPage+1,math.min(page*perPage,#rows) do showRow(rows[i]) end
    list.CanvasPosition = Vector2.zero
    if #rows == 0 then
        local msg = not scanned and T("Lance une analyse ou colle un message de la console.",
            "Scan the project or paste an Output message.") or T("Aucun résultat pour cette recherche.","No results for this search.")
        local l = at(label(list,msg,14,U.dim),0,0,-12,74,0,0,1)
        l.TextWrapped = true
        l.TextXAlignment = Enum.TextXAlignment.Center
    end
end
home = function()
    root:ClearAllChildren()
    at(label(root,"BloxTrace",21,U.ink,true),13,8,145,30)
    at(label(root,"1.1",12,U.accent,true),132,9,46,29)
    at(action(root,fr and "EN" or "FR",function()
        fr = not fr
        pcall(function() plugin:SetSetting("fr",fr) end)
        status = ""
        home()
    end),-59,9,46,29,1)
    scanButton = at(action(root,busy and T("Arrêter","Stop") or T("Analyser","Scan"),function()
        if busy then
            generation = generation + 1
            busy = false
            status = T("Analyse annulée.","Scan cancelled.")
            home()
        else scan() end
    end,true),12,49,-6,36,0,0,0.42)
    at(action(root,T("Journal","Logs"),function() if not busy then logs() end end),12,49,-6,36,0.42,0,0.28)
    at(action(root,"JSON",function() if not busy then report() end end),12,49,-24,36,0.7,0,0.3)
    at(label(root,T("PROJET   /   RÉFÉRENCES","PROJECT   /   REFERENCES"),11,U.accent,true),13,96,-26,18,0,0,1)
    stats = at(label(root,"",12,U.dim),13,115,-26,21,0,0,1)
    local box = at(U.input(root,T("ID, chemin, type…","ID, path, type…")),12,143,-155,34,0,0,1)
    box.Text = query
    filterButton = at(action(root,"",function()
        mode = mode%4 + 1
        page = 1
        render()
    end),-136,143,124,34,1)
    list = at(U.scroll(root),12,188,-18,-269,0,0,1,1)
    counter = at(label(root,"",13,U.ink,true),13,-74,-118,30,0,1,1)
    at(action(root,"‹",function() page = page - 1 render() end),-99,-74,40,30,1,1)
    at(action(root,"›",function() page = page + 1 render() end),-53,-74,40,30,1,1)
    feedback = line(root,"",0,36,U.dim)
    feedback.Position = UDim2.new(0,13,1,-40)
    box:GetPropertyChangedSignal("Text"):Connect(function()
        query = box.Text
        page = 1
        render()
    end)
    render()
end
scan = function(note)
    if busy then return end
    generation = generation + 1
    local token = generation
    busy = true
    status = T("Analyse en cours…","Scanning…")
    home()
    task.spawn(function()
        local log = {}
        local unavailable = false
        local ok,result = pcall(function()
            if useHistory then
                local success,entries = pcall(function() return game:GetService("LogService"):GetLogHistory() end)
                if success then
                    for _,event in ipairs(entries) do
                        if event.messageType == Enum.MessageType.MessageError or event.messageType == Enum.MessageType.MessageWarning then
                            Core.ingest(log,event.message)
                        end
                    end
                else unavailable = true end
            end
            Core.ingest(log,pasted)
            return Scan.run(log,function(n)
                if token ~= generation then return false end
                feedback.Text = T("Analyse… ","Scanning… ")..n
                return true
            end)
        end)
        if token ~= generation then return end
        busy = false
        if ok and result then
            data,scanned,page = result,true,1
            status = (note or "")..data.scripts.." scripts  ·  "..data.skipped..T(" lectures ignorées"," skipped reads")
            if unavailable then status = status..T("  ·  Journal inaccessible","  ·  History unavailable") end
        else
            status = T("Analyse interrompue. Voir la console.","Scan failed. See Output.")
            warn("BloxTrace: "..tostring(result))
        end
        home()
    end)
end

logs = function()
    header(T("Journal Roblox","Roblox Output"))
    local enabled = useHistory
    local toggle
    local function refresh()
        toggle.Text = T("Historique Studio   /   ","Studio history   /   ")..(enabled and "ON" or "OFF")
        toggle.TextColor3 = enabled and U.accent or U.dim
    end
    toggle = at(action(root,"",function() enabled = not enabled refresh() end),13,58,-26,34,0,0,1)
    refresh()
    line(root,T("Colle les erreurs ici. Désactive l’historique pour isoler une session ou tester la démo.",
        "Paste errors here. Switch history off to isolate a session or test the demo."),100,52)
    local box = at(U.input(root,"Failed to load sound rbxassetid://…",true),13,160,-26,-228,0,0,1,1)
    box.Text = pasted
    at(action(root,T("Effacer","Clear"),function() box.Text="" end),13,-52,94,37,0,1)
    at(action(root,T("Appliquer et analyser","Apply & scan"),function()
        pasted,useHistory = box.Text,enabled
        page,query,mode = 1,"",1
        scan()
    end,true),115,-52,-128,37,0,1,1)
end

report = function()
    header(T("Rapport JSON","JSON report"))
    local rows = Core.filter(data.rows,query,mode)
    line(root,T("Toutes les pages du filtre actif. Clique dans le texte puis Ctrl+A et Ctrl+C. Aucun code source inclus.",
        "All pages of the current filter. Click the text, then Ctrl+A and Ctrl+C. No source code included."),53,56)
    local payload = {version="1.1",objects=data.total,skippedReads=data.skipped,scripts=data.scripts,
        matches=#rows, rows=Core.report(rows)}
    local ok,json = pcall(function() return game:GetService("HttpService"):JSONEncode(payload) end)
    if not ok then
        line(root,T("Échec JSON. Essaie un filtre plus précis.","JSON error. Try a narrower filter."),118,48,U.red)
        return
    end
    -- Split at UTF-8 boundaries so large reports are still copyable.
    local chunks, offset = {},1
    while offset <= #json do
        local boundary = math.min(offset+12000,#json+1)
        while boundary <= #json and json:byte(boundary)>=128 and json:byte(boundary)<192 do
            boundary = boundary - 1
        end
        table.insert(chunks,json:sub(offset,boundary-1))
        offset = boundary
    end
    local box = at(U.input(root,"",true),13,117,-26,-188,0,0,1,1)
    local pos = 1
    local count = at(label(root,"",13,U.accent,true),13,-55,-126,36,0,1,1)
    local function display(n)
        pos = math.clamp(n,1,#chunks)
        box.Text = chunks[pos]
        count.Text = #rows..T(" lignes  ·  Bloc "," rows  ·  Chunk ")..pos.."/"..#chunks
    end
    at(action(root,"‹",function() display(pos-1) end),-104,-55,42,36,1,1)
    at(action(root,"›",function() display(pos+1) end),-55,-55,42,36,1,1)
    display(1)
end

details = function(r)
    header(reasons()[r.reason])
    line(root,r.kind.."   /   "..r.id.."   ·   "..r.count.." msg",52,25,U.accent)
    local path = r.path..(r.line and ("  ·  L"..r.line) or (r.object and ("."..r.field) or ""))
    local location = at(U.input(root,"",true),13,82,-26,60,0,0,1)
    location.Text = path
    location.TextEditable = false
    line(root,hint(r),146,62)
    if not r.object then return end
    local msg = line(root,"",400,60,U.warning)
    at(action(root,r.line and T("Ouvrir la ligne","Open line") or T("Sélectionner dans Explorer","Select in Explorer"),function()
        local ok,found = pcall(Scan.jump,r)
        if not ok or not found then msg.Text = T("Emplacement inaccessible. Relance l’analyse.","Location unavailable. Rescan.") end
    end),13,215,-26,36,0,0,1)
    if not r.editable or run:IsRunning() then
        line(root,r.line and T("Correspondance textuelle possible, y compris dans un commentaire. Vérifie le code manuellement.",
            "Possible text match, including comments. Review the code manually.") or
            T("Lecture seule. Modification réservée aux propriétés compatibles en mode édition.",
            "Read-only. Only supported properties can be changed in edit mode."),266,82)
        return
    end
    line(root,T("REMPLACER CETTE PROPRIÉTÉ","REPLACE THIS PROPERTY"),259,26,U.accent)
    local box = at(U.input(root,T("Nouvel ID numérique","New numeric ID")),13,290,-26,36,0,0,1)
    local staged
    local apply
    local preview = T("Prévisualiser","Preview")
    apply = at(action(root,preview,function()
        local id = Core.id(box.Text)
        if not id or id == r.id then
            msg.Text = T("Saisis un autre ID numérique positif.","Enter a different positive numeric ID.")
            return
        end
        if id ~= staged then
            staged = id
            apply.Text = T("Confirmer le remplacement","Confirm replacement")
            msg.Text = r.id.."  →  "..id..T("\nVérifie les droits. Ctrl+Z pour annuler.","\nCheck access. Undo with Ctrl+Z.")
            return
        end
        if run:IsRunning() then return end
        staged = nil
        apply.Text = preview
        local ok,changed,reason = pcall(Core.change,r,id,history,Enum.FinishRecordingOperation,game)
        if ok and changed then
            query,mode = id,1
            scan(T("Modifié · Ctrl+Z  /  ","Updated · Ctrl+Z  /  "))
        elseif reason == "stale" then
            msg.Text = T("Objet modifié depuis l’analyse. Relance-la.","Object changed since scan. Rescan first.")
        else
            msg.Text = T("Édition indisponible. Vérifie la propriété et l’historique.","Edit unavailable. Check the property and undo history.")
        end
    end,true),13,342,-26,38,0,0,1)
    box:GetPropertyChangedSignal("Text"):Connect(function()
        staged = nil
        apply.Text = preview
        msg.Text = ""
    end)
end

button.Click:Connect(function() widget.Enabled = not widget.Enabled end)
widget:GetPropertyChangedSignal("Enabled"):Connect(function()
    button:SetActive(widget.Enabled)
end)
plugin.Unloading:Connect(function() generation = generation + 1 end)
button:SetActive(widget.Enabled)
home()
