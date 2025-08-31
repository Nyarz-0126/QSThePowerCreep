-- 小乔
nyarz_xiaoqiao = sgs.General(extension, "nyarz_xiaoqiao", "wu", 3, false, false, false)

nyarz_shaoyan = sgs.CreateTriggerSkill{
    name = "nyarz_shaoyan",
    events = {sgs.TargetConfirmed},
    frequency = sgs.Skill_Frequent,
    on_trigger = function(self, event, player, data, room)
        local use = data:toCardUse()
        if use.to:contains(player)
        and use.card:getTypeId() ~= sgs.Card_TypeSkill
        and (use.from:getHandcardNum() >= player:getHandcardNum()) 
        and room:askForSkillInvoke(player, self:objectName(), data) then
            room:broadcastSkillInvoke(self:objectName())
            room:drawCards(player, 1, self:objectName())
        end
    end,
    can_trigger = function(self, target)
        return target and target:hasSkill(self:objectName())
    end,
}

nyarz_tongxinVS = sgs.CreateViewAsSkill{
    name = "nyarz_tongxin",
    change_skill = true,
    n = 1,
    response_pattern = "@@nyarz_tongxin",
    view_filter = function(self, selected, to_select)
        if sgs.Self:hasFlag("nyarz_tongxinelse") then return false end
        if sgs.Self:getChangeSkillState(self:objectName()) <= 1 then return false end
        return sgs.Self:getHandcards():contains(to_select) and #selected < 1
    end,
    view_as = function(self, cards)
        if sgs.Self:hasFlag("nyarz_tongxinelse") then return nyarz_tongxinelseCard:clone() end
        local cc = nyarz_tongxinCard:clone()
        if #cards == 0 and sgs.Self:getChangeSkillState(self:objectName()) <= 1 then return cc end
        if #cards == 0 and sgs.Self:getChangeSkillState(self:objectName()) == 2 then return nil end
        for _,card in ipairs(cards) do
            cc:addSubcard(card)
        end
        return cc
    end,
    enabled_at_play = function(self, player)
        return player:getMark("nyarz_tongxin-PlayClear") == 0
    end
}

nyarz_tongxinCard = sgs.CreateSkillCard{
    name = "nyarz_tongxin",
    will_throw = false,
    filter = function(self, targets, to_select)
        if sgs.Self:getChangeSkillState(self:objectName()) <= 1 then 
            return to_select:getHandcardNum() > 0 and #targets < 1 and to_select:objectName() ~= sgs.Self:objectName()
        end
        return #targets < 1 and to_select:objectName() ~= sgs.Self:objectName()
    end,
    on_effect = function(self, effect)
        local room = effect.from:getRoom()
        room:setPlayerMark(effect.from, "nyarz_tongxin-PlayClear", 1)
        room:setPlayerFlag(effect.from, "nyarz_tongxinelse")
        if effect.from:getChangeSkillState(self:objectName()) <= 1 then
            room:setPlayerFlag(effect.to, "nyarz_tongxindraw")
            local card = room:askForExchange(effect.to, self:objectName(), 1, 1, false, "nyarz_tongxingive:"..effect.from:getGeneralName(), false)
            room:obtainCard(effect.from, card, false)
            room:askForUseCard(effect.from, "@@nyarz_tongxin", "nyarz_tongxindraw:"..effect.to:getGeneralName())
            room:setPlayerFlag(effect.to, "-nyarz_tongxindraw")
        elseif effect.from:getChangeSkillState(self:objectName()) == 2 then
            room:setPlayerFlag(effect.to, "nyarz_tongxinda")
            room:obtainCard(effect.to, self, false)
            room:askForUseCard(effect.from, "@@nyarz_tongxin", "nyarz_tongxinda:"..effect.to:getGeneralName())
            room:setPlayerFlag(effect.to, "-nyarz_tongxinda")
        end
        room:setPlayerFlag(effect.from, "-nyarz_tongxinelse")
    end,
}

