-- LotUnit 1.5. Text bytes for the Russian client use Windows-1251. All prices are integer copper amounts before division.
local key = common.GetAddonName()
local cfg = userMods.GetGlobalConfigSection(key) or {}
local menu, failed, lastError = false, false, nil
local widgets, watched = {}, {}
local floor, min, max = math.floor, math.min, math.max
local sx,sy=1,1
local function child(w,name)
    return w and w:GetChildUnchecked(name,false)
end
local templates = child(mainForm,"Templates")
local native,tries={},0
local function readCoins(root,depth)
    if depth>7 or (native.Gold and native.Silver and native.Copper) then return end
    for _,w in ipairs(root:GetNamedChildren()) do
        local tex=w:GetBackgroundTexture()
        if tex then
            local t=common.GetTextureInfo(tex)
            local path=t and string.lower((t.binaryFile or "").." "..(t.xdbFile or "")) or ""
            for _,kind in ipairs({"Gold","Silver","Copper"}) do
                local word=string.lower(kind)
                if string.find(path,"coin"..word,1,true) or string.find(path,word.."coin",1,true) then
                    native[kind]=tex
                end
            end
        end
        readCoins(w,depth+1)
    end
end
local function put(kind,name,x,y,width,height,str,color,size,align)
    local entry = widgets[name]
    if not entry then
        local w = mainForm:CreateChildByDesc(child(templates,kind):GetWidgetDesc())
        w:SetName(name)
        entry = {w=w}
        widgets[name]=entry
        if kind=="Block" then w:SetBackgroundColor(color) end
    end
    local w=entry.w
    if native[kind] and entry.texture~=native[kind] then
        pcall(w.SetBackgroundTexture,w,native[kind])
        entry.texture=native[kind]
    end
    x,y,width,height=floor(x*sx+.5),floor(y*sy+.5),width,height
    if entry.x~=x or entry.y~=y or entry.width~=width or entry.height~=height then
        local p=w:GetPlacementPlain()
        p.alignX,p.alignY=WIDGET_ALIGN_LOW_ABS,WIDGET_ALIGN_LOW_ABS
        p.posX,p.posY,p.sizeX,p.sizeY=x,y,width,height
        w:SetPlacementPlain(p)
        entry.x,entry.y,entry.width,entry.height=x,y,width,height
    end
    if kind=="Text" and (entry.size~=size or entry.color~=color or entry.align~=align) then
        w:SetFormat('<html fontname="AllodsWest" fontsize="'..size..'" color="0xff'..color..'" alignx="'..align..'" aligny="middle" shadow="1" outline="1"><r name="value"/></html>')
        entry.size,entry.color,entry.str,entry.align=size,color,nil,align
    end
    if str and str~=entry.str then
        w:SetVal(kind=="Press" and "button_label" or "value",userMods.ToWString(str))
        entry.str=str
    end
    if not entry.visible then w:Show(true) end
    entry.used,entry.visible=true,true
end
local dark={r=.055,g=.10,b=.086,a=.995}
local alt={r=.082,g=.14,b=.119,a=.995}
local bronze={r=.25,g=.137,b=.052,a=1}
local trim={r=.63,g=.45,b=.18,a=1}
local bar={r=.29,g=.285,b=.17,a=1}
local rate
local function readRate()
    if currencyExchange and currencyExchange.IsServiceActive() then
        local r=currencyExchange.CalcBuyRate()
        if type(r)=="number" and r>0 then return r end
    end
end
local function crystals(total,n)
    if not rate then return "\205\229\242 \234\243\240\241\224" end
    return tostring(math.ceil(total/(n*rate))).." \234\240\232"
end
local function divider() return cfg.kri and not cfg.noBid and 74 or 54 end
local function header(x,y,width,compact,hh)
    put("Block","Head",x,y,width,hh,nil,bronze)
    put("Block","Top",x,y,width,1,nil,trim)
    put("Block","Base",x,y+hh-1,width,1,nil,trim)
    if not compact then
        put("Text","Lot",x,y,divider(),hh,"\194 \235\238\242\229","ebd6ae",13,"center")
    end
    local left=compact and 0 or divider()
    put("Text","Title",x+left,y,width-left-38,hh,"\194\251\234\243\239 \231\224 1 \248\242.","ffe5a0",16,"center")
    put("Press","Options",x+width-36,y+1,34,hh-2,menu and "x" or "...")
    if menu then
        local items={{"bid","\209\242\224\226\234\224 \231\224 \248\242\243\234\243",not cfg.noBid},{"kri","\214\229\237\224 \226 \234\240\232",cfg.kri}}
        if cfg.kri then
            local ry=y+(compact and 96 or -96)
            local desc=rate and ("1 \234\240\232 = "..string.format("%.4f",rate/10000):gsub("0+$",""):gsub("%.$",""):gsub("%.",",").." \231\238\235.") or "\202\243\240\241 \237\229\228\238\241\242\243\239\229\237"
            put("Block","RateBox",x,ry,width,32,nil,dark)
            put("Text","Rate",x+2,ry,width-4,32,desc,"98e0ff",13,"center")
        end
        for i,v in ipairs(items) do
            local yy=y+(compact and 32 or -32)*i
            put("Block","Set"..i,x,yy,width,32,nil,i%2==0 and alt or dark)
            put("Text","Label"..i,x+10,yy,width-85,32,v[2],"f5e8ca",14,"left")
            put("Press",v[1],x+width-69,yy+1,67,30,v[3] and "\194\234\235" or "\194\251\234\235")
        end
    end
