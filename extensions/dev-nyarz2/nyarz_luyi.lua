-- 卢弈
nyarz_luyi = sgs.General(extension, "nyarz_luyi", "qun", 3, false, false, false)

nyarz_fuxve = sgs.CreateTriggerSkill{
    name = "nyarz_fuxve",
    events = {sgs.CardUsed, sgs.CardResponded, sgs.CardsMoveOneTime, sgs.EventPhaseEnd, sgs.EventPhaseChanging},
    frequency = sgs.Skill_NotFrequent,
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()
        if event == sgs.CardUsed or event == sgs.CardResponded then
            local card
            if event == sgs.CardUsed then
                card = data:toCardUse().card
            else
                local response = data:toCardResponse()
                if response.m_isUse then
                    card = response.m_card
                end
            end
            if (not card) or (card:isKindOf("SkillCard")) then return false end
            local mark = string.format("nyarz_fuxve_%s-SelfClear", card:objectName())
            if card:isKindOf("Slash") then
                mark = string.format("nyarz_fuxve_%s-SelfClear", "Slash")
            end
            if player:getMark(mark) == 0 then
                room:sendCompulsoryTriggerLog(player, self:objectName(), true)
                local flag = string.format("nyarz_yaoyi_%s", player:objectName())
                if not card:hasFlag(flag) then
                    room:broadcastSkillInvoke(self:objectName())
                end
                room:setPlayerMark(player, mark, 1)
            end
        end
        if event == sgs.EventPhaseChanging then
            local change = data:toPhaseChange()
            if change.to == sgs.Player_Play then
                player:removeTag("nyarz_fuxve")
            end
            if change.to == sgs.Player_Discard then
                for _,card in sgs.qlist(player:getHandcards()) do
                    local mark = string.format("nyarz_fuxve_%s-SelfClear", card:objectName())
                    if card:isKindOf("Slash") then
                        mark = string.format("nyarz_fuxve_%s-SelfClear", "Slash")
                    end
                    if player:getMark(mark) > 0 then
                        room:ignoreCards(player, card) 
                    end
                end
            end
        end
        if event == sgs.CardsMoveOneTime then
            if player:getPhase() ~= sgs.Player_Play then return false end
            local move = data:toMoveOneTime()
            if move.from and move.from:objectName() == player:objectName()
            and (move.from_places:contains(sgs.Player_PlaceHand)
            or move.from_places:contains(sgs.Player_PlaceEquip)) then
                local tag = player:getTag("nyarz_fuxve"):toIntList()
                if (not tag) or (tag:isEmpty()) then
                    tag = sgs.IntList()
                end
                for _,id in sgs.qlist(move.card_ids) do
                    if (not tag:contains(id)) then
                        tag:append(id)
                    end
                end
                local new = sgs.QVariant()
                new:setValue(tag)
                player:setTag("nyarz_fuxve", new)
            end
        end
        if event == sgs.EventPhaseEnd then
            if player:getPhase() ~= sgs.Player_Play then return false end
            local tag = player:getTag("nyarz_fuxve"):toIntList()
            if (not tag) or (tag:isEmpty()) then return false end
            local get = sgs.Sanguosha:cloneCard("jink", sgs.Card_SuitToBeDecided, -1)
            for _,id in sgs.qlist(room:getDiscardPile()) do
                if tag:contains(id) then
                    get:addSubcard(sgs.Sanguosha:getCard(id))
                end
            end
            if get:subcardsLength() > 0 then
                if room:askForSkillInvoke(player, self:objectName()) then
                    room:broadcastSkillInvoke(self:objectName())
                    room:obtainCard(player, get)
                end
            end
            get:deleteLater()
        end
    end,
    can_trigger = function(self, target)
        return target and target:hasSkill(self:objectName())
    end,
}

