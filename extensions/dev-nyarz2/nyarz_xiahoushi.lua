-- 夏侯氏
nyarz_xiahoushi = sgs.General(extension, "nyarz_xiahoushi", "shu", 3, false, false, false)

nyarz_qiaoshiVS = sgs.CreateViewAsSkill{
    name = "nyarz_qiaoshi",
    n = 99,
    expand_pile = "#nyarz_qiaoshi",
    response_pattern = "@@nyarz_qiaoshi",
    view_filter = function(self, selected, to_select)
        if sgs.Self:hasFlag("nyarz_qiaoshi_get") then
            return #selected < 2 and sgs.Self:getPile("#nyarz_qiaoshi"):contains(to_select:getId())
        else
            return #selected < 1 and sgs.Self:getHandcards():contains(to_select)
            and to_select:isAvailable(sgs.Self) and to_select:hasFlag("nyarz_qiaoshi")
        end
    end,
    view_as = function(self, cards)
        if sgs.Self:hasFlag("nyarz_qiaoshi_get") then
            if #cards > 0 then
                local cc = nyarz_qiaoshiCard:clone()
                for _,card in ipairs(cards) do
                    cc:addSubcard(card)
                end
                return cc
            end
        else
            if #cards > 0 then return cards[1] end
        end
    end,
    enabled_at_play = function(self, player)
        return false
    end
}

nyarz_qiaoshiCard = sgs.CreateSkillCard{
    name = "nyarz_qiaoshi",
    will_throw = false,
    target_fixed = true,
    on_use = function(self, room, source, targets)
        return false
    end,
}

nyarz_qiaoshi = sgs.CreateTriggerSkill{
    name = "nyarz_qiaoshi",
    events = {sgs.DamageInflicted,sgs.CardsMoveOneTime,sgs.EventPhaseStart,sgs.Damaged},
    frequency = sgs.Skill_NotFrequent,
    view_as_skill = nyarz_qiaoshiVS,
    on_trigger = function(self, event, player, data, room)
        if event == sgs.DamageInflicted then
            if not player:hasSkill(self:objectName()) then return false end
            if player:getMark("nyarz_qiaoshi-Clear") > 0 then return false end
            local damage = data:toDamage()
            player:setTag("nyarz_qiaoshi", data)
            local prompt = ""
            if damage.from and damage.from:isAlive() then
                prompt = string.format("draw:%s::%s:",damage.damage,damage.from:getGeneralName())
            else
                prompt = string.format("notdraw:%s:",damage.damage)
            end
            if room:askForSkillInvoke(player, self:objectName(), sgs.QVariant(prompt)) then
                room:broadcastSkillInvoke(self:objectName())
                room:addPlayerMark(player, "nyarz_qiaoshi-Clear", 1)
                local log = CreateDamageLog(damage, damage.damage, self:objectName(), false)
                room:sendLog(log)
                if damage.from and damage.from:isAlive() then damage.from:drawCards(2, self:objectName()) end
                return true
            end
        elseif event == sgs.CardsMoveOneTime then
            if not player:hasSkill(self:objectName()) then return false end
            if player:getMark("nyarz_qiaoshi-Clear") > 0 then return false end
            local move = data:toMoveOneTime()
            if move.to_place ~= sgs.Player_DiscardPile then return false end
            local all = player:getTag("nyarz_qiaoshi_cards"):toIntList()
            if not all then all = sgs.IntList() end
            for _,id in sgs.qlist(move.card_ids) do
                all:append(id)
            end
            local tag = sgs.QVariant()
            tag:setValue(all)
            player:setTag("nyarz_qiaoshi_cards", tag)
        elseif event == sgs.Damaged then
            if not player:hasSkill(self:objectName()) then return false end
            if player:getMark("nyarz_qiaoshi-Clear") > 0 then return false end
            if player:isAlive() then
                room:addPlayerMark(player, "nyarz_qiaoshi_damage-Clear", 1)
            end
        elseif event == sgs.EventPhaseStart then
            if player:getPhase() == sgs.Player_NotActive then
                for _,p in sgs.qlist(room:findPlayersBySkillName(self:objectName())) do
                    p:removeTag("nyarz_qiaoshi_cards")
                end
            end
            if player:getPhase() == sgs.Player_Finish then
                for _,p in sgs.qlist(room:findPlayersBySkillName(self:objectName())) do
                    if p:getMark("nyarz_qiaoshi_damage-Clear") > 0 
                    and p:getMark("nyarz_qiaoshi-Clear") == 0 and p:isAlive() then
                        local ids = sgs.IntList()
                        local all = p:getTag("nyarz_qiaoshi_cards"):toIntList()
                        if not all then all = sgs.IntList() end
                        for _,id in sgs.qlist(all) do
                            if room:getCardPlace(id) == sgs.Player_DiscardPile then
                                ids:append(id)
                            end
                        end
                        if not ids:isEmpty() then
                            local tag = sgs.QVariant()
                            tag:setValue(ids)
                            p:setTag("nyarz_qiaoshi_cards", tag)

                            room:setPlayerFlag(p, "nyarz_qiaoshi_get")
                            room:notifyMoveToPile(p, ids, "nyarz_qiaoshi", sgs.Player_DiscardPile, true)
                            local card = room:askForUseCard(p, "@@nyarz_qiaoshi", "@nyarz_qiaoshi")
                            room:notifyMoveToPile(p, ids, "nyarz_qiaoshi", sgs.Player_DiscardPile, false)
                            room:setPlayerFlag(p, "-nyarz_qiaoshi_get")

                            if card then
                                room:addPlayerMark(p, "nyarz_qiaoshi-Clear", 1)
                                room:obtainCard(p, card, true)
                                for _,id in sgs.qlist(card:getSubcards()) do
                                    room:setCardFlag(id, "nyarz_qiaoshi")
                                    room:setCardTip(id, "nyarz_qiaoshi")
                                end
                                for i = 1,card:subcardsLength(),1 do
                                    if not room:askForUseCard(p, "@@nyarz_qiaoshi", "nyarz_qiaoshi_usecard") then break end
                                    if p:isDead() then break end
                                end
                                for _,cc in sgs.qlist(p:getHandcards()) do
                                    room:setCardFlag(cc, "-nyarz_qiaoshi")
                                    room:setCardTip(cc:getId(), "-nyarz_qiaoshi")
                                end
                            end
                        end
                    end
                end
            end
        end
    end,
    can_trigger = function(self, target)
        return target ~= nil
    end,
}

