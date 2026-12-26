local UI = {}
local rgb = Color3.fromRGB
UI.bg = rgb(15,19,28)
UI.panel = rgb(26,33,46)
UI.button = rgb(41,52,71)
UI.ink = rgb(237,242,252)
UI.dim = rgb(164,179,202)
UI.accent = rgb(95,235,201)
UI.warning = rgb(255,191,102)
UI.red = rgb(255,139,145)

function UI.make(parent, class, props)
    local obj = Instance.new(class)
    for k,v in pairs(props) do obj[k] = v end
    obj.Parent = parent
    return obj
end
function UI.round(obj)
    UI.make(obj,"UICorner",{CornerRadius=UDim.new(0,7)})
    return obj
end
function UI.place(obj,x,y,w,h,scaleX,scaleY,scaleW,scaleH)
    obj.Position = UDim2.new(scaleX or 0,x,scaleY or 0,y)
    obj.Size = UDim2.new(scaleW or 0,w,scaleH or 0,h)
    return obj
end
function UI.frame(parent,color)
    return UI.make(parent,"Frame",{BackgroundColor3=color,BorderSizePixel=0})
end
function UI.label(parent,text,size,color,bold)
    return UI.make(parent,"TextLabel",{
        BackgroundTransparency=1, Text=text,TextColor3=color or UI.ink,
        Font=bold and Enum.Font.GothamBold or Enum.Font.Gotham,
        TextXAlignment=Enum.TextXAlignment.Left,TextSize=size or 13,
        TextTruncate=Enum.TextTruncate.AtEnd,
    })
end
function UI.action(parent,text,callback,highlight)
    local b = UI.round(UI.make(parent,"TextButton",{
        BackgroundColor3=highlight and UI.accent or UI.button, Text=text,
        TextColor3=highlight and UI.bg or UI.ink, Font=Enum.Font.GothamBold,
        TextSize=13, BorderSizePixel=0, TextTruncate=Enum.TextTruncate.AtEnd,
    }))
    b.Activated:Connect(callback)
    return b
end
function UI.input(parent,hint,multi)
    local box = UI.round(UI.make(parent,"TextBox",{
        Text="", PlaceholderText=hint, PlaceholderColor3=UI.dim, TextColor3=UI.ink,
        TextXAlignment=Enum.TextXAlignment.Left,
        TextYAlignment=multi and Enum.TextYAlignment.Top or Enum.TextYAlignment.Center,
        Font=Enum.Font.Code, TextSize=14, ClearTextOnFocus=false, MultiLine=multi or false,
        BackgroundColor3=UI.panel, BorderSizePixel=0, TextWrapped=multi or false,
        ClipsDescendants=true,
    }))
    UI.make(box,"UIPadding",{PaddingLeft=UDim.new(0,10),PaddingRight=UDim.new(0,10),
        PaddingTop=UDim.new(0,multi and 9 or 0)})
    return box
end
function UI.scroll(parent)
    local area = UI.make(parent,"ScrollingFrame",{
        CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y,
        ScrollingDirection=Enum.ScrollingDirection.Y, BackgroundTransparency=1,
        BorderSizePixel=0, ScrollBarThickness=4,ScrollBarImageColor3=UI.dim,
    })
    UI.make(area,"UIListLayout",{Padding=UDim.new(0,6),SortOrder=Enum.SortOrder.LayoutOrder})
    return area
end
return UI
