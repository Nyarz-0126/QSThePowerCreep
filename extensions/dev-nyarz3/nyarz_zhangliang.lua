-- 张梁
nyarz_zhangliang = sgs.General(extension, "nyarz_zhangliang", "qun", 4, true, false, false)

nyarz_jijun = sgs.CreateTriggerSkill{
    name = "nyarz_jijun",
    events = {sgs.TargetConfirmed},
    frequency = sgs.Skill_Compulsory,
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()
        local use = data:toCardUse()
        local ctype = getTypeString(use.card)
        if ctype == nil then return false end
        if not use.to:contains(player) then return false end
        room:sendCompulsoryTriggerLog(player, self:objectName())
        room:broadcastSkillInvoke("nyarz_jijun")

        local judge = sgs.JudgeStruct()
        judge.pattern = "."
        judge.good = true
        judge.who = player
        judge.reason = self:objectName()
        room:judge(judge)

        player:addToPile("exfang", judge.card, true)
    end,
    can_trigger = function(self, target)
        return target and target:hasSkill(self:objectName())
    end,
}

nyarz_fangtongVS = sgs.CreateViewAsSkill
{
    name = "nyarz_fangtong",
    expand_pile = "exfang",
    n = 99,
    response_pattern = "@@nyarz_fangtong",
    view_filter = function(self, selected, to_select)
        local can = true
        local hand = sgs.Self:getHandcards()
        local equip = sgs.Self:getEquips()
        if #selected > 0 then
            for _,p in ipairs(selected) do
                if hand:contains(p) or equip:contains(p) then
                    can = false
                    break
                end
            end
        end
        local n = 36
        for _,p in ipairs(selected) do
            n = n - p:getNumber()
        end
        if can then 
            return to_select:getNumber() <= n
        else
            return (sgs.Self:getPile("exfang"):contains(to_select:getId())) and (to_select:getNumber() <= n)
        end
    end,
    view_as = function(self, cards)
        if #cards == 0 then return nil end
        local can = false
        local hand = sgs.Self:getHandcards()
        local equip = sgs.Self:getEquips()
        local n = 0
        for _,p in ipairs(cards) do
            if hand:contains(p) or equip:contains(p) then
                can = true
            end
            n = n + p:getNumber()
        end
        if not can then return nil end
        if n ~= 36 then return nil end
        local c = nyarz_fangtongCard:clone()
        for _, card in ipairs(cards) do
            c:addSubcard(card)
        end
        return c
    end,
    enabled_at_play = function(self, player)
        return false
    end,
}

nyarz_fangtongCard = sgs.CreateSkillCard{
    name = "nyarz_fangtongCard",
    will_throw = true,
    filter = function(self, targets, to_select)
        if (#targets >= 1) or (to_select:objectName() == sgs.Self:objectName()) then return false end
        return true
    end,
    on_effect = function(self, effect)
        local room = effect.from:getRoom()
        --room:throwCard(self,effect.from)
        room:broadcastSkillInvoke("nyarz_fangtong")
        effect.from:drawCards(3)
        if effect.from:isWounded() then
            local re = sgs.RecoverStruct(effect.from, nil, 1)
            room:recover(effect.from, re)
        end
        local da = sgs.DamageStruct("nyarz_fangtong", effect.from, effect.to, 3, sgs.DamageStruct_Thunder)
        room:damage(da)
    end
}

nyarz_fangtong = sgs.CreateTriggerSkill{
    name = "nyarz_fangtong",
    events = {sgs.EventPhaseStart},
    frequency = sgs.Skill_NotFrequent,
    view_as_skill = nyarz_fangtongVS,
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()
        if player:getPile("exfang"):length() == 0 then return false end
        room:askForUseCard(player, "@@nyarz_fangtong", "@nyarz_fangtong",-1)
    end,
    can_trigger = function(self, target)
        return target and target:hasSkill(self:objectName()) and target:getPhase() == sgs.Player_Finish
    end,
}

nyarz_zhangliang:addSkill(nyarz_jijun)
nyarz_zhangliang:addSkill(nyarz_fangtong)
nyarz_zhangliang:addSkill(nyarz_fangtongVS)

sgs.LoadTranslationTable{
    ["nyarz_zhangliang"] = "群阴·张梁",
    ["&nyarz_zhangliang"] = "张梁",
    ["#nyarz_zhangliang"] = "人公将军",
    ["designer:nyarz_zhangliang"] = "Nyarz",

    ["nyarz_jijun"] = "集军",
    [":nyarz_jijun"] = "锁定技，当你成为牌的目标时，你进行一次判定，然后将生效后的判定牌置于你的武将牌上，称为“方”。",
    ["exfang"] = "方",
    ["nyarz_fangtong"] = "方统",
    [":nyarz_fangtong"] = "结束阶段，你可以弃置一张牌并移去任意张“方”，若点数之和为36，你回复一点体力并摸三张牌，然后你对一名其他角色造成3点雷电伤害。",
    ["@nyarz_fangtong"] = "你可以弃置一张牌并移去任意张“方”",

    ["$nyarz_jijun1"] = "集民力万千，亦可为军。",
    ["$nyarz_jijun2"] = "集万千义军，定天下大局。",
    ["$nyarz_fangtong1"] = "统领方队，为民意所举。",
    ["$nyarz_fangtong2"] = "三十六方，必为大统。",
    ["~nyarz_zhangliang"] = "人公也难逃被人所杀。",
}