nyarz_yaoyiVS = sgs.CreateViewAsSkill{
    name = "nyarz_yaoyi",
    n = 1,
    response_pattern = "@@nyarz_yaoyi",
    view_filter = function(self, selected, to_select)
        return sgs.Sanguosha:getCurrentCardUseReason() == sgs.CardUseStruct_CARD_USE_REASON_RESPONSE_USE and
            to_select:isAvailable(sgs.Self) and sgs.Self:getHandcards():contains(to_select)
    end,
    view_as = function(self, cards)
        if sgs.Sanguosha:getCurrentCardUseReason() == sgs.CardUseStruct_CARD_USE_REASON_RESPONSE_USE then
            if #cards == 1 then
                return cards[1]
            end
            return nil
        end
        return nyarz_yaoyiCard:clone()
    end,
    enabled_at_play = function(self, player)
        return true
    end
}

nyarz_yaoyiCard = sgs.CreateSkillCard{
    name = "nyarz_yaoyi",
    mute = true,
    target_fixed = true,
    about_to_use = function(self,room,use)
        local player = use.from
        room:setPlayerFlag(player, "nyarz_yaoyi")
        local prompt = string.format("@nyarz_yaoyi-use:%s", player:getGeneralName())
        local flag = string.format("nyarz_yaoyi_%s", player:objectName())
        if room:askForUseCard(player, "@@nyarz_yaoyi", prompt, -1, sgs.Card_MethodUse, false, player, nil, flag) then
            room:setPlayerFlag(player, "-nyarz_yaoyi")
            room:setPlayerMark(player, "nyarz_yaoyi_failed-PlayClear", 0)
            if player:isAlive() then
                local target = room:askForPlayerChosen(player, room:getOtherPlayers(player), self:objectName(), "@nyarz_yaoyi-target", false, true)
                room:setPlayerFlag(target, "nyarz_yaoyi")
                room:askForUseCard(target, "@@nyarz_yaoyi", prompt, -1, sgs.Card_MethodUse, false, player, nil, flag)
                room:setPlayerFlag(target, "-nyarz_yaoyi")
            end
        else
            room:setPlayerFlag(player, "-nyarz_yaoyi")
            room:setPlayerMark(player, "nyarz_yaoyi_failed-PlayClear", 1)
        end
    end
}

nyarz_yaoyi = sgs.CreateTriggerSkill{
    name = "nyarz_yaoyi",
    events = {sgs.PreCardUsed, sgs.TargetConfirmed},
    frequency = sgs.Skill_NotFrequent,
    view_as_skill = nyarz_yaoyiVS,
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()
        if event == sgs.PreCardUsed then
            if player:hasFlag("nyarz_yaoyi") then
                room:setPlayerFlag(player, "-nyarz_yaoyi")
                if player:getPhase() == sgs.Player_Play then
                    local log = sgs.LogMessage()
                    log.type = "#InvokeSkill"
                    log.from = player
                    log.arg = self:objectName()
                    room:sendLog(log)
                    room:broadcastSkillInvoke(self:objectName())
                end
            end
        elseif event == sgs.TargetConfirmed then
            if (not player:hasSkill(self:objectName())) then return false end
            local use = data:toCardUse()
            if (not use.card) or (use.card:isKindOf("SkillCard")) then return false end
            local flag = string.format("nyarz_yaoyi_%s", player:objectName())
            if use.to:contains(player) and use.card:hasFlag(flag) then
                room:sendCompulsoryTriggerLog(player, self:objectName(), true)
                player:drawCards(1, self:objectName())
            end
        end
    end,
    can_trigger = function(self, target)
        return target ~= nil
    end,
}

nyarz_yaoyi_buff = sgs.CreateTargetModSkill{
    name = "#nyarz_yaoyi_buff",
    pattern = ".",
    residue_func = function(self, from, card)
        if from:hasFlag("nyarz_yaoyi") then return 1000 end
        return 0
    end,
    distance_limit_func = function(self, from, card)
        if from:hasFlag("nyarz_yaoyi") then return 1000 end
        return 0
    end,
}

nyarz_luyi:addSkill(nyarz_fuxve)
nyarz_luyi:addSkill(nyarz_yaoyi)
nyarz_luyi:addSkill(nyarz_yaoyi_buff)
extension:insertRelatedSkills("nyarz_yaoyi", "#nyarz_yaoyi_buff")

