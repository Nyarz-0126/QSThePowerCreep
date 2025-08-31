-- 孙权
nyarz_sunquan = sgs.General(extension, "nyarz_sunquan$", "wu", 4, true, false, false)

nyarz_zhiheng = sgs.CreateTriggerSkill{
	name = "nyarz_zhiheng",
	events = {sgs.CardsMoveOneTime, sgs.PreCardUsed},
	frequency = sgs.Skill_Compulsory,
	priority = 1,
	on_trigger = function(self, event, player, data, room)
		if event == sgs.PreCardUsed then
			local use = data:toCardUse()
			if use.card and (use.card:isKindOf("BasicCard") or use.card:isNDTrick()) and player:getMark("nyarz_zhiheng") > 0 then
				local targets = room:getCardTargets(player, use.card, use.to)
				if targets:isEmpty() then return false end

				local names = {"peach", "analeptic", "ex_nihilo", "dongzhuxianji"}
				room:setPlayerMark(player, "nyarz_zhihenggood", 0)
				if table.contains(names, use.card:objectName()) then
					room:setPlayerMark(player, "nyarz_zhihenggood", 1)
				end
				local target = room:askForPlayerChosen(player, targets, self:objectName(), "@nyarz_zhiheng:"..use.card:objectName(), true, true)
				if target then
					room:broadcastSkillInvoke(self:objectName())
					use.to:append(target)
					data:setValue(use)
				end
			end
		elseif event == sgs.CardsMoveOneTime then
			local move = data:toMoveOneTime()
			if (move.from
				and move.from:objectName() == player:objectName()
				and move.from_places:contains(sgs.Player_PlaceHand))
			or (move.to 
				and move.to:objectName() == player:objectName()
				and move.to_place == sgs.Player_PlaceHand) then
				local mark = 0
				for _,card in sgs.qlist(player:getHandcards()) do
					if card:isRed() then mark = mark + 1 end
					if card:isBlack() then mark = mark - 1 end
				end

				local see = sgs.SPlayerList()
				see:append(player)
				if mark > 0 then
					room:setPlayerMark(player, "nyarz_zhiheng", mark)
					room:setPlayerMark(player, "&nyarz_zhiheng+:+red", mark, see)
					room:setPlayerMark(player, "&nyarz_zhiheng+:+black", 0, see)
				elseif mark < 0 then
					room:setPlayerMark(player, "nyarz_zhiheng", mark)
					room:setPlayerMark(player, "&nyarz_zhiheng+:+red", 0, see)
					room:setPlayerMark(player, "&nyarz_zhiheng+:+black", -1 * mark, see)
				else
					room:setPlayerMark(player, "nyarz_zhiheng", 0)
					room:setPlayerMark(player, "&nyarz_zhiheng+:+red", 0, see)
					room:setPlayerMark(player, "&nyarz_zhiheng+:+black", 0, see)
					room:sendCompulsoryTriggerLog(player, self:objectName())
					room:broadcastSkillInvoke(self:objectName())
					player:drawCards(1)
				end
			end
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName())
	end,
}

nyarz_zhiheng_buff = sgs.CreateTargetModSkill{
	name = "#nyarz_zhiheng_buff",
	pattern = "BasicCard,TrickCard",
	residue_func = function(self, from, card)
		if from:getMark("nyarz_zhiheng") < 0 then
			return nyarz_max_residue
		end
		return 0
	end,
	distance_limit_func = function(self, from, card)
		if from:getMark("nyarz_zhiheng") < 0 then
			return nyarz_max_distance
		end
		return 0
	end,
}

nyarz_shouchangVS = sgs.CreateViewAsSkill{
	name = "nyarz_shouchang",
	n = 99,
	response_pattern = "@@nyarz_shouchang",
	view_filter = function(self, selected, to_select)
		return #selected == 0 or not sgs.Self:hasFlag(self:objectName())
	end,
	view_as = function(self, cards)
		if #cards == 0 then return nil end
		local card = nyarz_shouchangCard:clone()
		for _, c in ipairs(cards) do
			card:addSubcard(c)
		end
		return card
	end,
	enabled_at_play = function(self, player)
		return player:getMark("nyarz_shouchang-Clear") == 0
	end,
}

nyarz_shouchangCard = sgs.CreateSkillCard{
	name = "nyarz_shouchang",
	will_throw = false,
	target_fixed = true,
	can_recast = true,
	handling_method = sgs.Card_MethodRecast,
	about_to_use = function(self, room, use)
		local player = use.from
		if player:isAlive() then
			if not player:hasFlag(self:objectName()) then
				room:addPlayerMark(player, "nyarz_shouchang-Clear")
			end

			local log = sgs.LogMessage()
			log.type = "$nyarz_shouchang_recaset"
			log.from = player
			log.arg = self:objectName()
			log.arg2 = self:subcardsLength()
			log.card_str = table.concat(sgs.QList2Table(self:getSubcards()), "+")
			room:sendLog(log)
			room:broadcastSkillInvoke(self:objectName())

			local reason = sgs.CardMoveReason(sgs.CardMoveReason_S_REASON_RECAST,player:objectName(),self:objectName(), "")
			room:moveCardTo(self, player, nil, sgs.Player_DiscardPile, reason, true)
			room:drawCards(player, self:getSubcards():length(), "recast")
		end
	end ,
}

