-- 曹冲
nyarz_caochong = sgs.General(extension, "nyarz_caochong", "wei", 3, true, false, false)

nyarz_chengxiangVS = sgs.CreateViewAsSkill{
    name = "nyarz_chengxiang",
    n = 4,
    response_pattern = "@@nyarz_chengxiang",
    expand_pile = "#nyarz_chengxiang",
    view_filter = function(self, selected, to_select)
        if sgs.Self:getPile("#nyarz_chengxiang"):contains(to_select:getId()) then
            local sum = 0
            for _, card in ipairs(selected) do
                sum = sum + card:getNumber() 
            end
            return to_select:getNumber() + sum < 14
        end
        return false
    end,
    view_as = function(self, cards)
        if #cards == 0 then return nil end
        local card = nyarz_WrapSelectCard:clone()
        for _,p in ipairs(cards) do
            card:addSubcard(p)
        end
        return card
    end,
    enabled_at_play = function(self, player)
        return false
    end,
}

nyarz_chengxiang = sgs.CreateTriggerSkill{
    name = "nyarz_chengxiang",
    events = {sgs.Damaged},
    frequency = sgs.Skill_Frequent,
    view_as_skill = nyarz_chengxiangVS,
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()
        local count = data:toDamage().damage
        for i = 1, count, 1 do
        if player:isDead() then return false end
            if not room:askForSkillInvoke(player, self:objectName(), data) then return false end
            room:broadcastSkillInvoke(self:objectName())
            local card_ids = room:showDrawPile(player, 4, self:objectName(), true)
            player:setTag("nyarz_chengxiang_cards", ToData(card_ids))
            room:notifyMoveToPile(player, card_ids, "nyarz_chengxiang", sgs.Player_DrawPile, true)
            local card = room:askForUseCard(player, "@@nyarz_chengxiang", "@nyarz_chengxiang")
            room:notifyMoveToPile(player, card_ids, "nyarz_chengxiang", sgs.Player_DrawPile, false)
            
            if card then
                local obtainCard = sgs.Sanguosha:cloneCard("jink", sgs.Card_SuitToBeDecided, -1)
                for _,id in sgs.qlist(card_ids) do
                    if card:getSubcards():contains(id) then
                        obtainCard:addSubcard(sgs.Sanguosha:getCard(id))
                    end
                end
                for _,id in sgs.qlist(card:getSubcards()) do
                    if card_ids:contains(id) then
                        card_ids:removeOne(id)
                    end
                end
                room:obtainCard(player, obtainCard, true)
                obtainCard:deleteLater()
            end

            if player:getMark("nyarz_chengxiangex-Clear") == 0 and card_ids:length() > 0 then
                local target = room:askForPlayerChosen(player, room:getOtherPlayers(player), self:objectName(), "nyarz_chengxianggive", true, true)
                if target then
                    room:setPlayerMark(player, "nyarz_chengxiangex-Clear", 1)
                    local give = sgs.Sanguosha:cloneCard("jink", sgs.Card_SuitToBeDecided, -1)
                    for _,id in sgs.qlist(card_ids) do
                        give:addSubcard(sgs.Sanguosha:getCard(id))
                    end
                    room:obtainCard(target, give, true)
                    give:deleteLater()
                    if target:isWounded() then
                        room:recover(target, sgs.RecoverStruct(player, nil, 1))
                    end
                    return
                end
            end

            local give = sgs.Sanguosha:cloneCard("jink", sgs.Card_SuitToBeDecided, -1)
            for _,id in sgs.qlist(card_ids) do
                give:addSubcard(sgs.Sanguosha:getCard(id))
            end
            room:throwCard(give, nil, player)
        end
    end,
    can_trigger = function(self, target)
        return target and target:hasSkill(self:objectName())
    end,
}

nyarz_renxin = sgs.CreateTriggerSkill{
    name = "nyarz_renxin",
    events = {sgs.EnterDying},
    frequency = sgs.Skill_NotFrequent,
    on_trigger = function(self, event, target, data, room)
        for _,p in sgs.qlist(room:findPlayersBySkillName(self:objectName())) do
            if p:isDead() then return false end
            if p:getMark("nyarz_renxin-Clear") == 0 
            and (p:getEquips():length() > 0 or findCardByKind(p:getHandcards(), "EquipCard"))
            and room:askForSkillInvoke(p, self:objectName(), ToData(target)) then
                room:broadcastSkillInvoke(self:objectName())
                if target:objectName() == p:objectName() then
                    room:addPlayerMark(p, "nyarz_renxin-Clear")
                end

                room:askForDiscard(p, self:objectName(), 1, 1, false, true, "@nyarz_renxin", "EquipCard")
                room:recover(target, sgs.RecoverStruct(p, nil, 1-target:getHp()))
                if target:objectName() == p:objectName() then
                    room:drawCards(p, 2, self:objectName())
                    p:turnOver()
                end
            end
        end
    end,
    can_trigger = function(self, target)
        return target ~= nil
    end,
}

