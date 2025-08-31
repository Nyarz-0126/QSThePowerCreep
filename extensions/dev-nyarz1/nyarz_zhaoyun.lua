nyarz_zhaoyun = sgs.General(extension, "nyarz_zhaoyun", "shu", 4, true, true, false)

nyarz_duwang = sgs.CreateTriggerSkill{
	name = "nyarz_duwang",
	events = {sgs.CardUsed,sgs.CardResponded},
	frequency = sgs.Skill_Compulsory,
	on_trigger = function(self, event, player, data, room)
		local card 
		if event == sgs.CardUsed then
			card = data:toCardUse().card
		else
			local response = data:toCardResponse()
			if response.m_isUse then
				card = response.m_card
			end
		end
		if not card or card:getTypeId() == sgs.Card_TypeSkill then return false end

		local marks = {"&nyarz_duwang_basic","&nyarz_duwang_nobasic"}
		if card:isKindOf("BasicCard") then
			room:setPlayerMark(player, "&nyarz_duwang_basic", 1)
			room:setPlayerMark(player, "&nyarz_duwang_nobasic", 0)
		elseif player:getMark("&nyarz_duwang_nobasic") == 0 then
			room:setPlayerMark(player, "&nyarz_duwang_basic", 0)
			room:setPlayerMark(player, "&nyarz_duwang_nobasic", 1)
			room:sendCompulsoryTriggerLog(player, self:objectName(), true, true)
			room:drawCards(player, 1, self:objectName())
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName())
	end,
}

nyarz_duwang_buff = sgs.CreateTargetModSkill{
	name = "#nyarz_duwang_buff",
	pattern = "BasicCard",
	residue_func = function(self, from, card)
		if from:getMark("&nyarz_duwang_nobasic") > 0 then return nyarz_max_residue end
		return 0
	end,
	distance_limit_func = function(self, from, card)
		if from:getMark("&nyarz_duwang_nobasic") > 0 then return nyarz_max_distance end
		return 0
	end,
}

nyarz_longdanVS = sgs.CreateViewAsSkill{
	name = "nyarz_longdan",
	n = 2,
	frequency = sgs.Skill_Limited,
	limit_mark = "@nyarz_longdan_mark",
	view_filter = function(self, selected, to_select)
		return true
	end,
	view_as = function(self, cards)
		if #cards == 0 then return nil end

		local card = nyarz_longdanCard:clone()
		local pattern = sgs.Sanguosha:getCurrentCardUsePattern()
		card:setUserString(pattern)
		for _,c in ipairs(cards) do
			card:addSubcard(c)
		end
		return card
	end,
	enabled_at_play = function(self, player)
		return player:getMark("@nyarz_longdan_mark") > 0
	end,
	enabled_at_response = function(self, player, pattern)
		return player:getMark("@nyarz_longdan_mark") > 0
		and (string.find(pattern, "Slash") or string.find(pattern, "slash")
		or string.find(pattern, "Jink") or string.find(pattern, "jink"))
	end,
}

