

sgs.LoadTranslationTable{
    ["nyarz_xxxx"] = "群阴·许劭",
    -- ["nyarz_xxxx"] = "群阴·蒲元",
    -- ["nyarz_xxxx"] = "群阴·郭照",
    -- ["nyarz_xxxx"] = "群阴·留赞",
    -- ["nyarz_xxxx"] = "群阴·关索",
    -- ["nyarz_xxxx"] = "群阴·赵襄",
    ["nyarz_xxxx"] = "群阴·凌统",
    ["nyarz_xxxx"] = "群阴·曹金玉",
    -- ["nyarz_xxxx"] = "群阴·滕公主",
    ["nyarz_xxxx"] = "群阴·孙翊",
    ["nyarz_xxxx"] = "群阴·张嫙",
    -- ["nyarz_xxxx"] = "群阴·管宁",
    -- ["nyarz_xxxx"] = "群阴·神马超",
    ["nyarz_xxxx"] = "群阴·神张飞",
    ["nyarz_xxxx"] = "群阴·刘巴",
    ["nyarz_xxxx"] = "群阴·赵俨",
    ["nyarz_xxxx"] = "群阴·卢弈",
    ["nyarz_xxxx"] = "群阴·王朗",
    ["nyarz_xxxx"] = "群阴·神姜维",
    ["nyarz_xxxx"] = "群阴·周宣",
    ["nyarz_xxxx"] = "群阴·薛灵芸",
}


--花色标记示例

jn = sgs.CreateTriggerSkill{
    name = "jn",
    events = {sgs.CardUsed},
    frequency = sgs.Skill_Compulsory,
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()
        local names = player:getMarkNames()
        local mark = nil
        for _,p in ipairs(names) do
            if (string.find(p,"&jn")) and (player:getMark(p) > 0) then
                mark = p
                break
            end
        end
        local use = data:toCardUse()
        local suit = use.card:getSuitString()
        if mark and player:getMark(mark) > 0 then 
            if string.find(mark,suit.."_char") then return false end
            room:setPlayerMark(player, mark, 0)
            mark = string.sub(mark,1,-7)
        else
            mark = "&jn"
        end
        mark = mark.."+"..suit.."_char-Clear"
        room:addPlayerMark(player, mark)
        player:drawCards(1)
    end,
    can_trigger = function(self, target)
        return target and target:hasSkill(self:objectName())
    end,
}
if not sgs.Sanguosha:getSkill("jn") then skills:append(jn) end







sgs.Sanguosha:addSkills(skills)
return extension