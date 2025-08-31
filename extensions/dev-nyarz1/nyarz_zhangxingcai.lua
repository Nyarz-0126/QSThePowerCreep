-- 张星彩
nyarz_zhangxingcai = sgs.General(extension, "nyarz_zhangxingcai", "shu", 3, false, false, false)

nyarz_shenxian = sgs.CreateTriggerSkill{
	name = "nyarz_shenxian",
	events = {sgs.CardsMoveOneTime,sgs.CardUsed,sgs.CardResponded},
	frequency = sgs.Skill_Compulsory,
	on_trigger = function(self, event, player, data, room)
		local draw = false
		if event == sgs.CardsMoveOneTime then
			local move = data:toMoveOneTime()
			if move.to_place == sgs.Player_DiscardPile 
			and (bit32.band(move.reason.m_reason, sgs.CardMoveReason_S_MASK_BASIC_REASON) ~= sgs.CardMoveReason_S_REASON_USE) then
				for _, id in sgs.qlist(move.card_ids) do
					local card = sgs.Sanguosha:getCard(id)
					if (not card:hasFlag("CardUse")) and card:isKindOf("BasicCard") then
						draw = true
						break
					end
				end
			end
		elseif event == sgs.CardUsed then
			local card = data:toCardUse().card
			draw = card and card:isKindOf("BasicCard")
		elseif event == sgs.CardResponded then
			local card = data:toCardResponse().m_card			
			draw = card and card:isKindOf("BasicCard")
		end

		if draw then
			local point_set = {}
			for _, card in sgs.qlist(player:getHandcards()) do
				local num = card:getNumber()
				if not table.contains(point_set, num) then
					table.insert(point_set, num)
					if #point_set == 13 then return end
				end
			end

			room:sendCompulsoryTriggerLog(player, self:objectName())
			room:broadcastSkillInvoke(self:objectName())
			room:drawCards(player, 1, self:objectName())
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName())
	end,
}

shenxianjudge = sgs.CreateTriggerSkill{
	name = "#shenxianjudge",
	events = {sgs.PreCardUsed, sgs.CardResponded},
	frequency = sgs.Skill_Compulsory,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		local card = nil
		if event == sgs.PreCardUsed then
			card = data:toCardUse().card
		else
			local response = data:toCardResponse()
			if response.m_isUse then
				card = response.m_card
			end
		end

		if card and card:getHandlingMethod() == sgs.Card_MethodUse then
			room:setCardFlag(card, "CardUse")
		end
	end,
	can_trigger = function(self, target)
		return target ~= nil
	end,
}

nyarz_qiangwu = sgs.CreateZeroCardViewAsSkill{
	name = "nyarz_qiangwu",
	view_as = function(self, cards)
		return nyarz_qiangwuCard:clone()
	end, 
	enabled_at_play = function(self, player)
		return not player:hasUsed("#nyarz_qiangwu")
	end, 
}

nyarz_qiangwuCard = sgs.CreateSkillCard{
	name = "nyarz_qiangwu",
	target_fixed = true,
	on_use = function(self, room, player, targets)
		local room = player:getRoom()
		room:drawCards(player, 2, self:objectName())
		local card = room:askForDiscard(player, self:objectName(), 1, 1, true, true, "@nyarz_qiangwu")
		if card then
			for _,id in sgs.qlist(card:getSubcards()) do
				local card = sgs.Sanguosha:getCard(id)
				room:setPlayerMark(player, "&nyarz_qiangwu-PlayClear", card:getNumber())
			end
		end
	end
}

nyarz_qiangwuta = sgs.CreateTargetModSkill{
	name = "#exnyarz_qiangwuta",
	pattern = "BasicCard,TrickCard",
	residue_func = function(self, from, card)
		local mark = from:getMark("&nyarz_qiangwu-PlayClear")
		if mark > 0 and card:getNumber() >= mark then
			return nyarz_max_residue
		end
		return 0
	end,
	distance_limit_func = function(self, from, card)
		local mark = from:getMark("&nyarz_qiangwu-PlayClear")
		if mark > 0 and card:getNumber() <= mark then
			return nyarz_max_distance
		end
		return 0
	end,
}

nyarz_zhangxingcai:addSkill(nyarz_shenxian)
nyarz_zhangxingcai:addSkill(shenxianjudge)
nyarz_zhangxingcai:addSkill(nyarz_qiangwu)
nyarz_zhangxingcai:addSkill(nyarz_qiangwuta)
extension:insertRelatedSkills("nyarz_shenxian","#shenxianjudge")
extension:insertRelatedSkills("nyarz_qiangwu","#nyarz_qiangwu")

sgs.LoadTranslationTable{
	["nyarz_zhangxingcai"] = "群阴·张星彩",
	["&nyarz_zhangxingcai"] = "张星彩",
	["#nyarz_zhangxingcai"] = "临军对阵",
	["designer:nyarz_zhangxingcai"] = "Nyarz",

	["nyarz_shenxian"] = "甚贤",
	[":nyarz_shenxian"] = "锁定技，若你手牌中没有所有点数牌，①每当有基本牌不因使用进入弃牌堆时，你摸一张牌。②你使用或打出基本牌时，摸一张牌。",
	["nyarz_qiangwu"] = "枪舞",
	[":nyarz_qiangwu"] = "出牌阶段限一次，你可以摸两张牌，然后你可以弃置一张牌。若你弃置了牌，你此阶段使用不小于/不大于弃置的牌的点数的牌无次数/距离限制。",
	["@nyarz_qiangwu"] = "你可以弃置一张牌",

	["$nyarz_shenxian1"] = "辅君复汉，臣妾当效己力！",
	["$nyarz_shenxian2"] = "非为沙场之将，愿尽复国之心！",
	["$nyarz_qiangwu1"] = "臂枪走马，枪舞飒飒！",
	["$nyarz_qiangwu2"] = "兴汉社稷，挥我长枪！",
	["~nyarz_zhangxingcai"] = "贼军难挡，汉室难兴……",
}
-- AI
--枪舞

local nyarz_qiangwu_skill = {}
nyarz_qiangwu_skill.name = "nyarz_qiangwu"
table.insert(sgs.ai_skills, nyarz_qiangwu_skill)
nyarz_qiangwu_skill.getTurnUseCard = function(self, inclusive)
	if not self.player:hasUsed("#nyarz_qiangwu") then
		return sgs.Card_Parse("#nyarz_qiangwu:.:")
	end
end

sgs.ai_skill_use_func["#nyarz_qiangwu"] = function(card, use, self)
	use.card = card
end

sgs.ai_skill_discard.nyarz_qiangwu = function(self, discard_num, min_num, optional, include_equip)
	local cards = sgs.QList2Table(self.player:getCards("he"))
	self:sortByKeepValue(cards)
	local to_discard = {}
	local min = 13
	local slash = 0
	for _,card in ipairs(cards) do
		if card:isKindOf("Slash") then
			slash = slash + 1
			if card:getNumber() <= 13 then min = card:getNumber() end
		end
	end
	if slash >= 2 then
		for _,card in ipairs(cards) do
			if card:getNumber() <= min then 
				table.insert(to_discard,card:getEffectiveId())
				break
			end
		end
	end
	return to_discard
end

sgs.ai_use_priority.nyarz_qiangwu = 8