-- 薛灵芸
nyarz_xvelingyun = sgs.General(extension, "nyarz_xvelingyun", "wei", 3, false, false, false)

nyarz_xialei = sgs.CreateTriggerSkill{
    name = "nyarz_xialei",
    events = {sgs.EventPhaseStart,sgs.CardsMoveOneTime},
    frequency = sgs.Skill_Frequent,
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()
        if event == sgs.EventPhaseStart then
            if player:getPhase() == sgs.Player_Start and room:askForSkillInvoke(player, self:objectName(), data) then
                room:broadcastSkillInvoke(self:objectName())
                room:askForGuanxing(player, room:getNCards(3))
                if room:askForSkillInvoke(player, self:objectName(), sgs.QVariant("draw"), false) then
                    room:drawCards(player, 1, self:objectName())
                end
            end
        elseif event == sgs.CardsMoveOneTime then
            local move = data:toMoveOneTime()
            if move.from and move.from:objectName() == player:objectName()
            and (move.from_places:contains(sgs.Player_PlaceHand) or move.from_places:contains(sgs.Player_PlaceEquip)) then
                 for _,id in sgs.qlist(move.card_ids) do
                    local card = sgs.Sanguosha:getCard(id)
                    if card:isRed() then
                        if room:askForSkillInvoke(player, self:objectName(), data) then
                            room:broadcastSkillInvoke(self:objectName())
                            room:askForGuanxing(player, room:getNCards(3))
                            if room:askForSkillInvoke(player, self:objectName(), sgs.QVariant("draw"), false) then
                                room:drawCards(player, 1, self:objectName())
                            end
                        end
                        return
                    end
                end
            end
        end
    end,
    can_trigger = function(self, target)
        return target and target:hasSkill(self:objectName())
    end,
}

