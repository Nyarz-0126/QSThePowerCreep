nyarz_xujing = sgs.General(extension, "nyarz_xujing", "shu", 3, true, false, false)

nyarz_caixia = sgs.CreateTriggerSkill{
	name = "nyarz_caixia",
	--events = {sgs.CardUsed,sgs.CardResponded, sgs.JinkEffect, sgs.NullificationEffect, sgs.CardEffected, sgs.SlashEffected},
	events = {sgs.CardUsed,sgs.CardResponded, sgs.CardEffected},
	frequency = sgs.Skill_NotFrequent,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		if (event == sgs.CardUsed or event == sgs.CardResponded) and (player:getMark("nyarz_caixia_nolimit") > 0) then
			local card
			if event == sgs.CardUsed then
				card = data:toCardUse().card
			else
				local response = data:toCardResponse()
				if response.m_isUse then
					card = response.m_card
				end
			end
			if not ((not card) or card:isKindOf("SkillCard")) then  
				room:setPlayerMark(player, "nyarz_caixia_nolimit", 0)
				room:addPlayerHistory(player, card:getClassName(), -1)
				--room:setCardFlag(card, "RemoveFromHistory")
			end
		end
		if (event == sgs.CardUsed or event == sgs.CardResponded) and player:getMark("&nyarz_caixia") > 0 then
			local card
			if event == sgs.CardUsed then
				card = data:toCardUse().card
			else
				local response = data:toCardResponse()
				card = response.m_card
			end
			if not ((not card) or card:isKindOf("SkillCard")) then  
				room:removePlayerMark(player, "&nyarz_caixia", 1)
				return false
			end
		end

		--[[if (event == sgs.JinkEffect) then
			if player:hasFlag("nyarz_caixia") then
				room:setPlayerFlag(player, "-nyarz_caixia")
				return true
			end
		elseif event == sgs.NullificationEffect then
			if player:hasFlag("nyarz_caixia") then
				room:setPlayerFlag(player, "-nyarz_caixia")
				return true
			end
		elseif event == sgs.CardEffected then  
			local effect = data:toCardEffect()
			if effect.card:hasFlag("nyarz_caixia") then
				return true
			end
		elseif event == sgs.SlashEffected then
			local effect = data:toSlashEffect()
			if effect.slash:hasFlag("nyarz_caixia") then
				return true
			end]]
		if event == sgs.CardEffected then
			local effect = data:toCardEffect()
			if effect.card:hasFlag("nyarz_caixia") then
				return true
			end
		else
			if (not player:hasSkill(self:objectName())) then return false end
			local card
			if event == sgs.CardUsed then
				card = data:toCardUse().card
			else
				local response = data:toCardResponse()
				if response.m_isUse then
					card = response.m_card
				end
			end
			if (not card) or card:isKindOf("SkillCard") then return false end
			local num = math.max(0, player:getHp())
			local _data = sgs.QVariant()
			_data:setValue(card)
			player:setTag("nyarz_caixia", _data)
			if room:askForSkillInvoke(player, self:objectName(), sgs.QVariant("draw:"..card:objectName().."::"..num)) then
				room:broadcastSkillInvoke(self:objectName())
				room:addPlayerMark(player, "&nyarz_caixia", num)
				room:addPlayerHistory(player, card:getClassName(), -1)
				room:setPlayerMark(player, "nyarz_caixia_nolimit", 1)
				if num >= 0 then
					player:drawCards(num, "nyarz_caixia")
				end

				local log = sgs.LogMessage()
				log.type = "$nyarz_caixia_invalid"
				log.from = player
				log.to:append(player)
				log.arg = self:objectName()
				log.card_str = card:toString()
				room:sendLog(log)

				if (card:isKindOf("Jink") or card:isKindOf("Nullification")) then
					--room:setPlayerFlag(player, "nyarz_caixia")
					if event == sgs.CardUsed then
						local use = data:toCardUse()
						local nullified_list = use.nullified_list
						table.insert(nullified_list, "_ALL_TARGETS")
						use.nullified_list = nullified_list
						data:setValue(use)
					end
				else
					room:setCardFlag(card, "nyarz_caixia")
				end
				if card:isKindOf("DelayedTrick") and event == sgs.CardUsed then
					--[[local use = data:toCardUse()
					local nullified_list = use.nullified_list
					table.insert(nullified_list, "_ALL_TARGETS")
					use.nullified_list = nullified_list
					data:setValue(use)]]
					if room:getCardPlace(card:getEffectiveId()) ~= sgs.Player_DiscardPile then
						local reason = sgs.CardMoveReason(sgs.CardMoveReason_S_REASON_NATURAL_ENTER, player:objectName(), self:objectName(), "")
						room:moveCardTo(card, nil, nil, sgs.Player_DiscardPile, reason)
					end
					return true
				end
				if card:isKindOf("EquipCard") and event == sgs.CardUsed then
					return true
				end
			end
		end
	end,
	can_trigger = function(self, target)
		return target ~= nil
	end,
}

nyarz_caixia_buff = sgs.CreateTargetModSkill{
	name = "#nyarz_caixia_buff",
	pattern = ".",
	residue_func = function(self, from, card)
		if from:hasSkill("nyarz_caixia") and from:getMark("nyarz_caixia_nolimit") > 0 then return 1000 end
		return 0
	end,
}

