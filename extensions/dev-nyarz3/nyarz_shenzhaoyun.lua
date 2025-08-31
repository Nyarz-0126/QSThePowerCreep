-- 赵云·神
nyarz_zhaoyun_god = sgs.General(extension, "nyarz_zhaoyun_god", "god", 1, true, true, false)

nyarz_jvejin_god = sgs.CreateTriggerSkill{
	name = "nyarz_jvejin_god",
	events = {sgs.CardsMoveOneTime,sgs.HpChanged},
	frequency = sgs.Skill_Compulsory,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		if event == sgs.CardsMoveOneTime then
			local move = data:toMoveOneTime()
			if move.from and move.from:objectName() == player:objectName()
			and move.from_places:contains(sgs.Player_PlaceHand) and player:getHandcardNum() == 0 then
			else return false end
		end
		if player:getHandcardNum() < (4 + player:getMark("&nyarz_jvejin_god")) then
			room:sendCompulsoryTriggerLog(player, self:objectName(), true, true)
			local n = 4 + player:getMark("&nyarz_jvejin_god") - player:getHandcardNum()
			player:drawCards(n, self:objectName())
		elseif player:getMark("&nyarz_jvejin_god") < 3 then
			room:sendCompulsoryTriggerLog(player, self:objectName(), true, true)
			room:addPlayerMark(player, "&nyarz_jvejin_god", 1)
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName()) and target:isAlive()
	end,
}

nyarz_longhun_god = sgs.CreateViewAsSkill{
	name = "nyarz_longhun_god",
	n = 999,
	tiansuan_type = "fire_slash,jink,peach,nullification",
	view_filter = function(self, selected, to_select)
		for _,card in ipairs(selected) do
			if to_select:getSuit() ~= card:getSuit() then return false end
		end
		return #selected < (sgs.Self:getMark("&nyarz_longhun_god-Clear") + 2)
	end,
	view_as = function(self, cards)
		local pattern = sgs.Self:getTag("nyarz_longhun_god"):toString()
		if sgs.Sanguosha:getCurrentCardUseReason() ~= sgs.CardUseStruct_CARD_USE_REASON_PLAY then
			local rpattern = sgs.Sanguosha:getCurrentCardUsePattern()
			if string.find(rpattern, "Slash") or string.find(rpattern, "slash") then
				pattern = "fire_slash"
			elseif string.find(rpattern, "Jink") or string.find(rpattern, "jink") then
				pattern = "jink"
			elseif string.find(rpattern, "Peach") or string.find(rpattern, "peach") then
				pattern = "peach"
			elseif string.find(rpattern, "Nullification") or string.find(rpattern, "nullification") then
				pattern = "nullification"
			else
				return nil
			end
		end
		if #cards >= (1 + sgs.Self:getMark("&nyarz_longhun_god-Clear")) then
			local cc = nyarz_longhun_godCard:clone()
			for _,card in ipairs(cards) do
				cc:addSubcard(card)
			end
			cc:setUserString(pattern)
			return cc
		end
	end,
	enabled_at_play = function(self, player)
		return true
	end,
	--[[enabled_at_nullification = function(self, player)
		return true
	end,]]
	enabled_at_response = function(self, player, pattern)
		if string.find(pattern, "Slash") or string.find(pattern, "slash") then
			return true
		elseif string.find(pattern, "Jink") or string.find(pattern, "jink") then
			return true
		elseif string.find(pattern, "Peach") or string.find(pattern, "peach") then
			return true
		elseif string.find(pattern, "Nullification") or string.find(pattern, "nullification") then
			return true
		else
			return false
		end
	end,
}

