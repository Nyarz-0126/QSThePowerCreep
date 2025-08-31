nyarz_sunyi = sgs.General(extension, "nyarz_sunyi", "wu", 5, true, false, false)

nyarz_jiqiao = sgs.CreateTriggerSkill{
	name = "nyarz_jiqiao",
	events = {sgs.CardUsed, sgs.CardResponded},
	frequency = sgs.Skill_NotFrequent,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		local card
		if event == sgs.CardUsed then
			card = data:toCardUse().card
		else
			card = data:toCardResponse().m_card
		end
        if (not card) or card:getTypeId() == sgs.Card_TypeSkill then return false end

		if room:askForSkillInvoke(player, self:objectName(), sgs.QVariant("draw")) then
			room:broadcastSkillInvoke(self:objectName())
			room:drawCards(player, 2, self:objectName())
			if player:isDead() then return false end

			local recast = room:askForExchange(player, self:objectName(), 1, 1, false, "@nyarz_jiqiao", true)
			if recast then
				local log = sgs.LogMessage()
				log.from = player
				log.type = "$RecastCard"
				log.card_str = table.concat(sgs.QList2Table(recast:getSubcards()), "+")
				room:sendLog(log)
	
				local reason = sgs.CardMoveReason(sgs.CardMoveReason_S_REASON_RECAST, player:objectName(), self:objectName(), "")
				room:moveCardTo(recast, nil, nil, sgs.Player_DiscardPile, reason)
				room:drawCards(player, recast:subcardsLength(), "recast")
				if player:isDead() then return false end
			end

			local hands = player:getHandcards()
			if hands:isEmpty() then return false end
			local color = hands:first():getColor()
			for _,c in sgs.qlist(hands) do
				if c:getColor() ~= color then
					room:loseHp(player, 1)
					return
				end
			end
			room:recover(player, sgs.RecoverStruct(self:objectName(), player, 1))
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName())
	end,
}

nyarz_sunyi:addSkill(nyarz_jiqiao)

sgs.LoadTranslationTable{
	["nyarz_sunyi"] = "群阴·孙翊",
	["&nyarz_sunyi"] = "孙翊",
	["#nyarz_sunyi"] = "腾龙翻江",
	["designer:nyarz_sunyi"] = "Nyarz",

	["nyarz_jiqiao"] = "激峭",
	[":nyarz_jiqiao"] = "当你使用或打出一张牌时，你可以摸两张牌，然后可以重铸一张手牌，最后若你的所有手牌颜色相同，你回复一点体力，否则你失去一点体力。",
	["nyarz_jiqiao:draw"] = "你可以发动“激峭”摸两张牌",
	["@nyarz_jiqiao"] = "你可以重铸一张手牌",

	["$nyarz_jiqiao1"] = "大丈夫行事，理应如火如荼！",
	["$nyarz_jiqiao2"] = "真男儿性情，当如烈火轰雷！",
	["~nyarz_sunyi"] = "吾竟死于此等小人之手，恨哉！恨哉！",
}
-- AI
--激峭

sgs.ai_skill_invoke.nyarz_jiqiao = function(self, data)
    if self.player:getLostHp() < 2 or self.player:getHp() > 3 then return true end
    local colors = {}
    for _,cc in sgs.qlist(self.player:getHandcards()) do
        local color = cc:getColorString()
        if (not table.contains(colors, color)) then
            table.insert(colors, color)
        end
    end
    local i = 2
    for _,id in sgs.qlist(self.room:getDrawPile()) do
        local card = sgs.Sanguosha:getCard(id)
        local color = card:getColorString()
        if (not table.contains(colors, color)) then
            table.insert(colors, color)
        end
        i = i - 1
        if i <= 0 then break end
    end
    if #colors <= 1 then return true end

    local red = 0
    local black = 0
    local other = 0
    for _,card in sgs.qlist(self.player:getHandcards()) do
        if card:isRed() then red = red + 1
        elseif card:isBlack() then black = black + 1
        else other = other + 1 end
    end
    local i = 3
    for _,id in sgs.qlist(self.room:getDrawPile()) do
        local card = sgs.Sanguosha:getCard(id)
        if card:isRed() then red = red + 1
        elseif card:isBlack() then black = black + 1
        else other = other + 1 end
        i = i - 1
        if i <= 0 then break end
    end
    if (red == 0) or (black == 0) or (other == 0) then
        return (red == 1) or (black == 1) or (other == 1)
    end
    return false
end

sgs.ai_skill_discard.nyarz_jiqiao = function(self,max,min)
    local dis = {}
    local cards = sgs.QList2Table(self.player:getHandcards())
    --self:sortByCardNeed(cards)
    self:sortByKeepValue(cards)
    local red = 0
    local black = 0
    local other = 0
    for _,card in ipairs(cards) do
        if card:isRed() then red = red + 1
        elseif card:isBlack() then black = black + 1
        else other = other + 1 end
    end

    for _,card in ipairs(cards) do
        if card:isRed() then
            if red == 1 then
                table.insert(dis, card:getEffectiveId())
                break
            end
        elseif card:isBlack() then
            if black == 1 then
                table.insert(dis, card:getEffectiveId())
                break
            end
        else
            if other == 1 then
                table.insert(dis, card:getEffectiveId())
                break
            end
        end
    end
    return dis
end