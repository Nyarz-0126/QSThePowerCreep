
nyarz_xiahouyuan = sgs.General(extension, "nyarz_xiahouyuan", "wei", 4, true, false, false)

local function jnyarz_jijincanplay(player)
	local patterns = {"nullification", "snatch", "dismantlement", "collateral", "ex_nihilo", "duel", "fire_attack", "amazing_grace", "savage_assault", "archery_attack", "god_salvation", "iron_chain"}
	for _,p in ipairs(patterns) do
		if player:getMark("nyarz_jijin_juguan_remove_"..p) == 0 then
			local card = sgs.Sanguosha:cloneCard(p, sgs.Card_SuitToBeDecided, -1)
			card:setSkillName("nyarz_jijin")
			if card:isAvailable(player) then
				card:deleteLater()
				return true
			end
			card:deleteLater()
		end
	end
	return false
end

nyarz_jijin = sgs.CreateZeroCardViewAsSkill{
	name = "nyarz_jijin",
	juguan_type = "nullification,snatch,dismantlement,collateral,ex_nihilo,duel,fire_attack,amazing_grace,savage_assault,archery_attack,god_salvation,iron_chain",
	view_as = function(self, card)
		local card = sgs.Self:getTag("nyarz_jijin"):toCard()
		local pattern = card:objectName()

		if sgs.Sanguosha:getCurrentCardUseReason() == sgs.CardUseStruct_CARD_USE_REASON_RESPONSE_USE then
			pattern = sgs.Sanguosha:getCurrentCardUsePattern()
			if pattern ~= "nullification" then
				return nil
			end
		end

		if pattern then
			local cc = nyarz_jijinCard:clone()
			cc:setUserString(pattern)
			return cc
		end
		return nil
	end,
	enabled_at_play = function(self, player)
		if player:getMark("nyarz_jijinused-Clear") > 0 then return false end
		return jnyarz_jijincanplay(player)
	end,
	--[[enabled_at_nullification = function(self, player)
		if player:getMark("nyarz_jijinused-Clear") > 0 then return false end
		return player:getMark("nyarz_jijin_juguan_remove_nullification") == 0
	end,]]
	enabled_at_response = function(self, player, pattern)
		if player:getMark("nyarz_jijinused-Clear") > 0 then return false end
		return player:getMark("nyarz_jijin_juguan_remove_nullification") == 0 and pattern == "nullification"
	end
}

nyarz_jijinCard = sgs.CreateSkillCard {
	name = "nyarz_jijin",
	will_throw = false,
	handling_method = sgs.Card_MethodNone,
	player = nil,
	on_use = function(self, room, source)
		player = source
	end,
	filter = function(self, targets, to_select, player)		
		local pattern = self:getUserString()	
		local card = sgs.Sanguosha:cloneCard(pattern, sgs.Card_SuitToBeDecided, -1)
		card:setSkillName("nyarz_jijin")
		if card and card:targetFixed() then
			return false
		end
		local qtargets = sgs.PlayerList()
		for _, p in ipairs(targets) do
			qtargets:append(p)
		end
		card:deleteLater()
		return card and card:targetFilter(qtargets, to_select, sgs.Self) and not sgs.Self:isProhibited(to_select, card, qtargets)
	end,
	target_fixed = function(self)		
		local pattern = self:getUserString()
		local card = sgs.Sanguosha:cloneCard(pattern, sgs.Card_SuitToBeDecided, -1)
		return card and card:targetFixed()
	end,
	feasible = function(self, targets)		
		local pattern = self:getUserString()
		local card = sgs.Sanguosha:cloneCard(pattern, sgs.Card_SuitToBeDecided, -1)
		card:setSkillName("nyarz_jijin")
		local qtargets = sgs.PlayerList()
		for _, p in ipairs(targets) do
			qtargets:append(p)
		end
		return card and card:targetsFeasible(qtargets, sgs.Self)
	end,
	on_validate = function(self, card_use)
		local source = card_use.from
		local room = source:getRoom()	
		local pattern = self:getUserString()
		local use_card = sgs.Sanguosha:cloneCard(pattern, sgs.Card_SuitToBeDecided, 0)
		room:addPlayerMark(source, "nyarz_jijin_juguan_remove_"..pattern)
		room:addPlayerMark(source, "nyarz_jijinused-Clear")
		room:addPlayerMark(source, "nyarz_jijinusedtimes")

		room:setPlayerCardLimitation(source, "use", use_card:getClassName().."|.|.|hand", false)
		
		use_card:setSkillName("nyarz_jijin")
		return use_card	
	end,
	on_validate_in_response = function(self, source)
		local room = source:getRoom()
		local pattern = self:getUserString()
		local use_card = sgs.Sanguosha:cloneCard(pattern, sgs.Card_SuitToBeDecided, 0)
		room:addPlayerMark(source, "nyarz_jijin_juguan_remove_"..pattern)
		room:addPlayerMark(source, "nyarz_jijinused-Clear")
		room:addPlayerMark(source, "nyarz_jijinusedtimes")

		room:setPlayerCardLimitation(source, "use", use_card:getClassName().."|.|.|hand", false)

		use_card:setSkillName("nyarz_jijin")
		return use_card	
	end,
}