nyarz_longhun_godCard = sgs.CreateSkillCard{
	name = "nyarz_longhun_god",
	will_throw = false,
	filter = function(self, targets, to_select)
		local pattern = self:getUserString()

		local card = sgs.Sanguosha:cloneCard(pattern, sgs.Card_SuitToBeDecided, -1)
		card:setSkillName("nyarz_longhun_god")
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

		local card = sgs.Sanguosha:cloneCard(pattern, sgs.Card_SuitToBeDecided, -1)
		card:setSkillName("nyarz_longhun_god")
		card:deleteLater()

		if sgs.Sanguosha:getCurrentCardUseReason() == sgs.CardUseStruct_CARD_USE_REASON_PLAY then
			if (not card:isAvailable(sgs.Self)) then return false end
		end

		local qtargets = sgs.PlayerList()
		for _, p in ipairs(targets) do
			qtargets:append(p)
		end
		if card and card:canRecast() and #targets == 0 then
			return false
		end
		return card and card:targetsFeasible(qtargets, sgs.Self) 
	end,
	on_validate = function(self, card_use)
		local player = card_use.from
		local room = player:getRoom()
		local pattern = self:getUserString()

		local log = sgs.LogMessage()
		log.type = "#InvokeSkill"
		log.from = player
		log.arg = self:objectName()
		room:sendLog(log)

		if self:subcardsLength() == (player:getMark("&nyarz_longhun_god-Clear") + 1) then
			local log2 = sgs.LogMessage()
			log2.type = "$DiscardCard"
			log2.from = player
			log2.card_str = table.concat(sgs.QList2Table(self:getSubcards()), "+")
			room:sendLog(log2)

			local reason = sgs.CardMoveReason(sgs.CardMoveReason_S_REASON_DISCARD, player:objectName(), self:objectName(), "")
			local move = sgs.CardsMoveStruct(self:getSubcards(), nil, sgs.Player_DiscardPile, reason)
			room:moveCardsAtomic(move, true)
		else
			local log2 = sgs.LogMessage()
			log2.type = "$RecastCard"
			log2.from = player
			log2.card_str = table.concat(sgs.QList2Table(self:getSubcards()), "+")
			room:sendLog(log2)

			local reason = sgs.CardMoveReason(sgs.CardMoveReason_S_REASON_RECAST, player:objectName(), self:objectName(), "")
			local move = sgs.CardsMoveStruct(self:getSubcards(), nil, sgs.Player_DiscardPile, reason)
			room:moveCardsAtomic(move, true)
			if player:isAlive() then player:drawCards(self:subcardsLength(), "recast") end
		end

		local card = sgs.Sanguosha:getCard(self:getSubcards():at(0))
		local suit = card:getSuitString()
		if pattern == "fire_slash" and suit ~= "diamond" then
			room:addPlayerMark(player, "&nyarz_longhun_god-Clear", 1)
		elseif pattern == "jink" and suit ~= "club" then
			room:addPlayerMark(player, "&nyarz_longhun_god-Clear", 1)
		elseif pattern == "peach" and suit ~= "heart" then
			room:addPlayerMark(player, "&nyarz_longhun_god-Clear", 1)
		elseif pattern == "nullification" and suit ~= "spade" then
			room:addPlayerMark(player, "&nyarz_longhun_god-Clear", 1)
		end


		local card = sgs.Sanguosha:cloneCard(pattern, sgs.Card_SuitToBeDecided, -1)
		card:setSkillName("_nyarz_longhun_god")
		return card
	end,
	on_validate_in_response = function(self, player)
		local room = player:getRoom()

		local pattern = self:getUserString()

		local log = sgs.LogMessage()
		log.type = "#InvokeSkill"
		log.from = player
		log.arg = self:objectName()
		room:sendLog(log)

		if self:subcardsLength() == (player:getMark("&nyarz_longhun_god-Clear") + 1) then
			local log2 = sgs.LogMessage()
			log2.type = "$DiscardCard"
			log2.from = player
			log2.card_str = table.concat(sgs.QList2Table(self:getSubcards()), "+")
			room:sendLog(log2)

			local reason = sgs.CardMoveReason(sgs.CardMoveReason_S_REASON_DISCARD, player:objectName(), self:objectName(), "")
			local move = sgs.CardsMoveStruct(self:getSubcards(), nil, sgs.Player_DiscardPile, reason)
			room:moveCardsAtomic(move, true)
		else
			local log2 = sgs.LogMessage()
			log2.type = "$RecastCard"
			log2.from = player
			log2.card_str = table.concat(sgs.QList2Table(self:getSubcards()), "+")
			room:sendLog(log2)

			local reason = sgs.CardMoveReason(sgs.CardMoveReason_S_REASON_RECAST, player:objectName(), self:objectName(), "")
			local move = sgs.CardsMoveStruct(self:getSubcards(), nil, sgs.Player_DiscardPile, reason)
			room:moveCardsAtomic(move, true)
			if player:isAlive() then player:drawCards(self:subcardsLength(), "recast") end
		end

		local card = sgs.Sanguosha:getCard(self:getSubcards():at(0))
		local suit = card:getSuitString()
		if pattern == "fire_slash" and suit ~= "diamond" then
			room:addPlayerMark(player, "&nyarz_longhun_god-Clear", 1)
		elseif pattern == "jink" and suit ~= "club" then
			room:addPlayerMark(player, "&nyarz_longhun_god-Clear", 1)
		elseif pattern == "peach" and suit ~= "heart" then
			room:addPlayerMark(player, "&nyarz_longhun_god-Clear", 1)
		elseif pattern == "nullification" and suit ~= "spade" then
			room:addPlayerMark(player, "&nyarz_longhun_god-Clear", 1)
		end


		local card = sgs.Sanguosha:cloneCard(pattern, sgs.Card_SuitToBeDecided, -1)
		card:setSkillName("_nyarz_longhun_god")
		return card
	end
}

nyarz_zhaoyun_god:addSkill(nyarz_jvejin_god)
nyarz_zhaoyun_god:addSkill(nyarz_longhun_god)

sgs.LoadTranslationTable{
	["nyarz_zhaoyun_god"] = "群阴·神赵云",
	["&nyarz_zhaoyun_god"] = "神赵云",
	["#nyarz_zhaoyun_god"] = "天龙乘云",
	["designer:nyarz_zhaoyun_god"] = "Nyarz",
	
	["nyarz_jvejin_god"] = "绝境",
	[":nyarz_jvejin_god"] = "锁定技，当你失去最后的手牌后，或当你的体力值变化后，你将手牌摸至【4】张。若你未因此获得牌，令【】中数字+1，至多增加至7。",
	[":&nyarz_jvejin_god"] = "触发“绝境”时额外摸 %src 张牌",
	["nyarz_longhun_god"] = "龙魂",
	[":nyarz_longhun_god"] = "你可以弃置【1】张花色相同的牌，或重铸【2】张花色相同的牌，视作你使用或打出了一张【火杀】/【桃】/【闪】/【无懈可击】。\
	若你未按照以下规则选择牌，令【】中数字于本回合内+1：♦️-【火杀】/♥️-【桃】/♣️-【闪】/♠️-【无懈可击】。",
	--["@nyarz_longhun_god"] = "请使用【%src】",
	[":&nyarz_longhun_god"] = "发动“龙魂”须额外选择 %src 张牌",
	["nyarz_longhun_god:fire_slash"] = "火杀",
	["nyarz_longhun_god:jink"] = "闪",
	["nyarz_longhun_god:peach"] = "桃",
	["nyarz_longhun_god:nullification"] = "无懈可击",
}