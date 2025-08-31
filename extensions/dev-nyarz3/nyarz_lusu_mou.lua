nyarz_lusu_mou = sgs.General(extension, "nyarz_lusu_mou", "wu", 3, true, false, false)

nyarz_mingshi_mouVS = sgs.CreateViewAsSkill{
	name = "nyarz_mingshi_mou",
	n = 3,
	response_pattern = "@@nyarz_mingshi_mou",
	view_filter = function(self, selected, to_select)
		return #selected < 3
	end,
	view_as = function(self, cards)
		if #cards == 3 then
			local card = nyarz_mingshi_mouCard:clone()
			for _,cc in ipairs(cards) do
				card:addSubcard(cc)
			end
			return card
		end
	end,
	enabled_at_play = function(self, player)
		return false
	end
}

nyarz_mingshi_mouCard = sgs.CreateSkillCard{
	name = "nyarz_mingshi_mou",
	will_throw = false,
	mute = true,
	filter = function(self, targets, to_select)
		return #targets < 1 and to_select:objectName() ~= sgs.Self:objectName()
	end,
	on_effect = function(self, effect)
		local room = effect.from:getRoom()
		room:showCard(effect.from, self:getSubcards())

		room:fillAG(self:getSubcards(),effect.to)
		local get = room:askForAG(effect.to, self:getSubcards(), false, self:objectName())
		room:clearAG(effect.to)
		room:giveCard(effect.from, effect.to, sgs.Sanguosha:getCard(get), self:objectName(), false)
	end
}

nyarz_mingshi_mou = sgs.CreateTriggerSkill{
	name = "nyarz_mingshi_mou",
	events = {sgs.CardsMoveOneTime,sgs.EventPhaseEnd},
	frequency = sgs.Skill_NotFrequent,
	view_as_skill = nyarz_mingshi_mouVS,
	priority = 1,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		if room:getTag("FirstRound"):toBool() then return false end
		if event == sgs.EventPhaseEnd then
			for _,p in sgs.qlist(room:getAlivePlayers()) do
				room:setPlayerMark(p, "nyarz_mingshi_mou", 0)
			end
		end
		-- TODO: use change int phase
		if event == sgs.CardsMoveOneTime then
			if player:hasSkill(self:objectName()) and player:getMark("nyarz_mingshi_mou")==0 then
				local move = data:toMoveOneTime()
				if move.to and move.to:objectName() == player:objectName() and move.to_place == sgs.Player_PlaceHand 
					and move.card_ids:length()>1 and room:askForSkillInvoke(player, self:objectName(), sgs.QVariant("draw")) then
					room:broadcastSkillInvoke(self:objectName(), player)
					room:addPlayerMark(player, "nyarz_mingshi_mou", 1)
					player:drawCards(2, self:objectName())
					if player:getCardCount() < 3 then
						room:askForUseCard(player, "@@nyarz_mingshi_mou", "@nyarz_mingshi_mou")
					end
				end
			end
		end
	end,
	can_trigger = function(self, target)
		return target ~= nil
	end,
}

