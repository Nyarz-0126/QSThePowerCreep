nyarz_liru = sgs.General(extension, "nyarz_liru", "qun", 3, true, false, false)
local function cardsChosen(room, player, target, reason, flag, num)
	local maxhand = target:getHandcardNum()
	local hand = 0
	local chosen = sgs.IntList()
	local cards = sgs.QList2Table(target:getCards(flag))
	local max = math.min(#cards, num)
	for i = 1, max, 1 do
		if hand >= maxhand then
			local newflag
			if string.find(flag, "e") then
				if string.find(flag, "j") then
					newflag = "ej"
				else
					newflag = "e"
				end
			else
				newflag = "j"
			end

			local id = room:askForCardChosen(player, target, newflag, reason, false, sgs.Card_MethodNone, chosen)
			chosen:append(id)
		else
			local id = room:askForCardChosen(player, target, flag, reason, false, sgs.Card_MethodNone, chosen)
			if room:getCardPlace(id) == sgs.Player_PlaceHand then
				hand = hand + 1
			else
				if not chosen:contains(id) then
					chosen:append(id)
				else
					if hand < maxhand then
						hand = hand + 1
					else
						local newflag
						if string.find(flag, "e") then
							if string.find(flag, "j") then
								newflag = "ej"
							else
								newflag = "e"
							end
						else
							newflag = "j"
						end
						for _,card in sgs.qlist(target:getCards(newflag)) do
							if not chosen:contains(card:getId()) then
								chosen:append(card:getId())
								break
							end
						end
					end
				end
			end
		end
	end
	if hand > 0 then
		cards = sgs.QList2Table(target:getHandcards())
		for i = 1, hand, 1 do
			chosen:append(cards[i]:getId())
		end
	end
	return chosen
end

nyarz_juece = sgs.CreateTriggerSkill{
	name = "nyarz_juece",
	events = {sgs.CardsMoveOneTime},
	frequency = sgs.Skill_NotFrequent,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		if room:getTag("FirstRound"):toBool() then return false end
		if player:getMark("nyarz_juece-Clear") > 0 then return false end
		local move = data:toMoveOneTime()
		if move.from and move.from:objectName() ~= player:objectName() 
		and move.from:isAlive() and move.from:getPhase() == sgs.Player_NotActive
		and (move.from_places:contains(sgs.Player_PlaceHand) or move.from_places:contains(sgs.Player_PlaceEquip)) then else return false end
		local empty = false
		if move.from:isKongcheng() then empty = true end
		local target = findMoveTo(room, move.from)
		room:setPlayerFlag(target, "nyarz_juece_target")
		local prompt = "damageto:"..move.from:getGeneralName()
		if room:askForSkillInvoke(player, self:objectName(), sgs.QVariant(prompt)) then
			room:broadcastSkillInvoke(self:objectName())
			room:setPlayerFlag(target, "-nyarz_juece_target")
			local damageNum = 1
			if not empty then room:setPlayerMark(player, "nyarz_juece-Clear", 1) end
			if empty then
				local _data = sgs.QVariant()
				_data:setValue(target)
				local choice = room:askForChoice(player, self:objectName(), "damage+draw+cancel", _data)
				if choice == "damage" then damageNum = 2 
				elseif choice == "draw" then player:drawCards(2, self:objectName()) end
			end
			room:damage(sgs.DamageStruct(self:objectName(), player, target, damageNum, sgs.DamageStruct_Normal))
			if player:isAlive() and player:getPhase() == sgs.Player_NotActive then
				room:askForDiscard(player, self:objectName(), 1, 1, false, true)
			end
		end
		room:setPlayerFlag(target, "-nyarz_juece_target")
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName())
	end,
}