nyarz_anzhiVS = sgs.CreateViewAsSkill{
    name = "nyarz_anzhi",
    response_pattern = "@@nyarz_anzhi",
    n = 99,
    expand_pile = "#nyarz_anzhi",
    view_filter = function(self, selected, to_select)
        if sgs.Self:getMark("nyarz_anzhi") == 0 then return false end
        if sgs.Self:getMark("nyarz_anzhi") == 1 then
            return sgs.Self:getPile("#nyarz_anzhi"):contains(to_select:getEffectiveId())
        end
        if sgs.Self:getMark("nyarz_anzhi") == 2 then
            return sgs.Self:getPile("#nyarz_anzhi"):contains(to_select:getEffectiveId())
            and (#selected < 1)
        end
    end,
    view_as = function(self, cards)
        if sgs.Self:getMark("nyarz_anzhi") == 0 then return nyarz_anzhiCard:clone() end
        if sgs.Self:getMark("nyarz_anzhi") == 1 then
            if #cards > 0 then
                local card = nyarz_anzhi_disCard:clone()
                for _,cc in ipairs(cards) do
                    card:addSubcard(cc)
                end
                return card
            end
        end
        if sgs.Self:getMark("nyarz_anzhi") == 2 then
            if #cards == 1 then
                local card = nyarz_anzhi_giveCard:clone()
                for _,cc in ipairs(cards) do
                    card:addSubcard(cc)
                end
                return card
            end
        end
    end,
    enabled_at_play = function(self, player)
        return player:getMark("nyarz_anzhi_disable-Clear") == 0
    end
}

nyarz_anzhiCard = sgs.CreateSkillCard{
    name = "nyarz_anzhi",
    target_fixed = true,
    on_use = function(self, room, player, targets)
        local room = player:getRoom()
        local ids = room:getNCards(3, true, false)
        room:returnToEndDrawPile(ids)

        room:setPlayerMark(player, "nyarz_anzhi", 1)
        room:notifyMoveToPile(player, ids, "nyarz_anzhi", sgs.Player_DrawPile, true)
        local first = room:askForUseCard(player, "@@nyarz_anzhi", "@nyarz_anzhi-discard")
        room:notifyMoveToPile(player, ids, "nyarz_anzhi", sgs.Player_DrawPile, false)

        if (not first) then 
            room:setPlayerMark(player, "nyarz_anzhi_disable-Clear", 1) 
            return false
        end

        if first then
            local log = sgs.LogMessage()
            log.type = "$DiscardCard"
            log.from = player
            log.card_str = table.concat(sgs.QList2Table(first:getSubcards()), "+")
            room:sendLog(log)

            local disable = true
            for _,id in sgs.qlist(first:getSubcards()) do
                local card = sgs.Sanguosha:getCard(id)
                local mark = string.format("@nyarz_anzhi_%s-Clear", card:getSuitString())
                if player:getMark(mark) == 0 then
                    disable = false
                end
                room:setPlayerMark(player, mark, 1)
            end
            if disable then
                room:setPlayerMark(player, "nyarz_anzhi_disable-Clear", 1) 
            end

            local reason = sgs.CardMoveReason(sgs.CardMoveReason_S_REASON_PUT, player:objectName(), self:objectName(), "")
            local move = sgs.CardsMoveStruct(first:getSubcards(), nil, sgs.Player_DiscardPile, reason)
            room:moveCardsAtomic(move, true)
        end
        
        local card_ids = sgs.IntList()
        local list = room:getTag("nyarz_anzhi"):toIntList()
        if (not ids) or (ids:isEmpty()) then return false end
        for _,id in sgs.qlist(room:getDiscardPile()) do
            if list:contains(id) then
                card_ids:append(id)
            end
        end
        if card_ids:isEmpty() then return false end

        room:setPlayerMark(player, "nyarz_anzhi", 2)
        room:notifyMoveToPile(player, card_ids, "nyarz_anzhi", sgs.Player_DiscardPile, true)
        local second = room:askForUseCard(player, "@@nyarz_anzhi", "@nyarz_anzhi-give")
        room:notifyMoveToPile(player, card_ids, "nyarz_anzhi", sgs.Player_DiscardPile, false)
        
        room:setPlayerMark(player, "nyarz_anzhi", 0)
        if second then
            for _,p in sgs.qlist(room:getAlivePlayers()) do
                if p:hasFlag("nyarz_anzhi_target") then
                    room:setPlayerFlag(p, "-nyarz_anzhi_target")
                    room:obtainCard(p, second:getSubcards():at(0))
                    break
                end
            end
        end
    end

}

nyarz_anzhi_disCard = sgs.CreateSkillCard{
    name = "nyarz_anzhi_dis",
    target_fixed = true,
    about_to_use = function(self,room,use)
        return
    end
}

nyarz_anzhi_giveCard = sgs.CreateSkillCard{
    name = "nyarz_anzhi_give",
    filter = function(self, targets, to_select)
        return #targets < 1
    end,
    about_to_use = function(self,room,use)
        room:setPlayerFlag(use.to:at(0), "nyarz_anzhi_target")
        return
    end
}

nyarz_anzhi = sgs.CreateTriggerSkill{
    name = "nyarz_anzhi",
    events = {sgs.Damaged},
    frequency = sgs.Skill_NotFrequent,
    view_as_skill = nyarz_anzhiVS,
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()
        if player:getMark("nyarz_anzhi_disable-Clear") == 0 then
            room:setPlayerMark(player, "nyarz_anzhi", 0)
            room:askForUseCard(player, "@@nyarz_anzhi", "@nyarz_anzhi-view")
        end
    end,
    can_trigger = function(self, target)
        return target and target:hasSkill(self:objectName())
        and target:isAlive()
    end,
}

nyarz_anzhi_record = sgs.CreateTriggerSkill{
    name = "#nyarz_anzhi_record",
    events = {sgs.CardsMoveOneTime, sgs.EventPhaseStart},
    frequency = sgs.Skill_NotFrequent,
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()
        if event == sgs.CardsMoveOneTime then
            if (not player:hasSkill(self:objectName())) then return false end
            local move = data:toMoveOneTime()
            if move.to_place ~= sgs.Player_DiscardPile then return false end
            local ids = room:getTag("nyarz_anzhi"):toIntList()
            if (not ids) or (ids:isEmpty()) then ids = sgs.IntList() end
            for _,id in sgs.qlist(move.card_ids) do
                if (not ids:contains(id)) then
                    ids:append(id)
                end
            end
            local tag = sgs.QVariant()
            tag:setValue(ids)
            room:setTag("nyarz_anzhi", tag)
        end
        if event == sgs.EventPhaseStart then
            if player:getPhase() ~= sgs.Player_NotActive then return false end
            room:removeTag("nyarz_anzhi")
        end
    end,
    can_trigger = function(self, target)
        return target ~= nil
    end,
}

nyarz_xvelingyun:addSkill(nyarz_xialei)
nyarz_xvelingyun:addSkill(nyarz_anzhi)
nyarz_xvelingyun:addSkill(nyarz_anzhiVS)
nyarz_xvelingyun:addSkill(nyarz_anzhi_record)
extension:insertRelatedSkills("nyarz_anzhi", "#nyarz_anzhi_record")

sgs.LoadTranslationTable{
    ["nyarz_xvelingyun"] = "群阴·薛灵芸",
    ["&nyarz_xvelingyun"] = "薛灵芸",
    ["#nyarz_xvelingyun"] = "金蛟巧刻",
    ["designer:nyarz_xvelingyun"] = "Nyarz",

    ["nyarz_xialei"] = "霞泪",
    [":nyarz_xialei"] = "准备阶段或当你失去红牌牌后，你可以卜算3，然后可以摸一张牌。",
    ["nyarz_xialei:draw"] = "你可以摸一张牌",
    ["nyarz_anzhi"] = "暗织",
    ["#nyarz_anzhi"] = "暗织",
    [":nyarz_anzhi"] = "出牌阶段或当你受到伤害后，你可以观看牌堆底的三张牌，然后你可以弃置其中任意张，并令一名角色获得一张本回合进入弃牌堆的牌。若弃置的牌的花色均不为本回合首次以此法弃置，此技能失效直到回合结束。",
    ["@nyarz_anzhi-view"] = "你可以发动“暗织”观看牌堆底的三张牌",
    ["@nyarz_anzhi-discard"] = "你可以弃置其中任意张牌",
    ["@nyarz_anzhi-give"] = "你可以令一名角色获得一张本回合进入弃牌堆的牌",

    ["$nyarz_xialei1"] = "清泪映霞光，玉壶盛离绪，一曲人断肠。",
    ["$nyarz_xialei2"] = "挽指撷彩线，凭泪润寒衣，霞漫天苍苍。",
    ["$nyarz_anzhi1"] = "深帏可无烛，独凭明镜照，可作衣裳。",
    ["$nyarz_anzhi2"] = "月于空，星于海，镜于心，三者皆明。",
    ["~nyarz_xvelingyun"] = "子规啼寒，泪结成红冰。",
}
-- AI
--霞泪

sgs.ai_skill_invoke.nyarz_xialei = true

--暗织

local nyarz_anzhi_skill={}
nyarz_anzhi_skill.name="nyarz_anzhi"
table.insert(sgs.ai_skills,nyarz_anzhi_skill)
nyarz_anzhi_skill.getTurnUseCard=function(self,inclusive)
    if self.player:getMark("nyarz_anzhi_disable-Clear") > 0 then return end
    return sgs.Card_Parse("#nyarz_anzhi:.:")
end

sgs.ai_skill_use_func["#nyarz_anzhi"] = function(card, use, self)
    use.card = card
end

sgs.ai_skill_use["@@nyarz_anzhi"] = function(self, prompt)
    if self.player:getMark("nyarz_anzhi") == 0 then return "#nyarz_anzhi:.:" end
    if self.player:getMark("nyarz_anzhi") == 1 then
        local dis = {}
        local min = math.max(0, self.room:getDrawPile():length() - 3)
        local need = true
        for i = min, self.room:getDrawPile():length() - 1, 1 do
            local id = self.room:getDrawPile():at(i)
            local card = sgs.Sanguosha:getCard(id)
            local mark = string.format("@nyarz_anzhi_%s-Clear", card:getSuitString())
            if self.player:getMark(mark) > 0 then
                table.insert(dis, id)
            else
                if need then
                    need = false
                    table.insert(dis, id)
                end
            end
        end
        return "#nyarz_anzhi_dis:"..table.concat(dis, "+")..":"
    end
    if self.player:getMark("nyarz_anzhi") == 2 then
        local ids = self.room:getTag("nyarz_anzhi"):toIntList()
        if (not ids) or (ids:isEmpty()) then return end
        local cards = {}
        for _,id in sgs.qlist(ids) do
            if self.room:getCardPlace(id) == sgs.Player_DiscardPile then
                table.insert(cards, sgs.Sanguosha:getCard(id))
            end
        end
        if #cards <= 0 then return end
        if self.player:getPhase() == sgs.Player_Play then
            self:sortByUseValue(cards)
            for i = 1, #cards, 1 do
                if (not cards[i]:isKindOf("EquipCard")) then
                    return "#nyarz_anzhi_give:"..cards[i]:getEffectiveId()..":->"..self.player:objectName()
                end
            end
            return "#nyarz_anzhi_give:"..cards[1]:getEffectiveId()..":->"..self.player:objectName()
        else
            self:sortByKeepValue(cards)
            self:sort(self.friends, "defense")
            return "#nyarz_anzhi_give:"..cards[1]:getEffectiveId()..":->"..self.friends[1]:objectName()
        end
    end
end