nyarz_shouchang = sgs.CreateTriggerSkill{
	name = "nyarz_shouchang",
	events = {sgs.TargetConfirming},
	view_as_skill = nyarz_shouchangVS,
	on_trigger = function(self, event, player, data, room)
		local use = data:toCardUse()
		if use.card and use.card:getTypeId() ~= sgs.Card_TypeSkill then
			room:setPlayerFlag(player, "nyarz_shouchang")
			room:askForUseCard(player, "@@nyarz_shouchang", "@nyarz_shouchang")
			room:setPlayerFlag(player, "-nyarz_shouchang")
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName())
	end,
}

nyarz_sunquan:addSkill(nyarz_zhiheng)
nyarz_sunquan:addSkill(nyarz_zhiheng_buff)
nyarz_sunquan:addSkill(nyarz_shouchang)
nyarz_sunquan:addSkill("mobilemoujiuyuan")

sgs.LoadTranslationTable{
	["nyarz_sunquan"] = "群阴·孙权",
	["&nyarz_sunquan"] = "孙权",
	["#nyarz_sunquan"] = "年轻的贤君",
	["designer:nyarz_sunquan"] = "Nyarz",

	["nyarz_zhiheng"] = "权御",
	[":nyarz_zhiheng"] = "锁定技，根据你手牌中两种颜色的卡牌数，执行以下效果：\
	相等：摸一张牌；\
	红色多于黑色：使用基本牌和锦囊牌可以多选择一个目标；\
	黑色多于红色：使用基本牌和锦囊牌无次数和距离限制。",
	["@nyarz_zhiheng"] = "你可以为【%src】 选择一个额外的目标",
	["nyarz_shouchang"] = "守常",
	[":nyarz_shouchang"] = "出牌阶段限一次，你可以重铸任意张牌；当你成为牌的目标时，你可以重铸一张牌。",
	["@nyarz_shouchang"] = "你可以重铸一张牌",
	["$nyarz_shouchang_recaset"] = "%from 发动“%arg”重铸 %arg2 张牌为 %card",

	["$nyarz_zhiheng1"] = "帝王权术，在于巧用朝野。",
	["$nyarz_zhiheng2"] = "天下势动，故要沉心思虑。",
	["$nyarz_shouchang1"] = "乱世之中，自当有我一席之地",
	["$nyarz_shouchang2"] = "父兄之基，便由我来承继。",
	["~nyarz_sunquan"] = "英雄志远，奈何坎坷难行……",
}
-- AI
--权御

sgs.ai_skill_playerchosen.nyarz_zhiheng =  function(self, targets)
	for _,p in sgs.qlist(targets) do
		if self.player:getMark("nyarz_zhihenggood") > 0 then
			if self:isFriend(p) then return p end
		elseif self:isEnemy(p) then return p end
	end
	return nil
end

sgs.ai_playerchosen_intention.nyarz_zhiheng = function(self, from, to)
	if from:getMark("nyarz_zhihenggood") > 0 then
		sgs.updateIntention(from, to, -80)
	else
		sgs.updateIntention(from, to, 80)
	end
end

--守常

local nyarz_shouchang_skill = {}
nyarz_shouchang_skill.name = "nyarz_shouchang"
table.insert(sgs.ai_skills, nyarz_shouchang_skill)
nyarz_shouchang_skill.getTurnUseCard = function(self, inclusive)
	if self.player:getMark("nyarz_shouchang-Clear") == 0 then
		return sgs.Card_Parse("#nyarz_shouchang:.:")
	end
end

sgs.ai_skill_use_func["#nyarz_shouchang"] = function(card,use,self)
	sgs.ai_skill_use_func.ZhihengCard(card, use, self)
	if use.card then
		card:addSubcards(use.card:getSubcards())
		use.card = card
	end
end

sgs.ai_skill_use["@@nyarz_shouchang"] = function(self, prompt)
	local red = {}
	local black = {}
	for _,card in sgs.qlist(self.player:getHandcards()) do
		if card:isRed() then
			table.insert(red, card)
		elseif card:isBlack() then
			table.insert(black, card)
		end
	end
	if self.player:getPhase() ~= sgs.Player_NotActive then
		self:sortByUseValue(red, true)
		self:sortByUseValue(black, true)
	else
		self:sortByKeepValue(red)
		self:sortByKeepValue(black)
	end
	if self.player:getPhase() == sgs.Player_Play and self.player:getHandcardNum() > 10 and #red > 0 then
		return string.format("#nyarz_shouchang:%s:", red[1]:getEffectiveId())
	end
	if #red > 0then
		return string.format("#nyarz_shouchang:%s:", red[1]:getEffectiveId())
	elseif #black > 0 then
		return string.format("#nyarz_shouchang:%s:", black[1]:getEffectiveId())
	end
end

sgs.ai_use_value.nyarz_shouchang = sgs.ai_use_value.ZhihengCard
sgs.ai_use_priority.nyarz_shouchang = sgs.ai_use_priority.ZhihengCard
sgs.dynamic_value.benefit.nyarz_shouchang = sgs.dynamic_value.benefit.ZhihengCard
