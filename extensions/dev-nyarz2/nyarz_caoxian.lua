-- 曹宪
nyarz_caoxian = sgs.General(extension, "nyarz_caoxian", "wei", 3, false, false, false)

nyarz_lingxi = sgs.CreateTriggerSkill{
    name = "nyarz_lingxi",
    events = {sgs.CardFinished},
    frequency = sgs.Skill_NotFrequent,
    on_trigger = function(self, event, player, data, room)
        local use = data:toCardUse()
        if (not card) or use.card:getTypeId() == sgs.Card_TypeSkill or use.card:isKindOf("DelayedTrick") then
            return false
        end

        local put = sgs.IntList()
        if (use.card:getSkillName() ~= "") then
            for _,id in sgs.qlist(use.card:getSubcards()) do
                if room:getCardPlace(id) ~= sgs.Player_PlaceHand then
                    put:append(id)
                end
            end
        else
            if room:getCardPlace(use.card:getEffectiveId()) ~= sgs.Player_PlaceHand then
                put:append(use.card:getEffectiveId())
            end
        end
        if put:isEmpty() then return false end

        player:setTag("nyarz_lingxi_use", data)
        local prompt = "put:"..use.card:objectName()
        if room:askForSkillInvoke(player, self:objectName(), sgs.QVariant(prompt)) then
            room:broadcastSkillInvoke(self:objectName())
            player:addToPile("nyarz_lingxi_yi", put, true, nil, sgs.CardMoveReason(sgs.CardMoveReason_S_REASON_PUT, player:objectName(), player:objectName(), self:objectName(), ""))
            if player:isDead() then return false end
            
            local card = sgs.Sanguosha:getCard(player:getPile("nyarz_lingxi_yi"):at(0))
            local mark = string.format("&nyarz_lingxi+%s+%s_char+%s",card:objectName(), card:getSuitString(), card:getNumber())
            room:setPlayerMark(player, mark, 1)
            if player:getPile("nyarz_lingxi_yi"):length() > 4 then
                room:setPlayerMark(player, mark, 0)
                local discard = sgs.IntList()
                local n = player:getPile("nyarz_lingxi_yi"):length() - 4

                card = sgs.Sanguosha:getCard(player:getPile("nyarz_lingxi_yi"):at(n))
                mark = string.format("&nyarz_lingxi+%s+%s_char+%s",card:objectName(), card:getSuitString(), card:getNumber())
                room:setPlayerMark(player, mark, 1)

                for _,id in sgs.qlist(player:getPile("nyarz_lingxi_yi")) do
                    discard:append(id)
                    n = n - 1
                    if n <= 0 then break end
                end

                local log = sgs.LogMessage()
                log.type = "$EnterDiscardPile"
                log.card_str = table.concat(sgs.QList2Table(discard), "+")
                room:sendLog(log)

                local reason = sgs.CardMoveReason(sgs.CardMoveReason_S_REASON_PUT, player:objectName(), self:objectName(), "")
                local move = sgs.CardsMoveStruct(discard, nil, sgs.Player_DiscardPile, reason)
                room:moveCardsAtomic(move, true)
            end
            if player:isDead() then return false end
            local suits = {}
            for _,id in sgs.qlist(player:getPile("nyarz_lingxi_yi")) do
                local suit = sgs.Sanguosha:getCard(id):getSuitString()
                if (not table.contains(suits, suit)) then
                    table.insert(suits, suit)
                end
            end
            local n = 2*(#suits) - player:getHandcardNum()
            if n > 0 then
                player:drawCards(n, self:objectName())
            else
                if player:getHandcardNum() > n then
                    local dis = n * -1
                    room:askForDiscard(player, self:objectName(), dis, dis, false, false)
                    local target = room:askForPlayerChosen(player, room:getOtherPlayers(player), self:objectName(), "@nyarz_lingxi", true, true)
                    if target then
                        if target:isNude() then
                            room:loseHp(target, 1)
                        else
                            room:askForDiscard(target, self:objectName(), 2, 2, false, true)
                        end
                    end
                end
            end
        end
                            
    end,
}

nyarz_zhifouVS = sgs.CreateZeroCardViewAsSkill{
    name = "nyarz_zhifou",
    view_as = function(self)
        return nyarz_zhifouCard:clone()
    end,
    enabled_at_play = function(self, player)
        return (not player:isKongcheng()) and (player:getMark("nyarz_zhifou-Clear") == 0)
    end,
    enabled_at_response = function(self, player, pattern)
        if string.find(pattern, "peach") or string.find(pattern, "Peach") then
            return (not player:isKongcheng()) and (player:getMark("nyarz_zhifou-Clear") == 0)
        end
        return false 
    end
}

nyarz_zhifouCard = sgs.CreateSkillCard{
    name = "nyarz_zhifou",
    will_throw = false,
    filter = function(self, targets, to_select)
        local pattern = "peach"

		local card = sgs.Sanguosha:cloneCard(pattern, sgs.Card_SuitToBeDecided, -1)
		card:setSkillName("nyarz_zhifou")
        for _,cc in sgs.qlist(sgs.Self:getHandcards()) do
            card:addSubcard(cc)
        end
        card:deleteLater()

		if card and card:targetFixed() then
			return false
		end
		local qtargets = sgs.PlayerList()
		for _, p in ipairs(targets) do
			qtargets:append(p)
		end
		return card and card:targetFilter(qtargets, to_select, sgs.Self) and not sgs.Self:isProhibited(to_select, card, qtargets)
	end,
	feasible = function(self, targets)
		local pattern = "peach"

		local card = sgs.Sanguosha:cloneCard(pattern, sgs.Card_SuitToBeDecided, -1)
		card:setSkillName("nyarz_zhifou")
        for _,cc in sgs.qlist(sgs.Self:getHandcards()) do
            card:addSubcard(cc)
        end
        card:deleteLater()

		local qtargets = sgs.PlayerList()
		for _, p in ipairs(targets) do
			qtargets:append(p)
		end

        if sgs.Sanguosha:getCurrentCardUseReason() == sgs.CardUseStruct_CARD_USE_REASON_PLAY
        and (not card:isAvailable(sgs.Self)) then return false end

		return card and card:targetsFeasible(qtargets, sgs.Self) --and card:isAvailable(sgs.Self)
	end,
	on_validate = function(self, card_use)
		local player = card_use.from
        local room = player:getRoom()

        local pattern = "peach"
        room:setPlayerMark(player, "nyarz_zhifou-Clear", 1)

        local card = sgs.Sanguosha:cloneCard(pattern, sgs.Card_SuitToBeDecided, -1)
		card:setSkillName(self:objectName())
        for _,cc in sgs.qlist(player:getHandcards()) do
            card:addSubcard(cc)
        end

		return card
	end,
    on_validate_in_response = function(self, player)
        local room = player:getRoom()

        local pattern = "peach"
        room:setPlayerMark(player, "nyarz_zhifou-Clear", 1)

        local card = sgs.Sanguosha:cloneCard(pattern, sgs.Card_SuitToBeDecided, -1)
		card:setSkillName(self:objectName())
        for _,cc in sgs.qlist(player:getHandcards()) do
            card:addSubcard(cc)
        end

        return card
    end
}

nyarz_zhifou = sgs.CreateTriggerSkill{
    name = "nyarz_zhifou",
    events = {sgs.CardsMoveOneTime},
    frequency = sgs.Skill_NotFrequent,
    view_as_skill = nyarz_zhifouVS,
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()
        local move = data:toMoveOneTime()
        if move.from and move.from_places:contains(sgs.Player_PlaceHand) and move.is_last_handcard then
            local target = room:findPlayerByObjectName(move.from:objectName())
            if target and target:isAlive() and target:getPhase() == sgs.Player_NotActive then
                local _data = sgs.QVariant()
                _data:setValue(target)
                if room:askForSkillInvoke(player, self:objectName(), _data) then
                    room:broadcastSkillInvoke(self:objectName())
                    room:setPlayerMark(player, "nyarz_zhifou-Clear", 1)
                    local suits = {}
                    local get = sgs.Sanguosha:cloneCard("jink", sgs.Card_SuitToBeDecided, -1)
                    for _,id in sgs.qlist(room:getDrawPile()) do
                        local card = sgs.Sanguosha:getCard(id)
                        local suit = card:getSuitString()
                        if (not table.contains(suits, suit)) then
                            table.insert(suits, suit)
                            get:addSubcard(card)
                        end
                    end
                    if #suits > 0 then
                        room:obtainCard(target, get, false)
                    end
                    get:deleteLater()
                end
            end
        end           
    end,
    can_trigger = function(self, target)
        return target and target:hasSkill(self:objectName())
        and target:getMark("nyarz_zhifou-Clear") == 0
    end,
}

nyarz_caoxian:addSkill(nyarz_lingxi)
nyarz_caoxian:addSkill(nyarz_zhifou)
nyarz_caoxian:addSkill(nyarz_zhifouVS)

sgs.LoadTranslationTable{
    ["nyarz_caoxian"] = "群阴·曹宪",
    ["&nyarz_caoxian"] = "曹宪",
    ["#nyarz_caoxian"] = "元春呈祥",
    ["designer:nyarz_caoxian"] = "Nyarz",

    ["nyarz_lingxi"] = "灵犀",
    [":nyarz_lingxi"] = "当你使用的牌结算后，你可以将此牌当作“翼”置于武将牌上，然后将手牌数调整至“翼”花色的两倍。若你的“翼”多于四张，先移去最先置入的若干张。若你因此失去手牌，你可以令一名其他角色弃置两张牌，不能弃置时其失去一点体力。",
    ["nyarz_lingxi:put"] = "你可以发动“灵犀”将【%src】置于武将牌上",
    ["@nyarz_lingxi"] = "你可以令一名其他角色弃置两张牌",
    ["nyarz_lingxi_yi"] = "翼",
    [":&nyarz_lingxi"] = "第一张放置的“翼”为标记所示的那张牌",
    ["nyarz_zhifou"] = "知否",
    [":nyarz_zhifou"] = "每回合限一次，①你可以将全部手牌当作【桃】使用；②一名角色于其回合外失去最后的手牌后，你可以令其获得每种花色的牌各一张。",

    ["$nyarz_lingxi1"] = "火树绕东风，星雨绽彩翼，此日阖家团圆。",
    ["$nyarz_lingxi2"] = "熙攘人间气，最暖不夜城，今夕把酒达旦。",
    ["$nyarz_zhifou1"] = "名庐邀雪柳，此夜阑珊灯火，映万家欢颜。",
    ["$nyarz_zhifou2"] = "曈日换旧符，可知新岁鸿运，所愿所得。",
    ["~nyarz_caoxian"] = "清酒入喉苦，新岁无所忧。",
}
-- AI
--灵犀

sgs.ai_skill_playerchosen.nyarz_lingxi = function(self, targets)
    if #self.enemies == 0 then return nil end
    self:sort(self.enemies, "defense")
    return self.enemies[1]
end

sgs.ai_playerchosen_intention.nyarz_lingxi = 40

sgs.ai_skill_invoke.nyarz_lingxi = function(self, data)
    local use = self.player:getTag("nyarz_lingxi_use"):toCardUse()
    if use.card:isKindOf("EquipCard") then return false end
    local all = sgs.IntList()
    for _,id in sgs.qlist(self.player:getPile("nyarz_lingxi_yi")) do
        all:append(id)
    end
    if (use.card:getSkillName() ~= "") then
        for _,id in sgs.qlist(use.card:getSubcards()) do
            if self.room:getCardPlace(id) ~= sgs.Player_PlaceHand then
                all:append(id)
            end
        end
    else
        if self.room:getCardPlace(use.card:getEffectiveId()) ~= sgs.Player_PlaceHand then
            all:append(use.card:getEffectiveId())
        end
    end
    local new
    if all:length() <= 4 then
        new = all
    else
        new = sgs.IntList()
        for i = all:length() - 4, all:length() - 1, 1 do
            new:append(all:at(i))
        end
    end
    local suits = {}
    for _,id in sgs.qlist(new) do
        local suit = sgs.Sanguosha:getCard(id):getSuitString()
        if (not table.contains(suits, suit)) then
            table.insert(suits, suit)
        end
    end
    return ((2*(#suits)) + 2) >= self.player:getHandcardNum()
end

--知否

sgs.ai_cardsview_valuable.nyarz_zhifou = function(self, class_name, player)
    if self.player:isKongcheng() or (self.player:getMark("nyarz_zhifou-Clear") > 0) then return end
    if class_name ~= "Peach" then return end
    for _,card in sgs.qlist(self.player:getHandcards()) do
        if card:isKindOf(class_name) and (self.player:getHandcardNum() > 1) then return end
    end
    return "#nyarz_zhifou:.:"
end

local nyarz_zhifou_skill={}
nyarz_zhifou_skill.name="nyarz_zhifou"
table.insert(sgs.ai_skills,nyarz_zhifou_skill)
nyarz_zhifou_skill.getTurnUseCard=function(self,inclusive)
    if self.player:isKongcheng() or (self.player:getMark("nyarz_zhifou-Clear") > 0) then return end
    local pattern = "peach"
    if self.player:getHandcardNum() > 1 then
        for _,card in sgs.qlist(self.player:getHandcards()) do
            if card:objectName() == pattern then return end
        end
    end
    local card = sgs.Sanguosha:cloneCard(pattern, sgs.Card_SuitToBeDecided, -1)
    card:deleteLater()
    if (not card:isAvailable(self.player)) then return end

    local use = {isDummy=true,to=sgs.SPlayerList()}
    --self:useCardByClassName(card, use)
    self["useBasicCard"](self,card,use)
    if use.card then
        self.nyarz_zhifou_to = use.to
        return sgs.Card_Parse("#nyarz_zhifou:.:")
    end
end

sgs.ai_skill_use_func["#nyarz_zhifou"] = function(card, use, self)
    use.card = card
    if use.to then use.to = self.nyarz_zhifou_to end
end

sgs.ai_use_priority.nyarz_zhifou = sgs.ai_use_priority.Peach

sgs.ai_skill_invoke.nyarz_zhifou = function(self, data)
    local target = data:toPlayer()
    return target and self:isFriend(target)
end