-- 柏灵筠
nyarz_bailingyun = sgs.General(extension, "nyarz_bailingyun", "wei", 3, false, false, false)

nyarz_linghuiVS = sgs.CreateViewAsSkill{
	name = "nyarz_linghui",
	response_pattern = "@@nyarz_linghui",
	expand_pile = "#nyarz_linghui",
	n = 99,
	view_filter = function(self, selected, to_select)
		return #selected < 1
		and sgs.Self:getPile("#nyarz_linghui"):contains(to_select:getEffectiveId())
		and to_select:isAvailable(sgs.Self)
	end,
	view_as = function(self, cards)
		if #cards == 1 then
			local cc = nyarz_linghuiCard:clone()
			cc:addSubcard(cards[1])
			return cc
		end
	end,
	enabled_at_play = function(self, player)
		return false
	end
}

nyarz_linghuiCard = sgs.CreateSkillCard{
	name = "nyarz_linghui",
	will_throw = false,
	handling_method = sgs.Card_MethodNone,
	filter = function(self, targets, to_select,player)
		local card_id = self:getSubcards():at(0)
		local card = sgs.Sanguosha:getCard(card_id)

		if card and card:targetFixed() then
			return false
		end
		local qtargets = sgs.PlayerList()
		for _, p in ipairs(targets) do
			qtargets:append(p)
		end
		return card and card:targetFilter(qtargets, to_select, player)
	end,
	feasible = function(self, targets,player)
		local card_id = self:getSubcards():at(0)
		local card = sgs.Sanguosha:getCard(card_id)

		local qtargets = sgs.PlayerList()
		for _, p in ipairs(targets) do
			qtargets:append(p)
		end
		if card and card:canRecast() and #targets == 0 and (not card:isKindOf("EquipCard")) then
			return false
		end
		return card and card:targetsFeasible(qtargets, player)
	end,
	about_to_use = function(self,room,use)
		local player = use.from
		player:removeTag("nyarz_linghui")
		local tos = {}
		for _,to in sgs.qlist(use.to) do
			table.insert(tos, to:objectName())
		end
		player:setTag("nyarz_linghui", sgs.QVariant(table.concat(tos, "+")))
	end,
}

nyarz_linghui = sgs.CreateTriggerSkill{
	name = "nyarz_linghui",
	events = {sgs.EventPhaseStart},
	frequency = sgs.Skill_NotFrequent,
	view_as_skill = nyarz_linghuiVS,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		local sp = sgs.SPlayerList()
		if player:getMark("nyarz_linghui_dying-Clear") > 0 then
			sp = room:findPlayersBySkillName(self:objectName())
		elseif player:hasSkill("nyarz_linghui") then
			sp:append(player)
		end

		for _,p in sgs.qlist(sp) do
			if p:isDead() then continue end

			local card_ids = room:getNCards(3)
			room:returnToTopDrawPile(card_ids)
			room:notifyMoveToPile(p, card_ids, "nyarz_linghui", sgs.Player_DrawPile, true)
			local card = room:askForUseCard(p, "@@nyarz_linghui", "@nyarz_linghui")
			room:notifyMoveToPile(p, card_ids, "nyarz_linghui", sgs.Player_DrawPile, false)

			if card then
				local useid = card:getSubcards():at(0)
				card_ids:removeOne(useid)
				local usecard = sgs.Sanguosha:getCard(useid)
				local targets = sgs.SPlayerList()
				local tos = p:getTag("nyarz_linghui"):toString():split("+")
				for _,to in ipairs(tos) do
					local target = room:findPlayerByObjectName(to)
					if target then targets:append(target) end
				end

				room:notifySkillInvoked(p, self:objectName())
				room:broadcastSkillInvoke(self:objectName())
				room:useCard(sgs.CardUseStruct(usecard, p, targets))
			end

			if p:isAlive() then
				local give = sgs.Sanguosha:cloneCard("jink", sgs.Card_SuitToBeDecided, 0)
				for _,id in sgs.qlist(card_ids) do
					if room:getCardPlace(id) == sgs.Player_DrawPile then
						give:addSubcard(id)
					end
				end
				give:deleteLater()
				room:obtainCard(p, give, self:objectName(), false)
			end
		end 
	end,
	can_trigger = function(self, target)
		return target and target:getPhase() == sgs.Player_Finish
	end,
}

