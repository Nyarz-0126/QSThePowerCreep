-- 李通
nyarz_litong = sgs.General(extension, "nyarz_litong", "wei", 4, true, false, false)

nyarz_tuifengbuff = sgs.CreateTriggerSkill{
    name = "#nyarz_tuifengbuff",
    events = {sgs.Damaged,sgs.Damage, sgs.EventPhaseStart},
    priority = -1,
    frequency = sgs.Skill_NotFrequent,
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()
        if event == sgs.Damaged then
            local da = data:toDamage().damage
            room:broadcastSkillInvoke("nyarz_tuifeng")
            room:sendCompulsoryTriggerLog(player, "nyarz_tuifeng")
            player:gainMark("&nyarz_tuifeng", da)
        end
        if event == sgs.Damage then
            if player:getMark("nyarz_tuifengda-Clear") > 0 then return false end
            room:broadcastSkillInvoke("nyarz_tuifeng")
            room:sendCompulsoryTriggerLog(player, "nyarz_tuifeng")
            room:setPlayerMark(player, "nyarz_tuifengda-Clear", 1)
            player:gainMark("&nyarz_tuifeng", 1)
        end
        if event == sgs.EventPhaseStart then
            if player:getPhase() ~= sgs.Player_Start then return false end
            room:broadcastSkillInvoke("nyarz_tuifeng")
            room:sendCompulsoryTriggerLog(player, "nyarz_tuifeng")
            player:gainMark("&nyarz_tuifeng", 1)
        end
    end,
    can_trigger = function(self, target)
        return target and target:hasSkill("nyarz_tuifeng")
    end,
}

nyarz_tuifengVS = sgs.CreateOneCardViewAsSkill
{
    name = "nyarz_tuifeng",
    view_filter = function(self, card)
        return true
    end,
    view_as = function(self, card)
        local c = nyarz_tuifengCard:clone()
        c:addSubcard(card)
        c:setSkillName(self:objectName())
        return c
    end,
    enabled_at_play = function(self, player)
        return player:getMark("&nyarz_tuifeng") > 0
    end,
}

nyarz_tuifengCard = sgs.CreateSkillCard
{
    name = "nyarz_tuifengCard",
    target_fixed = true,
    will_throw = true,
    on_use = function(self, room, source, targets)
        local room = source:getRoom()
        room:broadcastSkillInvoke("nyarz_tuifeng")
        source:loseMark("&nyarz_tuifeng", 1)
        source:drawCards(2)
        room:addSlashCishu(source,1)
    end
}

nyarz_litong:addSkill(nyarz_tuifengbuff)
nyarz_litong:addSkill(nyarz_tuifengVS)
extension:insertRelatedSkills("nyarz_tuifeng","#nyarz_tuifengbuff")

sgs.LoadTranslationTable{
    ["nyarz_litong"] = "群阴·李通",
    ["&nyarz_litong"] = "李通",
    ["#nyarz_litong"] = "万亿吾独往",
    ["designer:nyarz_litong"] = "Nyarz",

    ["nyarz_tuifeng"] = "推锋",
    [":nyarz_tuifeng"] = "出牌阶段，你可以弃置一枚“推锋”标记和一张牌，然后你摸两张牌，本阶段可以多使用一张【杀】。\
    准备阶段、你每回合首次造成伤害或在你受到1点伤害后，你获得一枚“推锋”标记。",

    ["$nyarz_tuifeng1"] = "推锋",
    ["$nyarz_tuifeng2"] = "推锋",
    ["~nyarz_litong"] = "群阴·李通",
}