nyarz_mengmou_mou = sgs.CreateTriggerSkill{
	name = "nyarz_mengmou_mou",
	events = {sgs.CardsMoveOneTime, sgs.Damage, sgs.CardFinished},
	frequency = sgs.Skill_NotFrequent,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		if room:getTag("FirstRound"):toBool() then return false end
		if event == sgs.CardsMoveOneTime then
			if not player:hasSkill(self:objectName()) then return false end
			if player:isDead() then return false end

			local move = data:toMoveOneTime()
			if move.to_place ~= sgs.Player_PlaceHand then return false end
			if not (move.from_places:contains(sgs.Player_PlaceHand) or move.from_places:contains(sgs.Player_PlaceEquip)) then return false end

			local target
			if move.from and move.from:objectName() == player:objectName()
			and move.to and move.to:objectName() ~= player:objectName() then 
				target = room:findPlayerByObjectName(move.to:objectName())
			end
			if move.from and move.from:objectName() ~= player:objectName()
			and move.to and move.to:objectName() == player:objectName() then 
				target = room:findPlayerByObjectName(move.from:objectName())
			end
			if (not target) or (target:isDead()) then return false end
	
			local _data = sgs.QVariant()
			_data:setValue(target)
	
			local prompt = string.format("to:%s:", target:getGeneralName())
			if not room:askForSkillInvoke(player, self:objectName(), sgs.QVariant(prompt)) then return false end
			room:broadcastSkillInvoke(self:objectName())
			player:drawCards(2, self:objectName())
	
			if player:isAlive() and target:isAlive() and target:getMark("nyarz_mengmou_mou_use-Clear") == 0 then
				local choices = string.format("recover=%s+lose=%s", target:getGeneralName(), target:getGeneralName())
				local choice = room:askForChoice(player, self:objectName(), choices, _data)

				if string.find(choice, "recover") then
					local log = sgs.LogMessage()
					log.type = "$nyarz_mengmou_mou_chosen"
					log.from = player
					log.arg = "nyarz_mengmou_mou_recover_log"
					room:sendLog(log)

					local card = room:askForUseCard(target, "Slash", "nyarz_mengmou_mou_recover", -1,
					sgs.Card_MethodUse, false, player, nil, "nyarz_mengmou_mou_recover")
				else
					local log = sgs.LogMessage()
					log.type = "$nyarz_mengmou_mou_chosen"
					log.from = player
					log.arg = "nyarz_mengmou_mou_lose_log"
					room:sendLog(log)

					local card = room:askForUseCard(target, "Slash", "nyarz_mengmou_mou_lose", -1,
					sgs.Card_MethodUse, false, player, nil, "nyarz_mengmou_mou_lose")

					if target:isAlive() and (not card) then
						room:loseHp(target, 1)
					end
				end
			end
		end
		if event == sgs.Damage then
			local damage = data:toDamage()
			if damage.card and (damage.card:hasFlag("nyarz_mengmou_mou_lose") 
			or damage.card:hasFlag("nyarz_mengmou_mou_recover")) then
				room:setCardFlag(damage.card, "nyarz_mengmou_mou_damage")
			end
		elseif event == sgs.CardFinished then
			local use = data:toCardUse()
			if use.card:hasFlag("nyarz_mengmou_mou_recover") and use.card:hasFlag("nyarz_mengmou_mou_damage")
			and use.from:isAlive() and use.from:isWounded() then
				room:recover(use.from, sgs.RecoverStruct(self:objectName(), use.from, 1))
				room:setPlayerMark(use.from, "nyarz_mengmou_mou_use-Clear", 1)
			end
			if use.card:hasFlag("nyarz_mengmou_mou_lose") and (not use.card:hasFlag("nyarz_mengmou_mou_damage"))
			and use.from:isAlive() then
				room:loseHp(use.from, 1)
				room:setPlayerMark(use.from, "nyarz_mengmou_mou_use-Clear", 1)
			end
		end
	end,
	can_trigger = function(self, target)
		return target ~= nil
	end,
}

nyarz_lusu_mou:addSkill(nyarz_mingshi_mou)
nyarz_lusu_mou:addSkill(nyarz_mingshi_mouVS)
nyarz_lusu_mou:addSkill(nyarz_mengmou_mou)