nyarz_yanyu = sgs.CreateViewAsSkill{
    name = "nyarz_yanyu",
    n = 1,
    view_filter = function(self, selected, to_select)
        return #selected < 1 and to_select:isKindOf("Slash")
    end,
    view_as = function(self,cards)
        if #cards == 1 then
            local card = nyarz_yanyuCard:clone()
            card:addSubcard(cards[1])
            return card
        end
    end,
    enabled_at_play = function(self, player)
        for _, card in sgs.qlist(player:getHandcards()) do
            if card:isKindOf("Slash") then
                return true
            end
        end
        return false
    end
}

nyarz_yanyuCard = sgs.CreateSkillCard{
    name = "nyarz_yanyu",
    will_throw = false,
    filter = function(self, targets, to_select)
        return #targets < 1 and to_select:objectName() ~= sgs.Self:objectName()
    end,
    feasible = function(self, targets, player)
        return #targets <= 1
    end,
    on_use = function(self, room, source, targets)
        if #targets == 0 then
            local log = sgs.LogMessage()
            log.type = "$RecastCard"
            log.from = source
            log.card_str = self:getSubcards():at(0)
            room:sendLog(log)

            local reason = sgs.CardMoveReason(sgs.CardMoveReason_S_REASON_RECAST, source:objectName(), self:objectName(), "")
            room:moveCardTo(self, nil, nil, sgs.Player_DiscardPile, reason)

            if source and source:isAlive() then room:drawCards(source, 1, "recast") end
            if source and source:isAlive() then room:drawCards(source, 1, self:objectName()) end
        else
            local target = targets[1]
            if target and target:isAlive() then room:giveCard(source, target, self, self:objectName(), true) end
            if source and source:isAlive() then room:drawCards(source, 1, self:objectName()) end
            if target and target:isAlive() then room:drawCards(target, 1, self:objectName()) end
        end
    end,
}

nyarz_xiahoushi:addSkill(nyarz_qiaoshi)
nyarz_xiahoushi:addSkill(nyarz_qiaoshiVS)
nyarz_xiahoushi:addSkill(nyarz_yanyu)