nyarz_linghui_dying = sgs.CreateTriggerSkill{
	name = "#nyarz_linghui_dying",
	events = {sgs.EnterDying},
	frequency = sgs.Skill_NotFrequent,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		for _,p in sgs.qlist(room:getAlivePlayers()) do
			room:setPlayerMark(p, "nyarz_linghui_dying-Clear", 1)
		end
	end,
	can_trigger = function(self, target)
		return target ~= nil
	end,
}

nyarz_xiace = sgs.CreateTriggerSkill{
	name = "nyarz_xiace",
	events = {sgs.Damage, sgs.Damaged},
	frequency = sgs.Skill_Compulsory,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		if event == sgs.Damage then
			if player:isWounded()
			and room:askForDiscard(player, self:objectName(), 1, 1, true, true, "@nyarz_xiace-discard", ".", "nyarz_xiace") then
				room:recover(player, sgs.RecoverStruct(self:objectName(), player, 1))
				return false
			end
		end
		if event == sgs.Damaged then
			local targets = room:getOtherPlayers(player)
			local target = room:askForPlayerChosen(player, targets, self:objectName(), "@nyarz_xiace-failure", true, true)
			if target then
				room:broadcastSkillInvoke(self:objectName())
				room:addPlayerMark(target, "&nyarz_xiace", 1)
				if target:getMark("&nyarz_xiace") == 1 then
					for _,sk in sgs.list(target:getSkillList()) do
						if sk:isAttachedLordSkill() then continue end
						if sk:getFrequency() == sgs.Skill_Compulsory then continue end
						room:addPlayerMark(target,"Qingcheng"..sk:objectName())
					end
				end
			end
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName()) and target:isAlive()
	end,
}

nyarz_xiace_clear = sgs.CreateTriggerSkill{
	name = "#nyarz_xiace_clear",
	events = {sgs.EventPhaseStart},
	frequency = sgs.Skill_Compulsory,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		for _,target in sgs.qlist(room:getAlivePlayers()) do
			if target:getMark("&nyarz_xiace") > 0 then
				room:removePlayerMark(target, "&nyarz_xiace", 1)
			end
			if target:getMark("&nyarz_xiace") == 0 then
				for _,sk in sgs.list(target:getSkillList()) do
					if sk:isAttachedLordSkill() then continue end
					if sk:getFrequency() == sgs.Skill_Compulsory then continue end
					room:removePlayerMark(target,"Qingcheng"..sk:objectName())
				end
			end
		end
	end,
	can_trigger = function(self, target)
		return target and target:getPhase() == sgs.Player_NotActive
	end,
}

nyarz_yuxin = sgs.CreateTriggerSkill{
	name = "nyarz_yuxin",
	events = {sgs.EnterDying},
	frequency = sgs.Skill_Limited,
	limit_mark = "@nyarz_yuxin_mark",
	on_trigger = function(self, event, player, data, room)
		if player:isDead() then return false end
		for _,p in sgs.qlist(room:findPlayersBySkillName(self:objectName())) do
			if p:getMark("@nyarz_yuxin_mark") > 0 and player:getHp() < 1 then
				local to = p:getHp()
				if player:objectName() == p:objectName() then
					to = p:getMaxHp()
				end

				local prompt = string.format("dying:%s::%s:", player:getGeneralName(), to)
				p:setTag("nyarz_yuxin", ToData(player))
				if room:askForSkillInvoke(p, self:objectName(), sgs.QVariant(prompt)) then
					room:broadcastSkillInvoke(self:objectName())
					room:setPlayerMark(p, "@nyarz_yuxin_mark", 0)
					room:doSuperLightbox(p:getGeneralName(), self:objectName())
					room:recover(player, sgs.RecoverStruct(self:objectName(), p, to - player:getHp()))
					p:removeTag("nyarz_yuxin")
					break
				end
			end
		end
	end,
	can_trigger = function(self, target)
		return target ~= nil
	end,
}

nyarz_bailingyun:addSkill(nyarz_linghui)
nyarz_bailingyun:addSkill(nyarz_linghuiVS)
nyarz_bailingyun:addSkill(nyarz_linghui_dying)
nyarz_bailingyun:addSkill(nyarz_xiace)
nyarz_bailingyun:addSkill(nyarz_xiace_clear)
nyarz_bailingyun:addSkill(nyarz_yuxin)
extension:insertRelatedSkills("nyarz_linghui", "#nyarz_linghui_dying")
extension:insertRelatedSkills("nyarz_xiace", "#nyarz_xiace_clear")


