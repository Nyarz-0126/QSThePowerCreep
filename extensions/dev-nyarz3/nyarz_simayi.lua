-- 司马懿·晋
nyarz_simayi = sgs.General(extension, "nyarz_simayi", "jin", 3, true, true, false)

nyarz_langgu = sgs.CreateTriggerSkill{
    name = "nyarz_langgu",
    events = {sgs.Damage,sgs.Damaged},
    frequency = sgs.Skill_Compulsory,
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()
        room:sendCompulsoryTriggerLog(player, self:objectName())
        room:broadcastSkillInvoke(self:objectName())
        local card_ids = room:getNCards(2)
        room:returnToTopDrawPile(card_ids)
        room:fillAG(card_ids, player)

        local target = data:toDamage().from
        if target and target:isAlive() then
            room:setPlayerFlag(target, "nyarz_langgutarget")
        end

        local id = room:askForAG(player, card_ids, false, self:objectName())
        room:setPlayerFlag(target, "-nyarz_langgutarget")
        room:clearAG(player)
        room:obtainCard(player, id, false)

        if target and target:isAlive() then
            local log = sgs.LogMessage()
            log.type = "$nyarz_langgusd"
            log.arg = target:getGeneralName()
            log.arg2 = self:objectName()
            log.arg3 = "lightning"
            room:sendLog(log)

            local judge = sgs.JudgeStruct()
            judge.pattern = ".|spade|2~9"
            judge.good = false
            judge.negative = true
            judge.reason = "lightning"
            judge.who = target
            room:judge(judge)
            if judge:isBad() then
                room:damage(sgs.DamageStruct("lightning", nil, target, 3, sgs.DamageStruct_Thunder))
            end
        end
    end,
    can_trigger = function(self, target)
        return target and target:hasSkill(self:objectName()) and target:isAlive()
    end,
}

nyarz_gushi = sgs.CreateZeroCardViewAsSkill
{
    name = "nyarz_gushi",
    view_as = function(self, cards)
        local card = nil
        if sgs.Self:getMark("&nyarz_gushi-PlayClear") == 0 then
            card = sgs.Sanguosha:cloneCard("peach", sgs.Card_SuitToBeDecided, -1)
        elseif sgs.Self:getMark("&nyarz_gushi-PlayClear") == 1 then
            card = sgs.Sanguosha:cloneCard("ex_nihilo", sgs.Card_SuitToBeDecided, -1)
        elseif sgs.Self:getMark("&nyarz_gushi-PlayClear") == 2 then
            card = sgs.Sanguosha:cloneCard("duel", sgs.Card_SuitToBeDecided, -1)
        end
        card:setSkillName(self:objectName())
        return card
    end,
    enabled_at_play = function(self, player)
        return player:getMark("&nyarz_gushi-PlayClear") < 3
    end,
}

nyarz_gushibuff = sgs.CreateTriggerSkill{
    name = "#nyarz_gushibuff",
    events = {sgs.PreCardUsed},
    frequency = sgs.Skill_Compulsory,
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()
        local card = data:toCardUse().card
        if card:getSkillName() == "nyarz_gushi" then
            room:setPlayerMark(player, "&nyarz_gushi-PlayClear", player:getMark("&nyarz_gushi-PlayClear")+1)
        end
    end,
    can_trigger = function(self, target)
        return target and target:hasSkill("nyarz_gushi")
    end,
}

nyarz_simayi:addSkill(nyarz_langgu)
nyarz_simayi:addSkill(nyarz_gushi)
nyarz_simayi:addSkill(nyarz_gushibuff)
extension:insertRelatedSkills("nyarz_gushi","#nyarz_gushibuff")

sgs.LoadTranslationTable{
    ["nyarz_simayi"] = "群阴·司马懿·晋",
    ["#nyarz_simayi"] = "狼顾之相",
    ["&nyarz_simayi"] = "司马懿",
    ["designer:nyarz_simayi"] = "Nyarz",

    ["nyarz_langgu"] = "狼顾",
    [":nyarz_langgu"] = "锁定技，当你造成或受到伤害后，你观看牌堆顶的两张牌并获得其中一张牌，然后伤害来源进行一次【闪电】判定。",
    ["$nyarz_langgusd"] = "%arg 因 %arg2 的效果将进行一次 %arg3 判定。",
    ["nyarz_gushi"] = "固势",
    [":nyarz_gushi"] = "出牌阶段限3次，你可以视为使用了以下第X项（X为此阶段你发动“固势”的次数）：①【桃】；②【无中生有】；③【决斗】。",

    ["$nyarz_langgu1"] = "狼顾",
    ["$nyarz_langgu2"] = "狼顾",
    ["$nyarz_gushi1"] = "固势",
    ["$nyarz_gushi2"] = "固势",
    ["~nyarz_simayi"] = "群阴·司马懿·晋",
}