end
local coins={"Gold","Silver","Copper"}
local colors={"ffe480","e0ecf7","ffb588"}
local function amount(key,total,n,right,y,h,font,limit)
    local v=math.ceil(total/n)
    local g,s,c=floor(v/10000),floor(v/100)%100,v%100
    local digits=tostring(g)
    digits=digits:reverse():gsub("(%d%d%d)","%1 "):reverse():gsub("^ ","")
    local values={g>0 and digits,s>0 and tostring(s),c>0 and tostring(c)}
    local chars,count=0,0
    for j=1,3 do
        if values[j] then chars=chars+#values[j] count=count+1 end
    end
    local icon=min(16/sx,font)
    font=min(font,max(9,floor((limit-(icon+10)*count+3)/(chars*.62))))
    local function span()
        local w=-3
        for j=1,3 do
            if values[j] then w=w+icon+10+math.ceil(#values[j]*font*.62) end
        end
        return w
    end
    while span()>limit and icon>8 do icon=icon-1 end
    if span()>limit and values[1] then values[1]=tostring(g) end
    while span()>limit and font>7 do font=font-1 end
    for j=3,1,-1 do
        local val=values[j]
        if val then
            local id=key..coins[j]
            local w=math.ceil(#val*font*.62)+6
            put(coins[j],id.."Icon",right-icon,y+(h-icon)/2,icon,icon)
            right=right-icon-1
            put("Text",id,right-w,y,w,h,val,colors[j],font,"right")
            right=right-w-3
        end
    end
end
local function drawRow(i,id,x,y,width,h,compact)
    local info=auction.GetAuctionInfo(id)
    if not info or not info.itemId then return end
    local stack=itemLib.GetStackInfo(info.itemId)
    local n=stack and stack.count
    if not n or n<1 then return end
    local buy=info.buyoutPrice or 0
    local bid=max(info.currentBid or 0,info.startPrice or 0)
    local two=not cfg.noBid and bid>0
    local kri=cfg.kri and buy>0 and crystals(buy,n)
    local right=x+width-10
    if compact then
        local yy=y+h-20
        put("Block","SmallBG"..i,x,yy,width,19,nil,dark)
        local label=buy>0 and "\194\251\234\243\239" or (two and "\209\242\224\226\234\224" or "\205\229\242 \226\251\234\243\239\224")
        if kri then
            put("Text","MiniKri"..i,x+3,yy,77,19,kri,"98e0ff",11,"left")
            amount("Mini"..i,buy,n,right,yy,19,13,width-92)
            return
        end
        put("Text","Small"..i,x+5,yy,buy<=0 and not two and width-10 or 55,19,label,"ffe6af",12,"left")
        if buy>0 or two then amount("Mini"..i,buy>0 and buy or bid,n,right,yy,19,13,width-66) end
        return
    end
    put("Block","Row"..i,x,y,width,h,nil,i%2==0 and dark or alt)
    put("Block","Line"..i,x,y+h-1,width,1,nil,bar)
    local col=divider()
    put("Block","Rule"..i,x+col,y+4,1,h-8,nil,bar)
    put("Text","Qty"..i,x,y,col,(two and kri) and h*.54 or h*2/3,tostring(n),"bce5d2",n>9999 and 12 or 14,"center")
    local bh=(two or kri) and h*.59 or h*2/3
    if kri then
        put("Text","Kri"..i,x+(two and 3 or col+4),y+bh,two and col-6 or width-col-14,h-bh,kri,"98e0ff",#kri>8 and 10 or 12,two and "center" or "right")
    end
    if buy>0 then
        amount("Buy"..i,buy,n,right,y,bh,14,width-col-16)
    else
        put("Text","None"..i,x+col+5,y,width-col-15,bh,"\205\229\242 \226\251\234\243\239\224","c6c8c0",14,"right")
    end
    if two then
        put("Text","Bid"..i,x+col+6,y+bh,47,h-bh,"\209\242\224\226\234\224","b9cbc3",12,"left")
        amount("Bid"..i,bid,n,right,y+bh,h-bh,13,width-col-67)
    end
end

local function watch(w)
    if w and not watched[w] then
        watched[w]=true
        w:SetOnShowNotification(true)
    end
end
local function paint()
    local form=common.GetAddonMainForm("ContextAuction")
    local win=child(form,"Main")
    watch(win)
    if not win or not win:IsVisibleEx() then menu=false return end
    local list=child(win,"List")
    watch(list)
    if not list or not list:IsVisibleEx() then menu=false return end
    local a,screen=win:GetRealRect(),mainForm:GetRealRect()
    -- ABS positions are physical pixels, sizes use interface units.
    put("Block","Measure",-500,-500,100,100,nil,dark)
    local measure=widgets.Measure.w:GetRealRect()
    local mx,my=measure.x2-measure.x1,measure.y2-measure.y1
    if mx>=50 and mx<=300 then sx=mx/100 end
    if my>=50 and my<=300 then sy=my/100 end
    local width=256
    local compact=false
    local x=(a.x2+3)/sx
    if x+width>screen.x2/sx then
        if a.x1/sx-width>=screen.x1/sx+3 then x=a.x1/sx-width-3
        else x=(a.x1+202)/sx width=math.min(width,256/sx) compact=true end
    end
    local first=(child(list,"Line00") or child(list,"Line0")) and 0 or 1
    local function lineAt(i)
        local k=i+first
        return child(list,string.format("Line%02d",k)) or child(list,"Line"..k)
    end
    local top=lineAt(0)
    if tries<3 and not (native.Gold and native.Silver and native.Copper) then
        tries=tries+1
        local balance=win:GetChildUnchecked("Money",true)
        if balance then pcall(readCoins,balance,0) end
        if top then pcall(readCoins,top,0) end
        if tries==1 then pcall(readCoins,win,0) end
    end
    local rect=top and top:GetRealRect()
    local step=62
    local y=a.y1+244
    if rect and rect.y2-rect.y1>24 and rect.y1>a.y1+100 then
        y=rect.y1
        local nextLine=lineAt(1)
        local delta=nextLine and nextLine:GetRealRect().y1-y
        if delta and delta>28 and delta<130 then step=delta end
    end
    rate=nil
    if cfg.kri then
        local ok,r=pcall(readRate)
        if ok then rate=r end
    end
    local shift=compact and 0 or floor(step/6+.5)
    local hh=compact and 32 or step/(2*sy)
    header(x,compact and a.y1/sy+5 or (y+shift)/sy-hh,width,compact,hh)
    if failed or auction.IsSearchInProgress() then return end
    local ids=auction.GetAuctions() or {}
    for i=0,7 do
        if ids[i] then
            local line=lineAt(i)
            if not line or line:IsVisibleEx() then
                local rowY=y+step*i
                if line then
                    local r=line:GetRealRect()
                    if r.y2-r.y1>24 and r.y1>a.y1+100 then rowY=r.y1 end
                end
                drawRow(i,ids[i],x,(rowY+shift)/sy,width,step/sy,compact)
            end
        end
    end
end
local function refresh()
    for _,v in pairs(widgets) do v.used=false end
    local ok,err=pcall(paint)
    for _,v in pairs(widgets) do
        if v.visible and (not ok or not v.used) then v.w:Show(false) v.visible=false end
    end
    if not ok and err~=lastError then
        lastError=err
        common.LogInfo(key,tostring(err))
    end
end
common.RegisterReactionHandler(function(p)
    local name=p.sender
    if type(name)~="string" or name=="" then name=p.widget and p.widget:GetName() end
    if name=="Options" then menu=not menu
    else
        if name=="bid" then cfg.noBid=not cfg.noBid
        elseif name=="kri" then cfg.kri=not cfg.kri
        else return end
        userMods.SetGlobalConfigSection(key,cfg)
    end
    refresh()
end,"LotUnitClick")
common.RegisterEventHandler(function(p)
    failed=p and p.sysResult and p.sysResult~="ENUM_AuctionSearchResultMsgResult_SUCCESS"
    refresh()
end,"EVENT_AUCTION_SEARCH_RESULT")
common.RegisterEventHandler(function(p)
    if p.addonName=="ContextAuction" and p.widget then
        local n=p.widget:GetName()
        if n=="Main" or n=="List" then refresh() end
    end
end,"EVENT_WIDGET_SHOW_CHANGED")
for _,event in ipairs({"EVENT_CURRENCY_EXCHANGE_INFO_CHANGED","EVENT_SECOND_TIMER","EVENT_AUCTION_BID_RESULT","EVENT_AUCTION_UPDATE_RESULT","EVENT_AUCTION_DISCARD_RESULT"}) do
    common.RegisterEventHandler(refresh,event)
end
refresh()