nyarz_longdanCard = sgs.CreateSkillCard{
	name = "nyarz_longdan",
	will_throw = false,
	filter = function(self, targets, to_select)
		local pattern = self:getUserString()
		if pattern == "" then
			pattern = "slash"
			if self:subcardsLength() == 2 then
				if self:isBlack() then
					pattern = "thunder_slash"
				elseif self:isRed() then
					pattern = "fire_slash"
				end
			end
		end

		local card = sgs.Sanguosha:cloneCard(pattern, sgs.Card_SuitToBeDecided, -1)
		card:setSkillName(self:objectName())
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
		local pattern = self:getUserString()
		if pattern == "" then
			pattern = "slash"
			if self:subcardsLength() == 2 then
				if self:isBlack() then
					pattern = "thunder_slash"
				elseif self:isRed() then
					pattern = "fire_slash"
				end
			end
		end

		local card = sgs.Sanguosha:cloneCard(pattern, sgs.Card_SuitToBeDecided, -1)
		card:setSkillName(self:objectName())
		card:deleteLater()

		if sgs.Sanguosha:getCurrentCardUseReason() == sgs.CardUseStruct_CARD_USE_REASON_PLAY
		and (not card:isAvailable(sgs.Self)) then return false end

		local qtargets = sgs.PlayerList()
		for _, p in ipairs(targets) do
			qtargets:append(p)
		end
		if card and card:canRecast() and #targets == 0 then
			return false
		end
		return card and card:targetsFeasible(qtargets, sgs.Self) --and card:isAvailable(sgs.Self)
	end,
	on_validate = function(self, card_use)
		local player = card_use.from
		local room = player:getRoom()
		room:setPlayerMark(player, "@nyarz_longdan_mark", 0)

		local log1 = sgs.LogMessage()
		log1.type = "#InvokeSkill"
		log1.from = player
		log1.arg = self:objectName()
		room:sendLog(log1)
		room:broadcastSkillInvoke(self:objectName())

		local log = sgs.LogMessage()
		log.from = player
		log.type = "$RecastCard"
		log.card_str = table.concat(sgs.QList2Table(self:getSubcards()), "+")
		room:sendLog(log)

		local reason = sgs.CardMoveReason(sgs.CardMoveReason_S_REASON_RECAST, player:objectName(), self:objectName(), "")
		local move = sgs.CardsMoveStruct(self:getSubcards(), nil, sgs.Player_DiscardPile, reason)
		room:moveCardsAtomic(move, true)
		if player:isAlive() then room:drawCards(player, self:subcardsLength(), "recast") end

		local pattern = self:getUserString()
		if pattern == "" then
			pattern = "slash"
			if self:subcardsLength() == 2 then
				if self:isBlack() then
					pattern = "thunder_slash"
				elseif self:isRed() then
					pattern = "fire_slash"
				end
			end
		end

		local card = sgs.Sanguosha:cloneCard(pattern, sgs.Card_SuitToBeDecided, -1)
		card:setSkillName(self:objectName())
		return card
	end,
	on_validate_in_response = function(self, player)
		local room = player:getRoom()
		room:setPlayerMark(player, "@nyarz_longdan_mark", 0)

		local log1 = sgs.LogMessage()
		log1.type = "#InvokeSkill"
		log1.from = player
		log1.arg = self:objectName()
		room:sendLog(log1)
		room:broadcastSkillInvoke(self:objectName())

		local log = sgs.LogMessage()
		log.from = player
		log.type = "$RecastCard"
		log.card_str = table.concat(sgs.QList2Table(self:getSubcards()), "+")
		room:sendLog(log)

		local reason = sgs.CardMoveReason(sgs.CardMoveReason_S_REASON_RECAST, player:objectName(), self:objectName(), "")
		local move = sgs.CardsMoveStruct(self:getSubcards(), nil, sgs.Player_DiscardPile, reason)
		room:moveCardsAtomic(move, true)
		if player:isAlive() then room:drawCards(player, self:subcardsLength(), "recast") end

		local pattern = self:getUserString()
		if pattern == "" then
			pattern = "slash"
			if self:subcardsLength() == 2 then
				if self:isBlack() then
					pattern = "thunder_slash"
				elseif self:isRed() then
					pattern = "fire_slash"
				end
			end
		end

		local card = sgs.Sanguosha:cloneCard(pattern, sgs.Card_SuitToBeDecided, -1)
		card:setSkillName(self:objectName())
		return card
	end
}

nyarz_longdan = sgs.CreateTriggerSkill{
	name = "nyarz_longdan",
	events = {sgs.CardUsed,sgs.CardResponded},
	frequency = sgs.Skill_Limited,
	limit_mark = "@nyarz_longdan_mark",
	view_as_skill = nyarz_longdanVS,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		local card
		if event == sgs.CardUsed then
			card = data:toCardUse().card
		else
			card = data:toCardResponse().m_card
		end

		if card
		and card:isKindOf("BasicCard")
		and card:getSkillName() ~= self:objectName()
		and player:getMark("@nyarz_longdan_mark") == 0 then
			room:sendCompulsoryTriggerLog(player, self:objectName(), true, true)
			room:setPlayerMark(player, "@nyarz_longdan_mark", 1)
			room:drawCards(player, 1, self:objectName())
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName())
	end,
}

nyarz_zhaoyun:addSkill(nyarz_duwang)
nyarz_zhaoyun:addSkill(nyarz_duwang_buff)
nyarz_zhaoyun:addSkill(nyarz_longdan)
nyarz_zhaoyun:addSkill(nyarz_longdanVS)
extension:insertRelatedSkills("nyarz_duwang", "#nyarz_duwang_buff")