sgs.LoadTranslationTable{
    ["nyarz_luyi"] = "群阴·卢弈",
    ["&nyarz_luyi"] = "卢弈",
    ["#nyarz_luyi"] = "姝丽风华",
    ["designer:nyarz_luyi"] = "Nyarz",

    ["nyarz_fuxve"] = "复学",
    [":nyarz_fuxve"] = "出牌阶段结束时，你可以获得本阶段你失去的全部牌。你使用一张牌后，与之相同牌名的牌不计入你的手牌上限直到你的下个回合结束。",
    ["nyarz_yaoyi"] = "邀弈",
    [":nyarz_yaoyi"] = "出牌阶段，你可以使用一张手牌（无次数和距离限制），然后令一名其他角色也可以如此做。你以此法成为牌的目标后摸一张牌。",
    ["@nyarz_yaoyi-use"] = "你可以使用一张手牌（无距离和次数限制）<br/>若指定 %src 为目标，其摸一张牌",
    ["@nyarz_yaoyi-target"] = "请为“邀弈”选择一名目标",

    ["$nyarz_fuxve1"] = "今春风已至，万物可破坚冰而复生。",
    ["$nyarz_fuxve2"] = "可以此间琅琅书声，化江北之春风。",
    ["$nyarz_yaoyi1"] = "今以日月为棋、风雨作宫，邀君烂柯可乎？",
    ["$nyarz_yaoyi2"] = "千载之逆旅见万里之缺盈，但博小雅如何？",
    ["$nyarz_yaoyi3"] = "观棋而烂柯者，可解高山流水于交错。",
    ["$nyarz_yaoyi4"] = "相弈落子即可，无须杂言扰此间风雅。",
    ["~nyarz_luyi"] = "芳影随春风，落子定生死。",
}
-- AI
--复学

sgs.ai_skill_invoke.nyarz_fuxve = true

--邀弈

sgs.ai_skill_use["@@nyarz_yaoyi"] = function(self, prompt)
    if self.player:isKongcheng() then return end
    local cards = sgs.QList2Table(self.player:getHandcards())
    self:sortByUseValue(cards)
    local types = {"BasicCard","TrickCard","EquipCard"}
    for _,card in ipairs(cards) do
        if card:isAvailable(self.player) then
            local dummy = {isDummy=true,to=sgs.SPlayerList()}
            self["use"..types[card:getTypeId()]](self,card,dummy)
            if dummy.card and dummy.to then
                local tos = {}
                for _,to in sgs.qlist(dummy.to) do
                    table.insert(tos, to:objectName())
                end
                return string.format("%s->%s", card:toString(), table.concat(tos, "+"))
            end
        end
    end
end

sgs.ai_skill_playerchosen.nyarz_yaoyi = function(self, targets)
    if #self.friends_noself == 0 then
        local tos = sgs.QList2Table(targets)
        self:sort(tos, "handcard")
        return tos[1]
    end
    self:sort(self.friends_noself, "handcard", true)
    if math.random(1,3) == 1 then
        for _,to in ipairs(self.friends_noself) do
            for _,hand in sgs.qlist(to:getHandcards()) do
                if hand:isAvailable(to) then return to end
            end
        end
    end
    return self.friends_noself[1]
end

local nyarz_yaoyi_skill={}
nyarz_yaoyi_skill.name="nyarz_yaoyi"
table.insert(sgs.ai_skills,nyarz_yaoyi_skill)
nyarz_yaoyi_skill.getTurnUseCard=function(self,inclusive)
    if self.player:getMark("nyarz_yaoyi_failed-PlayClear") == 0 then 
        return sgs.Card_Parse("#nyarz_yaoyi:.:")
    else
        local cards = sgs.QList2Table(self.player:getHandcards())
        self:sortByUseValue(cards)
        local types = {"BasicCard","TrickCard","EquipCard"}
        for _,card in ipairs(cards) do
            if card:isAvailable(self.player) then
                local dummy = {isDummy=true,to=sgs.SPlayerList()}
                self["use"..types[card:getTypeId()]](self,card,dummy)
                if dummy.card and dummy.to then
                    return sgs.Card_Parse("#nyarz_yaoyi:.:")
                end
            end
        end
    end
end

sgs.ai_skill_use_func["#nyarz_yaoyi"] = function(card, use, self)
    use.card = card
end

sgs.ai_playerchosen_intention.nyarz_yaoyi = -20
sgs.ai_use_priority.nyarz_yaoyi = 7.8