nyarz_mieji = sgs.CreateViewAsSkill{
	name = "nyarz_mieji",
	n = 999,
	view_filter = function(self, selected, to_select)
		return to_select:isNDTrick()
	end,
	view_as = function(self, cards)
		if #cards > 0 then
			local cc = nyarz_miejiCard:clone()
			for _,card in ipairs(cards) do
				cc:addSubcard(card)
			end
			return cc
		end
	end,
	enabled_at_play = function(self, player)
		return not player:hasUsed("#nyarz_mieji")
	end
}

nyarz_miejiCard = sgs.CreateSkillCard{
	name = "nyarz_mieji",
	will_throw = false,
	filter = function(self, targets, to_select)
		return #targets < 1 and (not to_select:isNude()) and to_select:objectName() ~= sgs.Self:objectName()
	end,
	on_effect = function(self, effect)
		local room = effect.from:getRoom()
		room:showCard(effect.from, self:getSubcards())
		for _,id in sgs.qlist(self:getSubcards()) do
			room:setCardFlag(id, "nyarz_mieji")
			room:setCardTip(id, "nyarz_mieji")
		end
		local dis = cardsChosen(room, effect.from, effect.to, "nyarz_mieji", "he", self:subcardsLength())
		room:setPlayerMark(effect.to, "&nyarz_mieji-PlayClear", 1)
		room:throwCard(dis, self:objectName(), effect.to, effect.from)
	end
}

nyarz_mieji_limit = sgs.CreateProhibitSkill{
	name = "#nyarz_mieji_limit",
	is_prohibited = function(self, from, to, card)
		return card:hasFlag("nyarz_mieji") and from:objectName() ~= to:objectName() and to:getMark("&nyarz_mieji-PlayClear") == 0
	end,
}

nyarz_mieji_throw = sgs.CreateTriggerSkill{
	name = "#nyarz_mieji_throw",
	events = {sgs.EventPhaseEnd},
	frequency = sgs.Skill_NotFrequent,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		if player:getPhase() ~= sgs.Player_Play then return false end
		local dis = sgs.IntList()
		for _,card in sgs.qlist(player:getHandcards()) do
			if card:hasFlag("nyarz_mieji") then
				dis:append(card:getId())
			end
		end
		if dis:isEmpty() then return false end
		room:sendCompulsoryTriggerLog(player, "nyarz_mieji", true)
		local reason2 = sgs.CardMoveReason(sgs.CardMoveReason_S_REASON_DISCARD, player:objectName(), "nyarz_mieji", "")
		local move2 = sgs.CardsMoveStruct(dis, nil, sgs.Player_DiscardPile, reason2)
		room:moveCardsAtomic(move2, true)
		local log = sgs.LogMessage()
		log.type = "$DiscardCard"
		log.from = player
		log.card_str = table.concat(sgs.QList2Table(dis), "+")
		room:sendLog(log)
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName())
	end,
}

nyarz_fencheng = sgs.CreateZeroCardViewAsSkill{
	name = "nyarz_fencheng",
	frequency = sgs.Skill_Limited,
	limit_mark = "@nyarz_fencheng_mark",
	view_as = function(self)
		return nyarz_fenchengCard:clone()
	end,
	enabled_at_play = function(self, player)
		return player:getMark("@nyarz_fencheng_mark") > 0
	end
}