sgs.LoadTranslationTable{
	["nyarz_lusu_mou"] = "群阴·谋鲁肃",
	["&nyarz_lusu_mou"] = "谋鲁肃",
	["#nyarz_lusu_mou"] = "鸿谋翼远",
	["designer:nyarz_lusu_mou"] = "Nyarz",

	["nyarz_mingshi_mou"] = "明势",
	[":nyarz_mingshi_mou"] = "每阶段限一次，你一次性获得至少两张牌后，可以摸两张牌，然后展示三张牌并令一名其他角色获得其中一张。",
	["nyarz_mingshi_mou:draw"] = "你可以发动“明势”摸两张牌",
	["@nyarz_mingshi_mou"] = "请展示三张牌并选择一名其他角色",
	["nyarz_mengmou_mou"] = "盟谋",
	[":nyarz_mengmou_mou"] = "当你获得其他角色的手牌，或其他角色获得你的手牌后，你可以摸两张牌，然后选择一项令其执行：\
	①使用一张【杀】，若造成伤害则其回复一点体力；\
	②使用一张【杀】，若未造成伤害则其失去一点体力。",
	[":nyarz_mengmou_mou"] = "当你获得其他角色的手牌，或其他角色获得你的手牌后，你可以摸两张牌，令其使用一张【杀】，并选择一项效果：\
	①若造成伤害，其回复一点体力，本回合内不能成为此技能目标；\
	②若未造成伤害，其失去一点体力，本回合内不能成为此技能目标。",
	-- 死循环: 盟谋 遗计
	["nyarz_mengmou_mou:to"] = "你可以发动 “盟谋”摸两张牌并令 %src 使用【杀】",
	["nyarz_mengmou_mou:recover"] = "令 %src 使用一张【杀】，若造成伤害则其回复一点体力",
	["nyarz_mengmou_mou:lose"] = "令 %src 使用一张【杀】，若未造成伤害则其失去一点体力",
	["nyarz_mengmou_mou_recover"] = "请使用【杀】，若造成伤害你将回复一点体力",
	["nyarz_mengmou_mou_lose"] = "请使用【杀】，若未造成伤害你将失去一点体力",
	["$nyarz_mengmou_mou_chosen"] = "%from 选择了 %arg",
	["nyarz_mengmou_mou_recover_log"] = "使用一张【杀】，若造成伤害则其回复一点体力",
	["nyarz_mengmou_mou_lose_log"] = "使用一张【杀】，若未造成伤害则其失去一点体力",

	["$nyarz_mingshi_mou1"] = "联刘以抗曹，此可行之大势。",
	["$nyarz_mingshi_mou2"] = "强敌在北，唯协力可御之。",
	["$nyarz_mengmou_mou1"] = "合左抑右，定两家之盟。",
	["$nyarz_mengmou_mou2"] = "求同存异，邀英雄问鼎。",
	["~nyarz_lusu_mou"] = "虎可为之用，亦可为之伤。",
}
-- AI
--明势
sgs.ai_skill_invoke.nyarz_mingshi_mou = true

sgs.ai_skill_use["@@nyarz_mingshi_mou"] = function(self, prompt)
    local cards = sgs.QList2Table(self.player:getCards("he"))
    if #self.friends_noself == 0 then
        self:sortByKeepValue(cards)
        local show = {}
        for i = 1, 3, 1 do
            table.insert(show, cards[i]:getEffectiveId())
        end
        local targets = sgs.QList2Table(self.room:getOtherPlayers(self.player))
        self:sort(targets, "defense")
        return string.format("#nyarz_mingshi_mou:%s:->%s", table.concat(show, "+"), targets[1]:objectName())
    else
        self:sortByKeepValue(cards, true)
        local show = {}
        for i = 1, 3, 1 do
            table.insert(show, cards[i]:getEffectiveId())
        end
        self:sort(self.friends_noself, "defense")
        return string.format("#nyarz_mingshi_mou:%s:->%s", table.concat(show, "+"), self.friends_noself[1]:objectName())
    end
end

--盟谋

sgs.ai_skill_invoke.nyarz_mengmou_mou = true

sgs.ai_skill_choice["nyarz_mengmou_mou"] = function(self, choices, data)
    local target = data:toPlayer()
    if self:isFriend(target) then
        return string.format("recover=%s", target:getGeneralName())
    else
        return string.format("lose=%s", target:getGeneralName())
    end
end