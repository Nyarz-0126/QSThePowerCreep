nyarz_zhaoyan = sgs.General(extension, "nyarz_zhaoyan", "wei", 3, true, true, false)

nyarz_funing = sgs.CreateTriggerSkill{
	name = "nyarz_funing",
	events = {sgs.CardFinished},
	frequency = sgs.Skill_Compulsory,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		local use = data:toCardUse()
		if use.from and use.from:objectName() == player:objectName() and player:isAlive()
		and use.card and use.card:isKindOf("Slash") and player:getMark("&nyarz_funing-Clear") == 0 then
			local suit = use.card:getSuitString()
			local names = player:getMarkNames()
			local mark = nil
			for _,p in ipairs(names) do
				if (string.find(p,"&nyarz_funing_suit")) and (player:getMark(p) > 0) then
					mark = p
					break
				end
			end
			if mark and player:getMark(mark) > 0 then 
				if string.find(mark,suit.."_char") then return false end
				room:setPlayerMark(player, mark, 0)
				mark = string.sub(mark,1,-7)
			else
				mark = "&nyarz_funing_suit"
			end
			mark = mark.."+"..suit.."_char-Clear"
			room:setPlayerMark(player, mark, 1)

			room:sendCompulsoryTriggerLog(player, self:objectName(), true, true)
			local recast = sgs.IntList()
			for _,card in sgs.qlist(player:getHandcards()) do
				if card:getSuit() == use.card:getSuit() then
					recast:append(card:getEffectiveId())
				end
			end
			if recast:isEmpty() then
				room:setPlayerMark(player, "&nyarz_funing-Clear", 1)
				room:loseHp(player, 1)
				if player:isAlive() then player:drawCards(3, self:objectName()) end
			else
				local log = sgs.LogMessage()
				log.type = "$RecastCard"
				log.from = player
				log.card_str = table.concat(sgs.QList2Table(recast), "+")
				room:sendLog(log)
		
				local reason = sgs.CardMoveReason(sgs.CardMoveReason_S_REASON_RECAST, player:objectName(), self:objectName(), "")
				local move = sgs.CardsMoveStruct(recast, nil, sgs.Player_DiscardPile, reason)
				room:moveCardsAtomic(move, true)
		
				if player:isAlive() then player:drawCards(recast:length(), "recast") end
				if player:isAlive() then player:drawCards(1, self:objectName()) end
				if player:isAlive() then room:addPlayerHistory(player, use.card:getClassName(), -1) end
			end
		end

	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName())
	end,
}

nyarz_funing_buff = sgs.CreateTargetModSkill{
	name = "#nyarz_funing_buff",
	distance_limit_func = function(self, from, card)
		if from:hasSkill("nyarz_funing") then return 1000 end
		return 0
	end,
}

nyarz_bingji = sgs.CreateTriggerSkill{
	name = "nyarz_bingji",
	events = {sgs.CardsMoveOneTime,sgs.EventPhaseChanging},
	frequency = sgs.Skill_Compulsory,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		if event == sgs.CardsMoveOneTime then
			local move = data:toMoveOneTime()
			if room:getTag("FirstRound"):toBool() then return false end 
			if move.from and move.from:objectName() == player:objectName() and player:isAlive() then

				local n = 0
				local max = player:getHp()
				for i = 0, move.card_ids:length() - 1, 1 do
					if move.from_places:at(0) == sgs.Player_PlaceHand
					or move.from_places:at(0) == sgs.Player_PlaceEquip then
						n = n + 1
					end
					if n >= max then break end
				end
				if n == 0 then return false end

				local a = 0
				local b = 0
				for _,card in sgs.qlist(player:getHandcards()) do
					if card:hasFlag("nyarz_bingji") then a = a + 1 
					else b = b + 1 end
				end
				if a > b then return false end

				room:sendCompulsoryTriggerLog(player, self:objectName(), true, true)
				local ids = player:drawCardsList(n, self:objectName())
				if player:isDead() then return false end
				for _,id in sgs.qlist(ids) do
					room:getCardOwner(id):objectName()
					if room:getCardOwner(id):objectName() == player:objectName() then
						local card = sgs.Sanguosha:getCard(id)
						room:setCardFlag(card, "nyarz_bingji")
						room:setCardTip(id, "nyarz_bingji")
						room:setPlayerCardLimitation(player, "use", card:toString(), false)
					end
				end
			end
		end
		if event == sgs.EventPhaseChanging then
			local change = data:toPhaseChange()
			if change.to == sgs.Player_Discard then
				for _,card in sgs.qlist(player:getHandcards()) do
					if card:hasFlag("nyarz_bingji") then room:ignoreCards(player, card) end
				end
			end
			if change.to == sgs.Player_NotActive then
				room:clearPlayerCardLimitation(player, false)
				for _,card in sgs.qlist(player:getHandcards()) do
					if card:hasFlag("nyarz_bingji") then
						local id = card:getId()
						room:setCardFlag(card, "-nyarz_bingji")
						room:setCardTip(id, "-nyarz_bingji")
					end
				end
			end
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName())
	end,
}

nyarz_zhaoyan:addSkill(nyarz_funing)
nyarz_zhaoyan:addSkill(nyarz_funing_buff)
nyarz_zhaoyan:addSkill(nyarz_bingji)
extension:insertRelatedSkills("nyarz_funing", "#nyarz_funing_buff")

sgs.LoadTranslationTable{
	["nyarz_zhaoyan"] = "群阴·赵俨",
	["&nyarz_zhaoyan"] = "赵俨",
	["#nyarz_zhaoyan"] = "酣战方遒",
	["designer:nyarz_zhaoyan"] = "Nyarz",

	["nyarz_funing"] = "抚宁",
	[":nyarz_funing"] = "锁定技，你使用【杀】无距离限制。\
	每回合每种花色限一次，在你使用的【杀】结算后，若你的手牌中有与此【杀】相同花色的牌，你重铸这些牌并摸一张牌，令此【杀】不计入次数限制。否则你失去1点体力并摸3张牌，令此技能失效直到回合结束。",
	[":&nyarz_funing"] = "“抚宁”将于本回合内失效",
	["nyarz_funing_suit"] = "抚宁：",
	["nyarz_bingji"] = "秉纪",
	[":nyarz_bingji"] = "锁定技，当你失去牌后，若你手牌中因此技能无法使用的牌数不大于其他牌，你摸本次失去牌数量的牌（至多为你的体力值），因此获得的牌不计入手牌上限且无法使用直到你的回合结束。",

	["$nyarz_funing1"] = "今天下不安，为官一方者当权衡利弊，以安民心。",
	["$nyarz_funing2"] = "我负朝廷之望，怎可弃重而取轻？",
	["$nyarz_bingji1"] = "奉丞相敕令，督七军备战，赏罚之令皆出于我。",
	["$nyarz_bingji2"] = "治一郡如统三军，唯赏罚分明可保其境。",
	["~nyarz_zhaoyan"] = "四面皆敌，实不知该如何是好。",
}