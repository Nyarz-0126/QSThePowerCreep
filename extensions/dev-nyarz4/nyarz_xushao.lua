-- 许劭
nyarz_xushao = sgs.General(extension, "nyarz_xushao", "qun", 4, true, false, false)

local function getPingjianSkills(player, used, reason)
    if used == nil then used = {} end
    local allnames = sgs.Sanguosha:getLimitedGeneralNames()
    local targets = {}
    local count = #allnames
    local n = 3
    local i = 0
    while(true) do
        i = i + 1
        local index = math.random(1,count)
        local selected = allnames[index]
        selected = sgs.Sanguosha:getGeneral(selected)
        local skill = selected:getVisibleSkillList()
        for _,p in sgs.qlist(skill) do
            local na = p:objectName()
            if (not player:hasSkill(na)) and (na ~= "nyarz_pingjian") and (na ~= "nyarz_pingjian") and (na ~= "Bqianhuan") 
            and (na ~= "Tqianhuan") and (na ~= "jinhua") then
                local translation = sgs.Sanguosha:translate(":"..na)
                if reason == "play" and (not table.contains(targets,na)) then
                    if string.find(translation,"出牌阶段") then
                        table.insert(targets,na)
                        n = n - 1
                    end
                end
                if reason == "damaged" and (not table.contains(targets,na)) then
                    if string.find(translation,"受到伤害") or string.find(translation,"受到1点伤害") or string.find(translation,"受到一点伤害") then
                        table.insert(targets,na)
                        n = n - 1
                    end
                end
                if reason == "finish" and (not table.contains(targets,na)) then
                    if string.find(translation,"结束阶段") then
                        table.insert(targets,na)
                        n = n - 1
                    end
                end
            end
            if i == 300 or n == 0 then break end
        end
        if i == 300 or n == 0 then break end
    end
    return targets
end

nyarz_pingjian = sgs.CreateZeroCardViewAsSkill
{
    name = "nyarz_pingjian",
    view_as = function(self)
        return nyarz_pingjianCard:clone()
    end,
    enabled_at_play = function(self, player)
        return not player:hasUsed("#nyarz_pingjian")
    end
}

nyarz_pingjianCard = sgs.CreateSkillCard
{
    name = "nyarz_pingjian",
    target_fixed = true,
    on_use = function(self, room, source, targets)
        local room = source:getRoom()
        local skill = source:getTag("nyarz_pingjianlast"):toString()
        if skill and source:hasSkill(skill) then
            room:detachSkillFromPlayer(source, skill)
        end
        local used = source:getTag("nyarz_pingjianused"):toString():split("+")
        local newskills = getPingjianSkills(source, used, "play")

        local get = room:askForChoice(source, self:objectName(), table.concat(newskills,"+"))
        table.insert(used,get)
        room:acquireSkill(source, get, true)
        source:setTag("nyarz_pingjianused", sgs.QVariant(table.concat(used,"+")))
        source:setTag("nyarz_pingjianlast", sgs.QVariant(get))
    end,
}

nyarz_pingjianda = sgs.CreateTriggerSkill{
    name = "#nyarz_pingjianda",
    events = {sgs.EventPhaseStart,sgs.Damaged},
    frequency = sgs.Skill_Frequent,
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()
        if event == sgs.EventPhaseStart and player:getPhase() ~= sgs.Player_Finish then return false end
        local reason = nil
        if event == sgs.EventPhaseStart then
            reason = "finish"
        elseif event == sgs.Damaged then
            reason = "damaged"
        end

        if not room:askForSkillInvoke(player, "nyarz_pingjian", data) then return false end
        room:broadcastSkillInvoke("nyarz_pingjian")

        local skill = player:getTag("nyarz_pingjianlast"):toString()
        if skill and player:hasSkill(skill) then
            room:detachSkillFromPlayer(player, skill)
        end
        local used = player:getTag("nyarz_pingjianused"):toString():split("+")
        local newskills = getPingjianSkills(player, used, reason)

        local get = room:askForChoice(player, "nyarz_pingjian", table.concat(newskills,"+"))
        table.insert(used,get)
        room:acquireSkill(player, get, true)
        player:setTag("nyarz_pingjianused", sgs.QVariant(table.concat(used,"+")))
        player:setTag("nyarz_pingjianlast", sgs.QVariant(get))
    end,
    can_trigger = function(self, target)
        return target and target:hasSkill("nyarz_pingjian") and target:isAlive()
    end,
}

nyarz_xushao:addSkill(nyarz_pingjian)
nyarz_xushao:addSkill(nyarz_pingjianda)
extension:insertRelatedSkills("nyarz_pingjian","#nyarz_pingjianda")

sgs.LoadTranslationTable{
    ["nyarz_xushao"] = "群阴·许劭",
    ["&nyarz_xushao"] = "许劭",
    ["#nyarz_xushao"] = "月旦雅评",
    ["designer:nyarz_xushao"] = "Nyarz",

    ["nyarz_pingjian"] = "评鉴",
    [":nyarz_pingjian"] = "你可以于以下时机从三个对应时机可能可以使用的技能中获得一个直到你再次发动“评鉴”：①出牌阶段限一次；②受到伤害后；③结束阶段。每个技能只能获得一次。",

    ["$nyarz_pingjian1"] = "评鉴",
    ["$nyarz_pingjian2"] = "评鉴",
    ["~nyarz_xushao"] = "群阴·许劭",
}