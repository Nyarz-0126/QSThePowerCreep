nyarz_zhugejin = sgs.General(extension, "nyarz_zhugejin", "wu", 3, true, false, false)

nyarz_mingzhe = sgs.CreateTriggerSkill{
	name = "nyarz_mingzhe",
	events = {sgs.CardsMoveOneTime,sgs.BeforeCardsMove},
	frequency = sgs.Skill_Compulsory,
	priority = 1,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		if event == sgs.CardsMoveOneTime then
			local move = data:toMoveOneTime()
			if (not move.from) or (move.from:objectName() ~= player:objectName()) then return false end
			local n = 0
			for i = 0, move.card_ids:length() - 1, 1 do
				if move.from_places:at(i) == sgs.Player_PlaceEquip 
				or move.from_places:at(i) == sgs.Player_PlaceHand then
					local id = move.card_ids:at(i)
					local card = sgs.Sanguosha:getCard(id)
					if card:isRed() then n = n + 1 end
				end
			end
			if n <= 0 then return false end
			player:drawCards(n, self:objectName())
		end
		if event == sgs.BeforeCardsMove then
			local move = data:toMoveOneTime()
			if (not move.from) or (move.from:objectName() ~= player:objectName()) then return false end
			local show = sgs.IntList()
			for i = 0, move.card_ids:length() - 1, 1 do
				if move.from_places:at(i) == sgs.Player_PlaceEquip 
				or move.from_places:at(i) == sgs.Player_PlaceHand then
					local id = move.card_ids:at(i)
					local card = sgs.Sanguosha:getCard(id)
					if card:isRed() then show:append(id) end
				end
			end
			if show:isEmpty() then return false end
			room:sendCompulsoryTriggerLog(player, self:objectName(), true, true)
			room:showCard(player, show)
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName())
		and (target:getPhase() ~= sgs.Player_Play) and target:isAlive()
	end,
}

nyarz_huanshi = sgs.CreateTriggerSkill{
	name = "nyarz_huanshi",
	events = {sgs.AskForRetrial},
	frequency = sgs.Skill_NotFrequent,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		if player:getCardCount() < 2 then return false end
		local judge = data:toJudge()
		if room:getTag("nyarz_huanshi") then room:removeTag("nyarz_huanshi") end
		room:setTag("nyarz_huanshi", data)

		local prompt = string.format("@nyarz_huanshi:%s::%s:", judge.who:getGeneralName(), judge.reason)
		local show_cards = room:askForExchange(player, self:objectName(), 9999, 2, true, prompt, true)
		if not show_cards then return false end
		local ids = show_cards:getSubcards()
		local invoke_log = sgs.LogMessage()
		invoke_log.type = "#InvokeSkill"
		invoke_log.from = player
		invoke_log.arg = self:objectName()
		room:sendLog(invoke_log)
		room:broadcastSkillInvoke(self:objectName())
		room:notifySkillInvoked(player, self:objectName())

		room:showCard(player, ids)
		room:fillAG(ids, judge.who)
		local change = room:askForAG(judge.who, ids, false, self:objectName(), "nyarz_huanshi_chosen:"..judge.reason)
		room:clearAG(judge.who)
		ids:removeOne(change)

		local card = sgs.Sanguosha:getCard(change)
		room:retrial(card, player, judge, self:objectName(), false)

		local recast = sgs.IntList()
		for _,id in sgs.qlist(ids) do
			if room:getCardOwner(id):objectName() == player:objectName() then
				recast:append(id)
			end
		end
		if recast:isEmpty() then return false end
		local log = sgs.LogMessage()
		log.type = "$RecastCard"
		log.from = player
		log.card_str = table.concat(sgs.QList2Table(recast), "+")
		room:sendLog(log)

		local reason = sgs.CardMoveReason(sgs.CardMoveReason_S_REASON_RECAST, player:objectName(), self:objectName(), "")
		local move = sgs.CardsMoveStruct(recast, nil, sgs.Player_DiscardPile, reason)
		room:moveCardsAtomic(move, true)

		player:drawCards(recast:length(), "recast")
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName())
	end,
}

nyarz_hongyuanVS = sgs.CreateViewAsSkill
{
	name = "nyarz_hongyuan",
	n = 99,
	response_pattern = "@@nyarz_hongyuan",
	view_filter = function(self, selected, to_select)
		return #selected < 1
	end,
	view_as = function(self, cards)
		if #cards == 1 then
			local card = nyarz_hongyuanCard:clone()
			card:addSubcard(cards[1])
			return card
		end
	end,
	enabled_at_play = function(self, player)
		return false
	end
}