nyarz_jijindraw = sgs.CreateTriggerSkill{
	name = "#nyarz_jijindraw",
	events = {sgs.CardUsed},
	frequency = sgs.Skill_Compulsory,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		local use = data:toCardUse()
		if use.card:isKindOf("SkillCard") then return false end
		if not use.card:isKindOf("TrickCard") then return false end
		local targets = room:findPlayersBySkillName("nyarz_jijin")
		for _,p in sgs.qlist(targets) do
			if p:getMark("nyarz_jijin_juguan_remove_"..use.card:objectName()) > 0 and p:isAlive() then
				room:sendCompulsoryTriggerLog(p, "nyarz_jijin", true, true)
				room:getThread():delay(300)

				p:drawCards(1)
			end
		end
	end,
	can_trigger = function(self, target)
		return target 
	end,
}

nyarz_jijinbuff = sgs.CreateTriggerSkill{
	name = "#nyarz_jijinbuff",
	events = {sgs.TargetConfirmed},
	frequency = sgs.Skill_NotFrequent,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		local use = data:toCardUse()
		if not use.card:isKindOf("TrickCard") then return false end
		if not use.from then return false end
		if not use.from:objectName() == player:objectName() then return false end
		if not use.to:contains(player) then return false end
		if player:getMark("nyarz_jijin_juguan_remove_"..use.card:objectName()) == 0 then return false end

		local log = sgs.LogMessage()
		log.type = "#WuyanGooD"
		log.from = player
		log.to:append(use.from)
		log.arg = use.card:objectName()
		log.arg2 = "nyarz_jijin"
		room:sendLog(log)
		--room:broadcastSkillInvoke("nyarz_jijin")
		
		local nullified_list = use.nullified_list
		table.insert(nullified_list, player:objectName())
		use.nullified_list = nullified_list
		data:setValue(use)
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill("nyarz_jijin")
	end,
}

nyarz_jijingive = sgs.CreateTriggerSkill{
	name = "#nyarz_jijingive",
	events = {sgs.EventPhaseEnd},
	frequency = sgs.Skill_NotFrequent,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		if player:getHandcardNum() == 0 then return false end
		local give = sgs.Sanguosha:cloneCard("jink", sgs.Card_SuitToBeDecided, -1)
		local can = false
		for _,card in sgs.qlist(player:getHandcards()) do
			if player:getMark("nyarz_jijin_juguan_remove_"..card:objectName()) > 0 then
				give:addSubcard(card)
				can = true
			end
		end
		if not can then give:deleteLater() return false end
		n = give:subcardsLength()
		local target = room:askForPlayerChosen(player, room:getOtherPlayers(player), "nyarz_jijin", "@nyarz_jijin:"..n, true, true)
		if not target then give:deleteLater() return false end
		room:broadcastSkillInvoke("nyarz_jijin")
		room:obtainCard(target, give, true)
		give:deleteLater()
		player:drawCards(n)
		player:addMark("&nyarz_jijin-Clear", n)
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill("nyarz_jijin") and target:getPhase() == sgs.Player_Play
	end,
}

nyarz_jijinmax = sgs.CreateMaxCardsSkill{
	name = "#nyarz_jijinmax",
	extra_func = function(self, target)
		 return target:getMark("&nyarz_jijin-Clear")
	end,
}

nyarz_xiahouyuan:addSkill(nyarz_jijin)
nyarz_xiahouyuan:addSkill(nyarz_jijindraw)
nyarz_xiahouyuan:addSkill(nyarz_jijinbuff)
nyarz_xiahouyuan:addSkill(nyarz_jijingive)
nyarz_xiahouyuan:addSkill(nyarz_jijinmax)
extension:insertRelatedSkills("nyarz_jijin", "#nyarz_jijindraw")
extension:insertRelatedSkills("nyarz_jijin", "#nyarz_jijinbuff")
extension:insertRelatedSkills("nyarz_jijin", "#nyarz_jijingive")
extension:insertRelatedSkills("nyarz_jijin", "#nyarz_jijinmax")

sgs.LoadTranslationTable{
	["nyarz_xiahouyuan"] = "群阴·夏侯渊",
	["&nyarz_xiahouyuan"] = "夏侯渊",
	["#nyarz_xiahouyuan"] = "耀武宣威",
	["designer:nyarz_xiahouyuan"] = "Nyarz",

	["nyarz_jijin"] = "急进",
	[":nyarz_jijin"] = "每回合限一次，你可以视为使用了一张未以此法使用过的普通锦囊牌，然后本局游戏内你不能再从手牌内使用与其相同牌名的牌。\
	出牌阶段结束时，你可以将手牌中因“急进”不可使用的牌交给一名其他角色，然后你摸X张牌，本回合手牌上限+X。（X为你给出的牌数）\
	当你成为其他角色使用锦囊牌的目标时，若你以“急进”使用过相同牌名的牌，令此牌对你无效。\
	一名角色使用锦囊牌时，若你以“急进”使用过相同牌名的牌，你摸1张牌。\
	注释：【无懈可击】的使用有一定问题，须随意点击一种牌名。",
	["@nyarz_jijin"] = "你可以将手牌中因“急进”不可使用的牌交给一名其他角色，然后你摸%src张牌，本回合手牌上限+%src。",

	["$nyarz_jijin1"] = "急进",
	["$nyarz_jijin2"] = "急进",
	["~nyarz_xiahouyuan"] = "群阴·急夏侯渊",
}