sgs.LoadTranslationTable{
	["nyarz_bailingyun"] = "柏灵筠",
	["&nyarz_bailingyun"] = "柏灵筠",
	["#nyarz_bailingyun"] = "在水一方",
	["designer:nyarz_bailingyun"] = "官方",
	["cv:nyarz_bailingyun"] = "官方",
	["illustrator:nyarz_bailingyun"] = "君桓文化",

	["nyarz_linghui"] = "灵慧",
	[":nyarz_linghui"] = "<font color=#008000><b>每个结束阶段，</b></font>若本回合有角色进入过濒死状态（你的回合无此条件），你可以观看的牌堆顶的三张牌：你可以使用其中一张牌，并获得剩余的牌。",
	["#nyarz_linghui"] = "灵慧",
	["@nyarz_linghui"] = "你可以使用其中一张牌并获得剩余的牌",
	["nyarz_xiace"] = "黠策",
	[":nyarz_xiace"] = "锁定技，当你受到伤害后，你可令一名其他角色的所有非锁定技失效一个回合；当你造成伤害后，你可以弃置一张牌并回复1点体力。",
	["@nyarz_xiace-failure"] = "你可以令一名其他角色一个回合内所有非锁定技失效",
	["@nyarz_xiace-discard"] = "你可以弃置一张牌并恢复1点体力",
	[":&nyarz_xiace"] = "非锁定技失效直到回合结束",
	["nyarz_yuxin"] = "御心",
	[":nyarz_yuxin"] = "限定技，当一名角色进入濒死状态时，你可以令其将体力值回复至体力体力上限 与你相同（若为你则改为回满体力）。",
	["nyarz_yuxin:dying"] = "你可以发动“御心”令 %src 回复至 %arg 点体力",

	["$nyarz_linghui1"] = "人心翻动，犹如波澜，不惊者寥寥尔。",
	["$nyarz_linghui2"] = "知我者谓我心忧，所忧者君尔。",
	["$nyarz_xiace1"] = "求死易，求生难，欲生则畏死。",
	["$nyarz_xiace2"] = "我本局中子，上接青云，下怀江河。",
	["$nyarz_yuxin1"] = "妾御春风细雨，可保君无虞。",
	["$nyarz_yuxin2"] = "纵天地将合，悦君之心不移。",
	["~nyarz_bailingyun"] = "与君度半生，何其幸哉。",
}
-- AI
--灵慧

sgs.ai_skill_use["@@nyarz_linghui"] = function(self, prompt)
    local cards = {}
    local num = 3
    for _,id in sgs.qlist(self.room:getDrawPile()) do
        local card = sgs.Sanguosha:getCard(id)
        table.insert(cards, card)
        num = num - 1
        if num <= 0 then break end
    end
    self:sortByUseValue(cards)
    for _,card in ipairs(cards) do
        local use = {isDummy=true,to=sgs.SPlayerList()}
        self:useCardByClassName(card, use)
        if use.card then
            local tos = {}
            for _,to in sgs.qlist(use.to) do
                table.insert(tos, to:objectName())
            end
            return string.format("#nyarz_linghui:%s:->%s", card:getEffectiveId(), table.concat(tos, "+"))
        end
    end
    return "."
end

--黠策

sgs.ai_skill_discard.nyarz_xiace = function(self, max, min)
    if self.player:isNude() then return {} end
    if (not self.player:isWounded()) then return {} end
    local cards = sgs.QList2Table(self.player:getCards("he"))
    self:sortByKeepValue(cards)
    if #cards > 0 then return {cards[1]:getEffectiveId()} end
    return {}
end

sgs.ai_skill_playerchosen.nyarz_xiace = function(self, targets)
    local now = self.room:getCurrent()
    if now and self:isEnemy(now) then return now end
    if #self.enemies <= 0 then return nil end
    self:sort(self.enemies, "defense")
    return self.enemies[1]
end

sgs.ai_playerchosen_intention.nyarz_xiace = function(self, from, to)
    sgs.updateIntention(from, to, 80)
end

--御心

sgs.ai_skill_invoke.nyarz_yuxin = function(self, data)
    local target = self.player:getTag("nyarz_yuxin"):toPlayer()
    if target and self:isFriend(target) then
    	return self:getCardsNum("Peach") + target:getHp() < 1 or self.player:hasFlag("Global_PreventPeach")
    end
    return false
end