nyarz_hongyuanCard = sgs.CreateSkillCard
{
	name = "nyarz_hongyuan",
	will_throw = false,
	filter = function(self, targets, to_select)
		return #targets < 1 and to_select:objectName() ~= sgs.Self:objectName()
		and to_select:getMark("&nyarz_hongyuan_chosen+#"..sgs.Self:objectName()) == 0
	end,
	on_effect = function(self, effect)
		local room = effect.from:getRoom()
		local _player = sgs.SPlayerList()
		_player:append(effect.from)
		room:addPlayerMark(effect.to, "&nyarz_hongyuan_chosen+#"..effect.from:objectName(), 1, _player)
		room:obtainCard(effect.to, self, false)
	end
}

nyarz_hongyuan = sgs.CreateTriggerSkill{
	name = "nyarz_hongyuan",
	events = {sgs.CardsMoveOneTime,sgs.EventPhaseEnd},
	frequency = sgs.Skill_NotFrequent,
	priority = 1,
	view_as_skill = nyarz_hongyuanVS,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		if room:getTag("FirstRound"):toBool() then return false end
		if event == sgs.EventPhaseEnd then
			for _,p in sgs.qlist(room:getAlivePlayers()) do
				room:setPlayerMark(p, "nyarz_hongyuan", 0)
			end
		end
		if event == sgs.CardsMoveOneTime then
			if not player:hasSkill(self:objectName()) then return false end
			if player:isDead() then return false end
			local mark = "nyarz_hongyuan"
			if player:getMark(mark) > 0 then return false end

			local move = data:toMoveOneTime()
			if move.to and move.to:objectName() == player:objectName()
			and move.to_place == sgs.Player_PlaceHand then else return false end
			if move.card_ids:length() < 2 then return false end
			if not room:askForSkillInvoke(player, self:objectName(), sgs.QVariant("give:"..move.card_ids:length()), false) then return false end
			
			for i = 1, move.card_ids:length(), 1 do
				local give = room:askForUseCard(player, "@@nyarz_hongyuan", "@nyarz_hongyuan")
				if not give then break end
				room:addPlayerMark(player, "nyarz_hongyuan", 1)
				if player:isDead() then break end
			end
			for _,p in sgs.qlist(room:getAlivePlayers()) do
				room:setPlayerMark(p, "&nyarz_hongyuan_chosen+#"..player:objectName(), 0)
			end
		end
	end,
	can_trigger = function(self, target)
		return target ~= nil
	end,
}

nyarz_zhugejin:addSkill(nyarz_mingzhe)
nyarz_zhugejin:addSkill(nyarz_huanshi)
nyarz_zhugejin:addSkill(nyarz_hongyuan)
nyarz_zhugejin:addSkill(nyarz_hongyuanVS)

sgs.LoadTranslationTable{
	["nyarz_zhugejin"] = "群阴·诸葛瑾",
	["&nyarz_zhugejin"] = "诸葛瑾",
	["#nyarz_zhugejin"] = "风雅神逸",
	["designer:nyarz_zhugejin"] = "Nyarz",

	["nyarz_mingzhe"] = "明哲",
	[":nyarz_mingzhe"] = "锁定技，当你于出牌阶段外失去红色牌后，你展示之并摸等量的牌。",
	["nyarz_huanshi"] = "缓释",
	[":nyarz_huanshi"] = "一名角色的判定牌生效前，你可以展示至少两张牌，令其选择其中一张代替判定牌，然后你重铸剩下的牌。",
	["@nyarz_huanshi"] = "你可以发动“缓释”，为 %src 的 “%arg” 判定展示至少两张牌",
	["nyarz_huanshi_chosen"] = "请选择一张牌作为“%src”的判定牌",
	["nyarz_hongyuan"] = "弘援",
	[":nyarz_hongyuan"] = "每阶段限一次，你一次性获得至少两张牌后，可以交给至多等量名其他角色各一张牌。",
	["nyarz_hongyuan:give"] = "你可以发动“弘援”交给至多 %src 名其他角色各一张牌",
	["@nyarz_hongyuan"] = "你可以将一张牌交给本次未以此法获得过牌的其他角色",
	["nyarz_hongyuan_chosen"] = "已给过牌",

	["$nyarz_mingzhe1"] = "知势则明志，明志则练达。",
	["$nyarz_mingzhe2"] = "知之曰明哲，明哲实作则。",
	["$nyarz_huanshi1"] = "仁者，信者，行天下。",
	["$nyarz_huanshi2"] = "以君子之道，行兵家之事。",
	["$nyarz_hongyuan1"] = "后援即刻就到，诸将莫急。",
	["$nyarz_hongyuan2"] = "只待援军内外夹攻，必胜！",
	["~nyarz_zhugejin"] = "遇明主，得偿毕生所愿，足矣。",
}