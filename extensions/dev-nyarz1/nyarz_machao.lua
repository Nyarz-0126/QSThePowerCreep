-- 马超
nyarz_machao = sgs.General(extension, "nyarz_machao", "shu", 4, true, false, false)

nyarz_tieji = sgs.CreateTriggerSkill{
    name = "nyarz_tieji",
    events = {sgs.TargetConfirmed, sgs.Damage, sgs.EventPhaseChanging},
    frequency = sgs.Skill_NotFrequent,
    on_trigger = function(self, event, player, data, room)
        if event == sgs.TargetConfirmed then
            local use = data:toCardUse()
            if use.card:isKindOf("Slash") and use.from:objectName() == player:objectName() then
                local jink_table = sgs.QList2Table(player:getTag("Jink_" .. use.card:toString()):toIntList())
                local index = 1
                for _, p in sgs.qlist(use.to) do
                    if player:askForSkillInvoke(self:objectName(), ToData(p)) then
                        room:broadcastSkillInvoke(self:objectName())
                        room:addPlayerMark(p, "@skill_invalidity")
                        room:addPlayerMark(p, "nyarz_tieji")
                        jink_table[index] = 0
                        if p:inMyAttackRange(player) and player:inMyAttackRange(p) then
                            local log = sgs.LogMessage()
                            log.type = "$nyarz_machaospecial"
                            log.arg = self:objectName()
                            log.arg2 = "nyarz_tiejiboji"
                            room:sendLog(log)
                            room:getThread():delay(300)

                            for i = 1, 2, 1 do
                                if not p:isNude() and player:isAlive() and p:isAlive() then
                                    local card = room:askForCardChosen(player, p, "he", self:objectName())
                                    room:obtainCard(player, card, false)
                                end
                            end
                        end
                    end
                    index = index + 1
                end
                local jink_data = sgs.QVariant()
                jink_data:setValue(Table2IntList(jink_table))
                player:setTag("Jink_" .. use.card:toString(), jink_data)
            end
        elseif event == sgs.Damage then
            local damage = data:toDamage()
            if damage.to:objectName() ~= player:objectName() and damage.to:isAlive() then
                room:sendCompulsoryTriggerLog(player, self:objectName(), true, true)
                room:addPlayerMark(damage.to, "&nyarz_tieji+:+"..player:getGeneralName())
                room:addPlayerMark(damage.to, "nyarz_tiejifrom"..player:objectName())
            
                local log = sgs.LogMessage()
                log.type = "$nyarz_tiejidistance"
                log.arg = damage.to:getGeneralName()
                log.arg2 = player:getGeneralName()
                log.arg3 = self:objectName()
                log.arg4 = damage.to:getMark("nyarz_tiejifrom"..player:objectName())
                room:sendLog(log)
            end
        elseif event == sgs.EventPhaseChanging then
            local change = data:toPhaseChange()
            if change.from == sgs.Player_NotActive then
                for _,p in sgs.qlist(room:getAlivePlayers()) do
                    if p:getMark("nyarz_tiejifrom"..player:objectName()) > 0 then
                        room:setPlayerMark(p, "&nyarz_tieji+:+"..player:getGeneralName(), 0)
                        room:setPlayerMark(p, "nyarz_tiejifrom"..player:objectName(), 0)
                    end
                end
            end
        end
    end,
    can_trigger = function(self, target)
        return target and target:hasSkill(self:objectName())
    end,
}

nyarz_tieji_clear = sgs.CreateTriggerSkill{
    name = "#nyarz_tieji_clear",
    events = {sgs.EventPhaseStart},
    frequency = sgs.Skill_NotFrequent,
    on_trigger = function(self, event, player, data, room)
        for _,p in sgs.qlist(room:getAlivePlayers()) do
            if p:getMark("nyarz_tieji") > 0 then
                room:setPlayerMark(p, "@skill_invalidity", p:getMark("@skill_invalidity")-p:getMark("nyarz_tieji"))
                room:setPlayerMark(p, "nyarz_tieji", 0)
            end
        end
    end,
    can_trigger = function(self, target)
        return target and target:getPhase() == sgs.Player_NotActive
    end,
}

nyarz_tieji_buff = sgs.CreateDistanceSkill{
    name = "#nyarz_tieji_buff",
    correct_func = function(self, from, to)
        return from:getMark("nyarz_tiejifrom"..to:objectName()) 
    end,
}