sgs.LoadTranslationTable{
	["nyarz_zhaoyun"] = "群阴·赵云",
	["&nyarz_zhaoyun"] = "赵云",
	["#nyarz_zhaoyun"] = "金甲破阵",
	["designer:nyarz_zhaoyun"] = "Nyarz",

	["nyarz_duwang"] = "独往",
	[":nyarz_duwang"] = "锁定技，你使用基本牌/非基本牌时，若你使用的下一张牌为非基本牌/基本牌，则摸一张牌/无次数和距离限制。",
	["nyarz_duwang_basic"] = "独往:基本牌",
	["nyarz_duwang_nobasic"] = "独往:非基本牌",
	["nyarz_longdan"] = "龙胆",
	[":nyarz_longdan"] = "限定技，你可以重铸至多两张牌，视为使用或打出一张【杀】或【闪】。你不以此法使用或打出基本牌时，重置此技能并摸一张牌。",

	["$nyarz_duwang1"] = "斜阳落黄沙，龙腾万里，染就马上黄金甲。",
	["$nyarz_duwang2"] = "一骑突进驱千里，钢锋破竹靡万军。",
	["$nyarz_longdan1"] = "将军纵马冲敌阵，斩却王旗耀威风。",
	["$nyarz_longdan2"] = "清霜冷铁衣，沙场袍泽共分炙，马踏联营。",
	["~nyarz_zhaoyun"] = "雪漫黄金甲，大浪淘英雄。",
}
-- AI
--龙胆

sgs.ai_cardsview_valuable.nyarz_longdan = function(self, class_name, player)
    if self.player:getMark("@nyarz_longdan_mark") == 0 then return end
	if self.player:isNude() then return end
	local classname2objectname = {
		["Slash"] = "slash", ["IceSlash"] = "ice_slash",
		["FireSlash"] = "fire_slash", ["ThunderSlash"] = "thunder_slash",
        ["Jink"] = "jink"
	}
	local name = classname2objectname[class_name]
	if not name then return end
    local cards = sgs.QList2Table(self.player:getCards("he"))
    self:sortByKeepValue(cards)
    if self:isWeak() or #cards <= 2 then
        return string.format("#nyarz_longdan:"..cards[1]:getEffectiveId()..":"..name)
    else
        if #cards == 1 then
            return string.format("#nyarz_longdan:"..cards[1]:getEffectiveId()..":"..name)
        else
            return string.format("#nyarz_longdan:"..cards[1]:getEffectiveId().."+"..cards[2]:getEffectiveId()..":"..name)
        end
    end
end

local nyarz_longdan_skill={}
nyarz_longdan_skill.name="nyarz_longdan"
table.insert(sgs.ai_skills,nyarz_longdan_skill)
nyarz_longdan_skill.getTurnUseCard=function(self,inclusive)
    if self.player:getMark("@nyarz_longdan_mark") == 0 then return end
    local cards = sgs.QList2Table(self.player:getCards("he"))
    self:sortByUseValue(cards, true)

    local canuse = {"fire_slash", "thunder_slash", "slash"}
    for _,pattern in ipairs(canuse) do
        local card = sgs.Sanguosha:cloneCard(pattern, sgs.Card_SuitToBeDecided, -1)
        card:addSubcard(cards[1])
        card:deleteLater()
        if (not card:isAvailable(self.player)) then continue end

        local use = {isDummy=true,to=sgs.SPlayerList()}
        --self:useCardByClassName(card, use)
        self["useBasicCard"](self,card,use)
        if use.card then
            self.nyarz_longdan_to = use.to
            if #cards <= 2 then
                return sgs.Card_Parse("#nyarz_longdan:"..cards[1]:getEffectiveId()..":"..pattern)
            else
                local card_str = string.format("#nyarz_longdan:%s+%s:%s",cards[1]:getEffectiveId(), cards[2]:getEffectiveId(), pattern)
                return sgs.Card_Parse(card_str)
            end
        end
    end
end

sgs.ai_skill_use_func["#nyarz_longdan"] = function(card, use, self)
    use.card = card
    if use.to then use.to = self.nyarz_longdan_to end
end

sgs.ai_use_priority.nyarz_longdan = 8