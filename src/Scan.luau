local Core = require(script.Parent.Core)
local editor = game:GetService("ScriptEditorService")
local Scan = {}
local services = {
    "Workspace","Lighting","SoundService","ReplicatedFirst","ReplicatedStorage",
    "ServerStorage","ServerScriptService","StarterGui","StarterPack","StarterPlayer",
    "Teams","MaterialService","TextChatService"
}

-- Only allow replacement of simple, literal content properties.
local fields = {
    Sound={"SoundId"}, Animation={"AnimationId"}, AudioPlayer={"AssetId"},
    ImageButton={"Image","HoverImage","PressedImage"}, ImageLabel={"Image"},
    Decal={"Texture"}, Texture={"Texture"}, ParticleEmitter={"Texture"},
    Beam={"Texture"}, Trail={"Texture"}, VideoFrame={"Video"},
    MeshPart={"MeshId","TextureID"}, SpecialMesh={"MeshId","TextureId"},
    Shirt={"ShirtTemplate"}, Pants={"PantsTemplate"}, ShirtGraphic={"Graphic"},
    CharacterMesh={"MeshId","BaseTextureId","OverlayTextureId"},
    SurfaceAppearance={"ColorMap","MetalnessMap","NormalMap","RoughnessMap"},
    MaterialVariant={"ColorMap","MetalnessMap","NormalMap","RoughnessMap"},
    Sky={"SkyboxBk","SkyboxDn","SkyboxFt","SkyboxLf","SkyboxRt","SkyboxUp","SunTextureId","MoonTextureId"},
    ScrollingFrame={"TopImage","MidImage","BottomImage"},
    Tool={"TextureId"}, ClickDetector={"CursorIcon"},
}
local scripts = {Script=true, LocalScript=true, ModuleScript=true}

function Scan.run(log, progress)
    local result = {rows={}, total=0, skipped=0, scripts=0}
    local function inspect(obj)
        local class = obj.ClassName
        if scripts[class] then
            local ok, source = pcall(editor.GetEditorSource,editor,obj)
            if not ok then ok, source = pcall(function() return obj.Source end) end
            if not ok or type(source) ~= "string" then
                result.skipped = result.skipped + 1
                return
            end
            result.scripts = result.scripts + 1
            local path = obj:GetFullName()
            Core.source(source, log, function(id,line)
                table.insert(result.rows,{object=obj,id=id,field="Source",path=path,kind=class,line=line})
            end)
        elseif fields[class] then
            for _,key in ipairs(fields[class]) do
                local ok,v = pcall(function() return obj[key] end)
                if not ok then
                    result.skipped = result.skipped + 1
                elseif v and v ~= "" then
                    local s = tostring(v)
                    local seen = {}
                    local function add(id)
                        if seen[id] or not Core.id(id) then return end
                        seen[id] = true
                        local editable = type(v)=="string" and s=="rbxassetid://"..id
                            and not (class=="MeshPart" and key=="MeshId")
                        table.insert(result.rows,{object=obj,id=id,field=key,path=obj:GetFullName(),
                            kind=class,editable=editable,original=v})
                    end
                    if Core.id(s) then add(Core.id(s)) else Core.ids(s,add) end
                end
            end
        end
    end
    local last = os.clock()
    for _,name in ipairs(services) do
        local service = game:FindFirstChildOfClass(name)
        if service then
            for _,obj in ipairs(service:GetDescendants()) do
                result.total = result.total + 1
                if not pcall(inspect,obj) then result.skipped = result.skipped + 1 end
                if os.clock() - last > 0.012 then
                    if not progress(result.total) then return nil end
                    task.wait()
                    last = os.clock()
                end
            end
        end
    end
    result.linked,result.unknown = Core.join(result.rows,log)
    return result
end

function Scan.jump(row)
    if not row.object or not row.object:IsDescendantOf(game) then return false end
    game:GetService("Selection"):Set({row.object})
    if row.line then
        if not editor:OpenScriptDocumentAsync(row.object) then return false end
        local doc = editor:FindScriptDocument(row.object)
        if not doc then return false end
        return doc:RequestSetSelectionAsync(row.line,1)
    end
    return true
end
return Scan
