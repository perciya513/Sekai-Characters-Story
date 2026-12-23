local p = {}
-- 代表色取自萌娘百科《世界计划》角色导航表。新增角色时可在此补充。
local colors = {
    ["初音未来"] = "#33CCBB",
    ["镜音铃"] = "#FFCC11",
    ["镜音连"] = "#FFEE11",
    ["巡音流歌"] = "#FFBBCC",
    ["MEIKO"] = "#DD4444",
    ["KAITO"] = "#3366CC",
    ["星乃一歌"] = "#33AAEE",
    ["天马咲希"] = "#FFDD44",
    ["望月穗波"] = "#EE6666",
    ["日野森志步"] = "#BBDD22",
    ["花里实乃理"] = "#FFCCAA",
    ["桐谷遥"] = "#99CCFF",
    ["桃井爱莉"] = "#FFAACC",
    ["日野森雫"] = "#99EEDD",
    ["小豆泽心羽"] = "#FF6699",
    ["白石杏"] = "#00BBDD",
    ["东云彰人"] = "#FF7722",
    ["青柳冬弥"] = "#0077DD",
    ["天马司"] = "#FFBB00",
    ["凤笑梦"] = "#FF66BB",
    ["草薙宁宁"] = "#33DD99",
    ["神代类"] = "#BB88EE",
    ["宵崎奏"] = "#BB6688",
    ["朝比奈真冬"] = "#8888CC",
    ["东云绘名"] = "#CCAA88",
    ["晓山瑞希"] = "#DDAACC",
}

local function palette(hex)
    if not hex:match("^#%x%x%x%x%x%x$") then error("配色请填六位色值，如 #FFDD44") end
    hex = hex:upper()
    local light, lum = "#", 0
    for i, weight in ipairs({0.2126, 0.7152, 0.0722}) do
        local v = tonumber(hex:sub(i*2, i*2+1), 16)
        light = light .. string.format("%02X", math.floor(v*0.4 + 153.5))
        local c = v/255
        lum = lum + weight * (c <= 0.04045 and c/12.92 or ((c+0.055)/1.055)^2.4)
    end
    local ink = lum > 0.179 and "#000000" or "#FFFFFF"
    local dark = "#222222"
    if hex == "#FFDD44" then ink, light, dark = "#594800", "#FFF2B3", "#735A00" end
    return {
        ["关键"] = {1, hex, ink, "bold"},
        ["重要"] = {2, light, dark, "bold"},
        ["登场"] = {3, "#F2F2F2", "#555555", "normal"},
    }
end
local history = "世界计划 缤纷舞台！ feat. 初音未来/历史活动#"

local function appendRow(out, levels, id, event)
    local level = levels[event.level]
    if not level then error("第" .. id .. "期的分级应为关键、重要或登场") end
    local title = event.title
    local link = "[[" .. (event.target or (history .. id)) .. "|" .. title .. "]]"
    if event.key then link = "'''" .. link .. "'''" end

    table.insert(out, "|-")
    table.insert(out, '| style="text-align:center;" | ' .. id)
    table.insert(out, "| " .. link)
    table.insert(out, string.format(
        '| data-sort-value="%d" style="text-align:center;white-space:nowrap;background-color:%s;color:%s;font-weight:%s;" | %s',
        level[1], level[2], level[3], level[4], event.level))
    table.insert(out, "| " .. event.story)
end

function p.main(frame)
    local name = mw.text.trim(frame.args["角色"] or "")
    if name == "" then name = mw.title.getCurrentTitle().text:gsub("[（(].*$",""):gsub("/.*$","") end
    local hex = mw.text.trim(frame.args["配色"] or "")
    if hex == "" then hex = colors[name] end
    if not hex then error("未识别角色，请填写角色全名或指定配色") end
    local levels = palette(hex)
    local label = mw.text.trim(frame.args["简称"] or "")
    if label == "" then label = name end
    local events, ids = {}, {}
    local function add(n, grade, title, story)
        if not n or not n:match("^%d+$") or not story or title == "" or story == "" then
            error("请检查第" .. (#ids+1) .. "条，格式为 |期数|分级|活动名称|剧情描述")
        end
        local id = tonumber(n)
        if events[id] then error("重复的活动期数：" .. n) end
        local key = grade:sub(-1) == "*"
        if key then grade = grade:sub(1,-2) end
        events[id] = {level=grade, title=title, story=story, key=key}
        table.insert(ids,id)
    end

    -- 由 MediaWiki 解析位置参数，保留模板和内链内部的竖线。
    local args = frame.args
    local i = 1
    while args[i] ~= nil do
        add(mw.text.trim(args[i]), mw.text.trim(args[i+1] or ""),
            mw.text.trim(args[i+2] or ""), mw.text.trim(args[i+3] or ""))
        i = i + 4
    end
    -- 兼容旧版记录参数。
    for raw in (args["记录"] or ""):gmatch("[^\r\n]+") do
        local line = mw.text.trim(raw)
        if line ~= "" then
            add(line:match("^(%d+)%s*｜%s*(.-)%s*｜%s*(.-)%s*｜%s*(.+)$"))
        end
    end
    if #ids == 0 then error("请填写活动记录") end
    table.sort(ids)

    local out = {
        [=[
以下按日服活动举办顺序排列。活动名称加粗表示以@为Banner的游戏内关键剧情（Key Story）。下列分级仅供查阅参考。
* '''关键'''：集中描写@，或涉及其重要经历、心境转变与重大选择。
* '''重要'''：补充@的性格、人际关系或成长经历，或由该角色推动剧情发展。
* '''登场'''：主要为日常互动或短暂出场。

{| class="wikitable sortable" style="width:100%;margin:0;"
! data-sort-type="number" style="width:8%;" | 期数
! style="width:25%;" | 活动名称
! data-sort-type="number" style="width:11%;" | 重要程度
! class="unsortable" | 剧情记录]=]
    }
    out[1] = out[1]:gsub("@", function() return label end)
    for _, id in ipairs(ids) do appendRow(out, levels, id, events[id]) end
    table.insert(out, "|}")
    return frame:expandTemplate{title="Hide", args={["标题"]="活动剧情", ["内容"]="\n"..table.concat(out,"\n").."\n"}}
end

return p