nyarz_tongxinelseCard = sgs.CreateSkillCard{
    name = "nyarz_tongxinelse",
    target_fixed = true,
    on_use = function(self, room, source, targets)
        local room = source:getRoom()
        for _,p in sgs.qlist(room:getAlivePlayers()) do
            if p:hasFlag("nyarz_tongxindraw") then
                room:drawCards(p, 1)
            elseif p:hasFlag("nyarz_tongxinda") then
                room:damage(sgs.DamageStruct(nil, source, p, 1, sgs.DamageStruct_Normal))
            end
        end
    end
}

nyarz_tongxin = sgs.CreateTriggerSkill{
    name = "nyarz_tongxin",
    events = {sgs.CardUsed, sgs.CardResponded},
    view_as_skill = nyarz_tongxinVS,
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()
        local card = nil
        if event == sgs.CardUsed then
            card = data:toCardUse().card
        elseif event == sgs.CardResponded then
            local res = data:toCardResponse()
            if res.m_isUse then
                card = res.m_card
            end
        end
        if (not card) or card:getTypeId() == sgs.Card_TypeSkill then return false end

        local typeid = card:getType()
        if player:getMark("nyarz_tongxin"..typeid.."-Clear") > 0 then return false end
        room:setPlayerMark(player, "nyarz_tongxin"..typeid.."-Clear", 1) 
        room:setPlayerMark(player, "nyarz_tongxin-PlayClear", 0)
        if player:getChangeSkillState("nyarz_tongxin") <= 1 then
            room:setChangeSkillState(player, "nyarz_tongxin", 2)
        elseif player:getChangeSkillState("nyarz_tongxin") == 2 then
            room:setChangeSkillState(player, "nyarz_tongxin", 1)
        end
    end,
    can_trigger = function(self, target)
        return target and target:hasSkill("nyarz_tongxin")
    end,
}

nyarz_xiaoqiao:addSkill(nyarz_shaoyan)
nyarz_xiaoqiao:addSkill(nyarz_tongxin)

sgs.LoadTranslationTable{
    ["nyarz_xiaoqiao"] = "群阴·极小乔",
    ["&nyarz_xiaoqiao"] = "极小乔",
    ["#nyarz_xiaoqiao"] = "琪花瑶草",
    ["designer:nyarz_xiaoqiao"] = "Nyarz",

    ["nyarz_shaoyan"] = "韶颜",
    [":nyarz_shaoyan"] = "当你成为牌的目标时，若使用者的手牌数不小于你，你可以摸一张牌。",
    ["nyarz_tongxin"] = "同心",
    [":nyarz_tongxin"] = "韵律技，出牌阶段限一次，你可以：\
    平：令一名其他角色交给你一张手牌，然后你可以令其摸一张牌。\
    仄：交给一名其他角色一张手牌，然后你可以对其造成1点伤害。\
    转韵：在你使用本回合未使用过的类型的牌后。",
    [":nyarz_tongxin1"] = "韵律技，出牌阶段限一次，你可以：\
    平：令一名其他角色交给你一张手牌，然后你可以令其摸一张牌。\
    <font color=\"#01A5AF\"><s>仄：交给一名其他角色一张手牌，然后你可以对其造成1点伤害。</s></font>\
    转韵：在你使用本回合未使用过的类型的牌后。",
    [":nyarz_tongxin2"] = "韵律技，出牌阶段限一次，你可以：\
    <font color=\"#01A5AF\"><s>平：令一名其他角色交给你一张手牌，然后你可以令其摸一张牌。</s></font>\
    仄：交给一名其他角色一张手牌，然后你可以对其造成1点伤害。\
    转韵：在你使用本回合未使用过的类型的牌后。",
    ["nyarz_tongxingive"] = "请将一张手牌交给 %src",
    ["nyarz_tongxindraw"] = "你可以令 %src 摸一张牌",
    ["nyarz_tongxinda"] = "你可以对 %src 造成1点伤害",
    ["nyarz_tongxinelse"] = "同心",

    ["$nyarz_shaoyan1"] = "明月皎皎白，七夕绵绵意。",
    ["$nyarz_shaoyan2"] = "君心照我心，红颜牵郎君。",
    ["$nyarz_tongxin1"] = "桃花随风逝，飘落待归期。",
    ["$nyarz_tongxin2"] = "昨日繁花盛，今日萧萧落。",
    ["~nyarz_xiaoqiao"] = "鹊桥孤影，公瑾何时归……",
}
-- AI
--韶颜