sgs.LoadTranslationTable{
    ["nyarz_xiahoushi"] = "群阴·夏侯氏",
    ["&nyarz_xiahoushi"] = "夏侯氏",
    ["#nyarz_xiahoushi"] = "燕语呢喃",
    ["designer:nyarz_xiahoushi"] = "Nyarz",
    
    ["nyarz_qiaoshi"] = "樵拾",
    [":nyarz_qiaoshi"] = "每回合限一次，①当你受到伤害时，你可以防止此伤害，然后伤害来源摸2张牌。"..
    "②当你受到伤害后，回合结束阶段，你可以从弃牌堆中获得两张当前回合中进入弃牌堆的牌，然后可以依次使用之。",
    ["nyarz_qiaoshi:notdraw"] = "你可以发动“樵拾”防止你受到的 %src 点伤害",
    ["nyarz_qiaoshi:draw"] = "你可以发动“樵拾”防止你受到的 %src 点伤害，<br/>然后令 %arg 摸两张牌",
    ["@nyarz_qiaoshi"] = "你可以发动“樵拾”从弃牌堆中获得两张当前回合中进入弃牌堆的牌",
    ["nyarz_qiaoshi_usecard"] = "你可以发动“樵拾”使用一张牌",
    ["#nyarz_qiaoshi"] = "樵拾",
    ["nyarz_yanyu"] = "燕语",
    [":nyarz_yanyu"] = "<font color=#008000><b>出牌阶段，</b></font>①你可以重铸一张【杀】并摸一张牌；②你可以交给其他角色一张【杀】，你与其各摸一张牌。",


    ["$nyarz_qiaoshi1"] = "樵前情窦开，君后寻迹来。",
    ["$nyarz_qiaoshi2"] = "樵心遇郎君，妾心涟漪生。",
    ["$nyarz_yanyu1"] = "伴君一生不寂寞。",
    ["$nyarz_yanyu2"] = "感君一回顾，思君朝与暮。",
    ["~nyarz_xiahoushi"] = "愿有来世，不负前缘。",
}
-- AI
--樵拾

sgs.ai_skill_invoke.nyarz_qiaoshi = function(self, data)
    local damage = self.player:getTag("nyarz_qiaoshi"):toDamage()
    if damage.damage > 1 then return true end
    if damage.from and self:isFriend(damage.from) then return true end
    return self:isWeak()
end

sgs.ai_skill_use["@@nyarz_qiaoshi"] = function(self, prompt)
    if self.player:hasFlag("nyarz_qiaoshi_get") then
        local ids = self.player:getTag("nyarz_qiaoshi_cards"):toIntList()
        local cards = {}
        for _,id in sgs.qlist(ids) do
            local card = sgs.Sanguosha:getCard(id)
            table.insert(cards, card)
        end
        self:sortByCardNeed(cards, true)
        local get = {}
        for _,card in ipairs(cards) do
            table.insert(get, card:getEffectiveId())
            if #get >= 2 then break end
        end
        if #get > 0 then
            return string.format("#nyarz_qiaoshi:%s:",table.concat(get,"+"))
        end
        return "."
    else
        for _,card in sgs.qlist(self.player:getHandcards()) do
            if card:hasFlag("nyarz_qiaoshi") and card:isAvailable(self.player) then
                local use = self:aiUseCard(card)
                if use.card then
                    local tos = {}
                    for _,p in sgs.qlist(use.to) do
                        table.insert(tos, p:objectName())
                    end
                    return card:toString().."->"..table.concat(tos,"+")
                end
            end
        end
        return "."
    end
end

--燕语

local nyarz_yanyu_skill = {}
nyarz_yanyu_skill.name = "nyarz_yanyu"
table.insert(sgs.ai_skills, nyarz_yanyu_skill)
nyarz_yanyu_skill.getTurnUseCard = function(self, inclusive)
    for _,card in sgs.qlist(self.player:getHandcards()) do
        if card:isKindOf("Slash") then
            local card_str = "#nyarz_yanyu:"..card:getEffectiveId()..":"
            return sgs.Card_Parse(card_str)
        end
    end
end

sgs.ai_skill_use_func["#nyarz_yanyu"] = function(card,use,self)
    use.card = card
    if #self.friends_noself > 0 then
        self:sort(self.friends_noself, "defense")
        if use.to then use.to:append(self.friends_noself[1]) end
    end
end