nyarz_shangyu = sgs.CreateTriggerSkill{
	name = "nyarz_shangyu",
	events = {sgs.CardsMoveOneTime},
	frequency = sgs.Skill_NotFrequent,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		if room:getTag("FirstRound"):toBool() then return false end
		local move = data:toMoveOneTime()
		if move.to and move.to_place == sgs.Player_PlaceHand then
			local target = room:findPlayerByObjectName(move.to:objectName())
			if target:getMark("nyarz_shangyu-Clear") == player:getMaxHp() then
				return
			end

			local _data = sgs.QVariant()
			_data:setValue(target)
			if move.card_ids:length() == 1 then
				local id = move.card_ids:at(0)
				if room:getCardPlace(id) == sgs.Player_PlaceHand
				and room:getCardOwner(id):objectName() == target:objectName() then
					player:setTag("nyarz_shangyu", _data)
					local to = room:askForPlayerChosen(player, room:getOtherPlayers(target), self:objectName(), "@nyarz_shangyu:"..target:getGeneralName(), true, true)
					if to then
						room:addPlayerMark(player, "lock_nyarz_shangyu")
						room:addPlayerMark(target, "nyarz_shangyu-Clear")
						room:broadcastSkillInvoke(self:objectName())
						room:giveCard(player, to, sgs.Sanguosha:getCard(id), self:objectName())
						room:setPlayerMark(player, "lock_nyarz_shangyu", 0)
					end
				end
			elseif move.card_ids:length() >= 2 and target:isAlive() then
				player:setTag("nyarz_shangyu", _data)
				if room:askForSkillInvoke(player, self:objectName(), sgs.QVariant("draw:"..target:getGeneralName())) then
					room:addPlayerMark(player, "lock_nyarz_shangyu")
					room:addPlayerMark(target, "nyarz_shangyu-Clear")
					room:broadcastSkillInvoke(self:objectName())
					room:drawCards(target, 1, self:objectName())
					room:setPlayerMark(player, "lock_nyarz_shangyu", 0)
				end
			end
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName()) and target:getMark("lock_nyarz_shangyu") == 0
	end,
}

nyarz_xujing:addSkill(nyarz_caixia)
nyarz_xujing:addSkill(nyarz_caixia_buff)
nyarz_xujing:addSkill(nyarz_shangyu)
extension:insertRelatedSkills("nyarz_caixia", "#nyarz_caixia_buff")

sgs.LoadTranslationTable{
	["nyarz_xujing"] = "群阴·许靖",
	["&nyarz_xujing"] = "许靖",
	["#nyarz_xujing"] = "丹枫盈曈",
	["designer:nyarz_xujing"] = "Nyarz",

	["nyarz_caixia"] = "才瑕",
	[":nyarz_caixia"] = "你使用牌时，可令此牌无效，此牌及你使用的下一张牌不计入次数，然后你摸体力值张牌。你不能再发动此技能直到你使用或打出了等量张牌。",
	["nyarz_caixia:draw"] = "你可以发动“才瑕”令【%src】无效并摸 %arg 张牌",
	[":&nyarz_caixia"] = "还需使用或打出 %src 张牌",
	["$nyarz_caixia_invalid"] = "%to 使用的 %card 被 %from 的 “%arg” 无效",
	["nyarz_shangyu"] = "赏誉",
	[":nyarz_shangyu"] = "<font color=#800><b>锁环技，</b></font>每回合每名角色限X次，一名角色获得牌后，若：①仅有一张，你可以令其将此牌交给你选择的另一名角色；②至少两张，你可以令其摸一张牌。（X为其体力上限）",
	["nyarz_shangyu:draw"] = "你可以令 %src 摸一张牌",
	["@nyarz_shangyu"] = "你可以令 %src 将获得的牌交给另一名角色",

	["$nyarz_caixia1"] = "四时钟灵，金秋独贵，品丹桂而闻雨露秋风。",
	["$nyarz_caixia2"] = "晚木潇潇，雁归衡阳，一叶落而天下知秋。",
	["$nyarz_shangyu1"] = "君子撷翠屏，盈锦绣大道，颂万世太平。",
	["$nyarz_shangyu2"] = "野陌有丹桂，沐金秋银露，梦白鹿青崖。",
	["~nyarz_xujing"] = "蜀中离客撷银杏，寄君中原一枝秋。",
}
-- AI
--赏誉

sgs.ai_skill_invoke.nyarz_shangyu = function(self, data)
    local target = self.player:getTag("nyarz_shangyu"):toPlayer()
    return target and self:isFriend(target)
end

sgs.ai_skill_playerchosen.nyarz_shangyu = function(self, targets)
    local target = self.player:getTag("nyarz_shangyu"):toPlayer()
    if (not target) or (not self:isEnemy(target)) then return nil end
    local tos = sgs.QList2Table(self.room:getOtherPlayers(target))
    self:sort(tos, "defense")
    for _,to in ipairs(tos) do
        if self:isFriend(to) then return to end
    end
    return nil
end

sgs.ai_playerchosen_intention.nyarz_shangyu = function(self, from, to)
    local target = self.player:getTag("nyarz_shangyu"):toPlayer()
    sgs.updateIntention(from, target, 40)
    sgs.updateIntention(from, to, -40)
end
--才瑕

sgs.ai_skill_invoke.nyarz_caixia = function(self, data)
    local card = self.player:getTag("nyarz_caixia"):toCard()
    if (not card) then return false end
    if self.player:getHp() <= 1 then return nil end
    if card:isKindOf("Peach") or card:isKindOf("Analeptic")
    or card:isKindOf("Nullification") or card:isKindOf("Jink") then return false end
    return true
end