nyarz_caochong:addSkill(nyarz_chengxiang)
nyarz_caochong:addSkill(nyarz_chengxiangVS)
nyarz_caochong:addSkill(nyarz_renxin)

sgs.LoadTranslationTable{
    ["nyarz_caochong"] = "群阴·曹冲",
    ["&nyarz_caochong"] = "曹冲",
    ["#nyarz_caochong"] = "仁爱神童",
    ["designer:nyarz_caochong"] = "Nyarz",

    ["nyarz_chengxiang"] = "称象",
    [":nyarz_chengxiang"] = "在你受到1点伤害后，你可以展示牌堆顶的4张牌并获得其中任意张点数之和不大于13的牌，其余牌置入弃牌堆。\
    每回合限一次，若你未以此法获得全部展示的牌，你可以将剩余的牌交给一名其他角色并令其回复一点体力。",
    ["@nyarz_chengxiang"] = "请选择任意张点数之和不大于13的牌获得",
    ["nyarz_chengxianggive"] = "你可以将剩余的牌交给一名其他角色并令其回复一点体力",
    ["#nyarz_chengxiang"] = "称象",
    ["nyarz_renxin"] = "仁心",
    [":nyarz_renxin"] = "一名角色进入濒死状态时，你可以弃置一张装备牌并令其将体力值回复至一点。\
    若该角色为你，你翻面并摸两张牌，然后此技能失效直到当前回合结束。",
    ["@nyarz_renxin"] = "请弃置一张装备牌",

    ["$nyarz_chengxiang1"] = "谁言只可称象而得，换之等重之物亦可。",
    ["$nyarz_chengxiang2"] = "称石以载至水痕，自可知象之斤重。",
    ["$nyarz_renxin1"] = "吾闻圣贤以仁治世，父亲何不宽宥于人？",
    ["$nyarz_renxin2"] = "人非圣贤，孰能无过。宽而宥之，其心益笃。",
    ["~nyarz_caochong"] = "白发送黑发，冲儿不孝甚矣……",
}
-- AI
-- 称象

sgs.ai_skill_invoke.nyarz_chengxiang = function(self, data)
    return true
end

sgs.ai_skill_playerchosen.nyarz_chengxiang = function(self, targets)
    for _,target in sgs.qlist(targets) do
        if self:isFriend(target) and target:isWounded() then
            return target
        end
    end
    for _,target in sgs.qlist(targets) do
        if self:isFriend(target) then
            return target
        end
    end
    return nil
end

sgs.ai_playerchosen_intention.nyarz_chengxiang = function(self, from, to)
    sgs.updateIntention(from, to, -80)
end

sgs.ai_skill_use["@@nyarz_chengxiang"] = function(self, prompt)
    local card_ids = self.player:getTag("nyarz_chengxiang_cards"):toIntList()
    local getcards = {}
    local sum = 0
    for _,id in sgs.qlist(card_ids) do
        local card = sgs.Sanguosha:getCard(id)
        if card:objectName() == "peach"
        and card:getNumber() + sum <= 13 then
            table.insert(getcards,id)
            sum = sum + card:getNumber()
        end
    end
    for _,id in sgs.qlist(card_ids) do
        local card = sgs.Sanguosha:getCard(id)
        if not table.contains(getcards, id)
        and card:getNumber() + sum <= 13
        and (card:isKindOf("EquipCard") or card:objectName() == "analeptic") then
            table.insert(getcards,id)
            sum = sum + card:getNumber()
        end
    end
    for _,id in sgs.qlist(card_ids) do
        local card = sgs.Sanguosha:getCard(id)
        if not table.contains(getcards,id)
        and card:getNumber() + sum <= 13 then
            table.insert(getcards,id)
            sum = sum + card:getNumber()
        end
    end
    return "#nyarz_WrapSelect:"..table.concat(getcards, "+")..":"
end

-- 仁心

sgs.ai_skill_invoke.nyarz_renxin = function(self, data)
    local target = data:toPlayer()
    if target:objectName() == self.player:objectName() then
        return self:getCardsNum("Peach") + self:getCardsNum("Analeptic") == 0 or self.player:hasFlag("Global_PreventPeach")
    end
    return self:isFriend(target)
end