nyarz_changqu = sgs.CreateTriggerSkill{
    name = "nyarz_changqu",
    events = {sgs.EventPhaseStart},
    frequency = sgs.Skill_NotFrequent,
    on_trigger = function(self, event, player, data, room)
        local n = 2
        for _,p in sgs.qlist(room:getOtherPlayers(player)) do
            if not p:inMyAttackRange(player) then
                n = n + 1
            end
        end
        local target = room:askForPlayerChosen(player, room:getOtherPlayers(player), "nyarz_changqu", "@nyarz_changqu:"..n, true, true)
        if not target then return false end

        local card_ids = room:getNCards(n)
        local reason = sgs.CardMoveReason(sgs.CardMoveReason_S_REASON_TURNOVER, player:objectName(), self:objectName(),"")
        local move = sgs.CardsMoveStruct(card_ids, nil, nil, sgs.Player_DrawPile, sgs.Player_PlaceTable, reason)
        room:moveCardsAtomic(move, true)
        room:broadcastSkillInvoke(self:objectName())

        for _,id in sgs.qlist(card_ids) do
            local card = sgs.Sanguosha:getCard(id)
            if card:isKindOf("Slash") and (not player:isProhibited(target, card)) and player:isAlive() and target:isAlive() then
                room:getThread():delay(800)
                card_ids:removeOne(id)
                room:useCard(sgs.CardUseStruct(card, player, target))
            end
        end
        if card_ids:isEmpty() then return false end

        if player:inMyAttackRange(target) and (not target:inMyAttackRange(player)) then
            local log = sgs.LogMessage()
            log.type = "$nyarz_machaospecial"
            log.arg = self:objectName()
            log.arg2 = "nyarz_changquyouji"
            room:sendLog(log)

            local get = sgs.Sanguosha:cloneCard("jink", sgs.Card_SuitToBeDecided, -1)
            get:addSubcards(card_ids)
            get:deleteLater()
            room:obtainCard(player, get, true)
        else
            local log = sgs.LogMessage()
            log.type = "$MoveToDiscardPile"
            log.from = player
            log.card_str = table.concat(sgs.QList2Table(card_ids), "+")
            room:sendLog(log)
            local reason1 = sgs.CardMoveReason(sgs.CardMoveReason_S_REASON_PUT, player:objectName(), self:objectName(),"")
            local move1 = sgs.CardsMoveStruct(card_ids, nil, nil, sgs.Player_PlaceTable, sgs.Player_DiscardPile, reason1)
            room:moveCardsAtomic(move1, true)
        end
    end,
    can_trigger = function(self, target)
        return target and target:hasSkill(self:objectName()) and target:getPhase() == sgs.Player_Finish
    end,
}

nyarz_machao:addSkill(nyarz_tieji)
nyarz_machao:addSkill(nyarz_tieji_clear)
nyarz_machao:addSkill(nyarz_tieji_buff)
nyarz_machao:addSkill(nyarz_changqu)
nyarz_machao:addSkill("mashu")
extension:insertRelatedSkills("nyarz_tieji", "#nyarz_tieji_clear")
extension:insertRelatedSkills("nyarz_tieji", "#nyarz_tieji_buff")

sgs.LoadTranslationTable{
    ["nyarz_machao"] = "群阴·马超",
    ["&nyarz_machao"] = "马超",
    ["#nyarz_machao"] = "卷土汉中",
    ["designer:nyarz_machao"] = "Nyarz",

    ["nyarz_tieji"] = "铁骑",
    [":nyarz_tieji"] = "当你使用【杀】指定目标后，你可以令其所有非锁定技失效直到当前回合结束，其不能使用【闪】响应此【杀】。\
    其他角色受到你造成的伤害后，其与你计算距离时+1直到你的下个回合开始。\
    搏击：依次获得其共计两张牌。",
    ["nyarz_changqu"] = "长驱",
    [":nyarz_changqu"] = "结束阶段，你可以选择一名角色，然后亮出牌堆顶的X+2张牌，对该角色依次使用这些牌中的【杀】。（X为攻击范围内不包含你的角色数）\
    游击：获得剩余的牌。",
    ["@nyarz_changqu"] = "你可以选择一名角色并对其使用牌堆顶的 %src 张牌中的【杀】",
    ["$nyarz_machaospecial"] = "%arg 的 %arg2 效果被触发。",
    ["nyarz_changquyouji"] = "游击",
    ["nyarz_tiejiboji"] = "搏击",
    ["$nyarz_tiejidistance"] = "现在 %arg 与 %arg2 计算距离时因 %arg3 的效果须 +%arg4 。",

    ["$nyarz_tieji1"] = "良驹健儿，破营溃军！",
    ["$nyarz_tieji2"] = "纵使敌酋如何防备，也难阻我马家雄狮！",
    ["$nyarz_changqu1"] = "先骑克敌，不避险难！",
    ["$nyarz_changqu2"] = "全力冲锋，先声夺人！",
    ["~nyarz_machao"] = "血仇无报，坎坷一生，哎……",
}
-- AI
--铁骑

sgs.ai_skill_invoke.nyarz_tieji = function(self, data)
    local target = data:toPlayer()
    return self:isEnemy(target)
end

--长驱

sgs.ai_skill_playerchosen.nyarz_changqu = function(self, targets)
    self:sort(self.enemies, "defense")
    if #self.enemies == 0 then return nil end
    for _,p in ipairs(self.enemies) do
        if self.player:inMyAttackRange(p) then
            if not p:inMyAttackRange(self.player) then
                return p
            end
        end
    end
    for _,p in ipairs(self.enemies) do
        if self.player:inMyAttackRange(p) and p:inMyAttackRange(self.player) then
            return p
        end
    end
    return self.enemies[1]
end

sgs.ai_playerchosen_intention.nyarz_changqu = function(self, from, to)
    sgs.updateIntention(from, to, 80)
end