sgs.ai_skill_invoke.nyarz_shaoyan = true

--同心

local nyarz_tongxin_skill = {}
nyarz_tongxin_skill.name = "nyarz_tongxin"
table.insert(sgs.ai_skills, nyarz_tongxin_skill)
nyarz_tongxin_skill.getTurnUseCard = function(self, inclusive)
    local can = false
    if self.player:getChangeSkillState("nyarz_tongxin") <= 1 then
        for _,p in sgs.qlist(self.room:getOtherPlayers(self.player)) do
            if not p:isKongcheng() then 
                can = true 
                break
            end
        end
    elseif self.player:getChangeSkillState("nyarz_tongxin") == 2 then
        if self.player:getHandcardNum() >= 2 then
            can = true
        end
    end
    if self.player:getMark("nyarz_tongxin-PlayClear") == 0 and can then
        return sgs.Card_Parse("#nyarz_tongxin:.:")
    end
end

sgs.ai_skill_use_func["#nyarz_tongxin"] = function(card, use, self)
    if self.player:getChangeSkillState("nyarz_tongxin") <= 1 then
        local target = nil
        self:sort(self.enemies, "handcard")
        self.enemies = sgs.reverse(self.enemies)
        for _,p in ipairs(self.enemies) do
            if p:getHandcardNum() > 0 then
                target = p
                break
            end
        end
        if not target then
            self:sort(self.friends, "handcard")
            for _,p in ipairs(self.friends) do
                if p:getHandcardNum() > 0 and p:objectName() ~= self.player:objectName() then
                    target = p
                    break
                end
            end
        end
        local card_str = string.format("#nyarz_tongxin:.:->%s",target:objectName())
        local acard = sgs.Card_Parse(card_str)
        assert(acard)
        use.card = acard
        if use.to then
            use.to:append(target)
        end
    end

    if self.player:getChangeSkillState("nyarz_tongxin") == 2 then
        local target = nil
        local usecard = nil
        local handcards = self.player:getCards("h")
        handcards = sgs.QList2Table(handcards)
        self:sortByKeepValue(handcards)
        local usecard = nil
        for _,card in ipairs(handcards) do
            usecard = card
            break
        end
        self:sort(self.friends, "handcard")
        for _,p in ipairs(self.friends) do
            if p:objectName() ~= self.player:objectName() then
                target = p
                break
            end
        end
        if not target then
            self:sort(self.enemies, "defense")
            for _,p in ipairs(self.enemies) do
                target = p
                break
            end
        end
        local card_str = string.format("#nyarz_tongxin:%d:->%s", usecard:getId(), target:objectName())
        local acard = sgs.Card_Parse(card_str)
        assert(acard)
        use.card = acard
        if use.to then
            use.to:append(target)
        end
    end
end

sgs.ai_skill_use["@@nyarz_tongxin"] = function(self, prompt)
    for _,p in sgs.qlist(self.room:getAlivePlayers()) do
        if p:hasFlag("nyarz_tongxindraw") and self:isFriend(p) then
            local card_str = "#nyarz_tongxinelse:.:"
            return card_str
        end
        if p:hasFlag("nyarz_tongxinda") and self:isEnemy(p) then
            local card_str = "#nyarz_tongxinelse:.:"
            return card_str
        end
    end
    return "."
end

sgs.ai_use_priority.nyarz_tongxin = 10