nyarz_fenchengCard = sgs.CreateSkillCard{
	name = "nyarz_fencheng",
	target_fixed = true,
	on_use = function(self, room, source, targets)
		local room = source:getRoom()
		room:setPlayerMark(source, "@nyarz_fencheng_mark", 0)
		
		room:setPlayerMark(source, "nyarz_fencheng_finish", 1)
		local nextp = source:getNextAlive(1)
		while(nextp:getMark("nyarz_fencheng_finish") == 0) do
			room:setPlayerMark(nextp, "nyarz_fencheng_finish", 1)
			room:damage(sgs.DamageStruct(self:objectName(), source, nextp, 1, sgs.DamageStruct_Fire))
			nextp = nextp:getNextAlive(1)
			room:getThread():delay(300)
		end
		for _,p in sgs.qlist(room:getAlivePlayers()) do
			room:setPlayerMark(p, "nyarz_fencheng_finish", 0)
		end

		room:setPlayerMark(source, "nyarz_fencheng_finish", 1)
		local nextp = source:getNextAlive(1)
		while(nextp:getMark("nyarz_fencheng_finish") == 0) do
			room:setPlayerMark(nextp, "nyarz_fencheng_finish", 1)
			
			if not nextp:getEquips():isEmpty() then
				local dis = sgs.IntList()
				for _,equip in sgs.qlist(nextp:getEquipsId()) do
					dis:append(equip)
				end
				local reason2 = sgs.CardMoveReason(sgs.CardMoveReason_S_REASON_DISCARD, source:objectName(), "nyarz_fencheng", "")
				local move2 = sgs.CardsMoveStruct(dis, nil, sgs.Player_DiscardPile, reason2)
				room:moveCardsAtomic(move2, true)
				local log = sgs.LogMessage()
				log.type = "$DiscardCard"
				log.from = nextp
				log.card_str = table.concat(sgs.QList2Table(dis), "+")
				room:sendLog(log)
				room:getThread():delay(300)
			end
			nextp = nextp:getNextAlive(1)
		end
		for _,p in sgs.qlist(room:getAlivePlayers()) do
			room:setPlayerMark(p, "nyarz_fencheng_finish", 0)
		end
	end
}

nyarz_liru:addSkill(nyarz_juece)
nyarz_liru:addSkill(nyarz_mieji)
nyarz_liru:addSkill(nyarz_mieji_limit)
nyarz_liru:addSkill(nyarz_mieji_throw)
nyarz_liru:addSkill(nyarz_fencheng)
extension:insertRelatedSkills("nyarz_mieji","#nyarz_mieji_limit")
extension:insertRelatedSkills("nyarz_mieji","#nyarz_mieji_throw")

sgs.LoadTranslationTable{
	["nyarz_liru"] = "群阴·李儒",
	["&nyarz_liru"] = "李儒",
	["#nyarz_liru"] = "烈火焚城",
	["designer:nyarz_liru"] = "Nyarz",

	["nyarz_juece"] = "绝策",
	[":nyarz_juece"] = "每回合限一次，一名其他角色于其回合外失去牌时，你可以对其造成1点伤害，然后若此时不在你的回合内，你弃置一张牌。\
	若其没有手牌，你重置此技能，然后可以选择一项：①令此伤害+1；②摸2张牌。",
	["nyarz_juece:damageto"] = "你可以对 %src 造成1点伤害",
	["nyarz_juece:damage"] = "令此伤害+1",
	["nyarz_juece:draw"] = "摸2张牌",
	["nyarz_mieji"] = "灭计",
	[":nyarz_mieji"] = "出牌阶段限一次，你可以展示任意张普通锦囊牌，然后弃置一名其他角色等量的牌。\
	本阶段内，你使用这些牌只能指定你与该角色为目标。出牌阶段结束时，弃置你以此法展示过的牌。",
	["nyarz_fencheng"] = "焚城", 
	[":nyarz_fencheng"] = "限定技，出牌阶段，你可以对所有其他角色依次造成1点火焰伤害，然后这些角色依次弃置装备区的所有牌。", 

	["$nyarz_juece1"] = "我，最喜欢落井下石。",
	["$nyarz_juece2"] = "一无所有？那就拿命来填！",
	["$nyarz_mieji1"] = "我要的是斩草除根。",
	["$nyarz_mieji2"] = "叫天天不应，叫地地不灵~",
	["$nyarz_fencheng1"] = "我要这满城的人都来给你陪葬。", 
	["$nyarz_fencheng2"] = "一把火烧他个精光吧！诶啊哈哈哈哈哈~", 
	["~nyarz_liru"] = "乱世的好戏才刚刚开始……",
}