-- 曹婴
nyarz_caoying = sgs.General(extension, "nyarz_caoying", "wei", 4, false, false, false)

nyarz_fujian = sgs.CreateTriggerSkill{
	name = "nyarz_fujian",
	events = {sgs.CardsMoveOneTime},
	frequency = sgs.Skill_Compulsory,
	on_trigger = function(self, event, player, data, room)
		if room:getTag("FirstRound"):toBool() then return false end
		local move = data:toMoveOneTime()
		if move.to and move.to:objectName() ~= player:objectName()
		and move.to_place == sgs.Player_PlaceHand then
			local target = room:findPlayerByObjectName(move.to:objectName())
			if target:getPhase() ~= sgs.Player_Draw then
				room:sendCompulsoryTriggerLog(player, self:objectName(), true, true)
				--room:showCard(target, move.card_ids, player)

				local log = sgs.LogMessage()
				log.type = "$nyarz_lingren_view"
				log.from = player
				log.to:append(target)
				log.card_str = table.concat(sgs.QList2Table(move.card_ids), "+")
				room:sendLog(log, player)

				room:fillAG(move.card_ids, player)
				room:askForAG(player, sgs.IntList(), true, self:objectName(), "@nyarz_fujian:"..target:getGeneralName())
				room:clearAG(player)
				local draw = false
				for _,id in sgs.qlist(move.card_ids) do
					local card = sgs.Sanguosha:getCard(id)
					if player:getMark("nyarz_fujian_"..card:getTypeId().."-Clear") == 0 then
						room:setPlayerMark(player, "nyarz_fujian_"..card:getTypeId().."-Clear", 1)
						draw = true
					end
				end
				if draw then
					room:drawCards(player, 1, self:objectName())
				end
			end
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName())
	end,
}

nyarz_lingren = sgs.CreateTriggerSkill{
	name = "nyarz_lingren",
	events = {sgs.TargetConfirmed, sgs.CardFinished, sgs.DamageCaused},
	frequency = sgs.Skill_NotFrequent,
	on_trigger = function(self, event, player, data, room)
		if event == sgs.TargetConfirmed then
			local use = data:toCardUse()
			if (use.card:isKindOf("BasicCard") or use.card:isNDTrick())
			and use.card:isDamageCard() and (use.from:objectName() == player:objectName())
			and player:getMark("nyarz_lingren-Clear") < 2 then
				local target = room:askForPlayerChosen(player, use.to, self:objectName(), "@nyarz_lingren:"..use.card:objectName(), true, true)
				if target then
					room:addPlayerMark(player, "nyarz_lingren-Clear", 1)
					room:broadcastSkillInvoke(self:objectName())

					local first = player:getHandcardNum() >= target:getHandcardNum() 
					local second = player:getHp() >= target:getHp()
					if first then room:drawCards(player, 2, self:objectName()) end
					if second then room:setCardFlag(use.card, "nyarz_lingren+"..target:objectName()) end
					if first == second then
						local log = sgs.LogMessage()
						log.type = "$nyarz_lingren_no_respond"
						log.from = target
						log.card_str = use.card:toString()
						room:sendLog(log)
						room:setCardFlag(use.card, "nyarz_lingren")

						local no_respond_list = use.no_respond_list
						table.insert(no_respond_list, target:objectName())
						use.no_respond_list = no_respond_list
						data:setValue(use)
					end
				end
			end
		end
		if event == sgs.DamageCaused then
			local damage = data:toDamage()
			if damage.card and damage.card:hasFlag("nyarz_lingren+"..damage.to:objectName()) then
				room:sendLog(CreateDamageLog(damage, 1, self:objectName(), true))
				damage.damage = damage.damage + 1
				data:setValue(damage)
			end
		elseif event == sgs.CardFinished then
			local use = data:toCardUse()
			if use.card and use.card:hasFlag("nyarz_lingren")
			and room:getCardPlace(use.card:getEffectiveId()) == sgs.Player_DiscardPile then
				room:obtainCard(player, use.card, true)
			end
		end

	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName())
	end,
}

nyarz_caoying:addSkill(nyarz_fujian)
nyarz_caoying:addSkill(nyarz_lingren)

sgs.LoadTranslationTable{
	["nyarz_caoying"] = "群阴·曹婴",
	["&nyarz_caoying"] = "曹婴",
	["#nyarz_caoying"] = "长夜临曦",
	["designer:nyarz_caoying"] = "Nyarz",

	["nyarz_fujian"] = "伏间",
	[":nyarz_fujian"] = "锁定技，一名其他角色于其摸牌阶段外获得牌时，你观看这些牌。若其中包含你本回合未观看过的类型的牌，你摸一张牌。",
	["@nyarz_fujian"] = "以上为 %src 获得的牌",
	["nyarz_lingren"] = "凌人",
	[":nyarz_lingren"] = "每回合限两次，在你使用伤害类牌指定目标后，你可以选择其中一名目标角色，若你的：①手牌数不小于该角色：你摸两张牌；②体力值不小于该角色：令此牌对其造成的伤害+1。若均满足或均不满足，令目标无法响应此牌且此牌结算后你从弃牌堆获得之。",
	["@nyarz_lingren"] = "你可以对此【%src】的其中一名目标角色发动“凌人”",
	["$nyarz_lingren_no_respond"] = "%from 不能响应 %card",
	["$nyarz_lingren_view"] = "%from 观看了 %to 获得的 %card",

	["$nyarz_fujian1"] = "紫电耀魍魉之遁形，青霜斩魑魅之神魄。",
	["$nyarz_fujian2"] = "纵汝亡命天涯海角，吾亦逐之负首而还。",
	["$nyarz_lingren1"] = "秉凌人之盛气，试青锋于万里！",
	["$nyarz_lingren2"] = "斩宵小于沙场，绝仇雠于疆野！",
	["~nyarz_caoying"] = "袍泽捐躯在野，此仇怎可归冢？",
}
-- AI
--凌人

sgs.ai_skill_playerchosen.nyarz_lingren = function(self, targets)
    local all = sgs.QList2Table(targets)
    self:sort(all, "defense")
    for _, to in ipairs(all) do
        if not self:isFriend(to) then
        	return to
        end
    end
    return nil
end
