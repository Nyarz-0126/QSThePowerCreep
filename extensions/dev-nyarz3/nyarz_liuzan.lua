
nyarz_liuzan = sgs.General(extension, "nyarz_liuzan", "wu", 4, true, true, false)

nyarz_fenyin = sgs.CreateTriggerSkill{
	name = "nyarz_fenyin",
	events = {sgs.CardsMoveOneTime},
	frequency = sgs.Skill_Compulsory,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		if room:getTag("FirstRound"):toBool() then return false end
		local move = data:toMoveOneTime()
		if move.to_place ~= sgs.Player_DiscardPile then return false end
		room:addPlayerMark(player, "&nyarz_fenyin", move.card_ids:length())
		local num = 8
		if player:getPhase() ~= sgs.Player_NotActive then num = 4 end
		while((player:getMark("&nyarz_fenyin") >= num) and player:isAlive()) do
			room:sendCompulsoryTriggerLog(player, self:objectName(), true, true)
			room:removePlayerMark(player, "&nyarz_fenyin", num)
			player:drawCards(1, self:objectName())
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName())
	end,
}

nyarz_lijiVS = sgs.CreateViewAsSkill
{
	name = "nyarz_liji",
	n = 99,
	response_pattern = "@@nyarz_liji",
	view_filter = function(self, selected, to_select)
		return #selected < sgs.Self:getMark("nyarz_liji")
	end,
	view_as = function(self, cards)
		if #cards == sgs.Self:getMark("nyarz_liji") then
			local cc = nyarz_lijiCard:clone()
			for _,card in ipairs(cards) do
				cc:addSubcard(card)
			end
			return cc
		end
	end,
	enabled_at_play = function(self, player)
		return false
	end
}

nyarz_lijiCard = sgs.CreateSkillCard
{
	name = "nyarz_liji",
	will_throw = true,
	filter = function(self, targets, to_select)
		return #targets < 1 and to_select:objectName() ~= sgs.Self:objectName()
	end,
	on_effect = function(self, effect)
		local room = effect.from:getRoom()
		if effect.to:isDead() then return false end
		room:damage(sgs.DamageStruct(self:objectName(), effect.from, effect.to, 1, sgs.DamageStruct_Normal))
	end,
}

nyarz_liji = sgs.CreateTriggerSkill{
	name = "nyarz_liji",
	events = {sgs.CardsMoveOneTime},
	frequency = sgs.Skill_NotFrequent,
	view_as_skill = nyarz_lijiVS,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		if room:getTag("FirstRound"):toBool() then return false end
		local move = data:toMoveOneTime()
		if move.to and move.to:objectName() == player:objectName()
		and player:isAlive() and move.to_place == sgs.Player_PlaceHand
		and player:getPhase() ~= sgs.Player_Draw then
			room:setPlayerMark(player, "nyarz_liji", move.card_ids:length())
			room:askForUseCard(player, "@@nyarz_liji", "@nyarz_liji:"..move.card_ids:length())
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName())
	end,
}

nyarz_liuzan:addSkill(nyarz_fenyin)
nyarz_liuzan:addSkill(nyarz_liji)
nyarz_liuzan:addSkill(nyarz_lijiVS)

sgs.LoadTranslationTable{
	["nyarz_liuzan"] = "群阴·留赞",
	["&nyarz_liuzan"] = "留赞",
	["#nyarz_liuzan"] = "高歌陷陈",
	["designer:nyarz_liuzan"] = "Nyarz",

	["nyarz_fenyin"] = "奋音",
	[":nyarz_fenyin"] = "锁定技，每有8张牌进入弃牌堆（你的回合内改为4张），你摸一张牌。",
	[":&nyarz_fenyin"] = "已有 %src 张牌进入弃牌堆",
	["nyarz_liji"] = "力激",
	[":nyarz_liji"] = "当你于摸牌阶段外获得牌后，你可以弃置等量的牌并对一名其他角色造成1点伤害。",
	["@nyarz_liji"] = "你可以弃置 %src 张牌并对一名其他角色造成1点伤害",

	["$nyarz_fenyin1"] = "昂首长歌，振奋作声。",
	["$nyarz_fenyin2"] = "奋音震天，力荡山河。",
	["$nyarz_liji1"] = "蓄势待发，全力一搏！",
	["$nyarz_liji2"] = "以寡敌众，遂相腾击。",
	["~nyarz_liuzan"] = "战先陷陈，生死无顾！",
}