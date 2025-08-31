nyarz_luxun = sgs.General(extension, "nyarz_luxun", "wu", 3, true, false, false)

nyarz_lianying = sgs.CreateTriggerSkill{
	name = "nyarz_lianying",
	events = {sgs.CardsMoveOneTime, sgs.Damaged},
	frequency = sgs.Skill_Frequent,
	on_trigger = function(self, event, player, data, room)
		if event == sgs.CardsMoveOneTime then
			if room:getTag("FirstRound"):toBool() then return false end
			local move = data:toMoveOneTime()
			if move.from and move.from:objectName() == player:objectName()
			and move.from_places:contains(sgs.Player_PlaceHand) then
				if player:getHandcardNum() == 0 then
					if room:askForSkillInvoke(player, self:objectName(), sgs.QVariant("draw")) then
						room:broadcastSkillInvoke(self:objectName())
						room:addPlayerMark(player, "&nyarz_lianying", 1)
						room:drawCards(player, player:getMaxCards(), self:objectName())
					end
				end
			end
		elseif event == sgs.Damaged then
			room:setPlayerMark(player, "&nyarz_lianying", 0)
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName()) and target:isAlive()
	end,
}

nyarz_lianying_buff = sgs.CreateMaxCardsSkill{
	name = "#nyarz_lianying_buff",
	extra_func = function(self, target)
		return target:getMark("&nyarz_lianying")
	end,
}

nyarz_duoshiVS = sgs.CreateViewAsSkill{
	name = "nyarz_duoshi",
	n = 2,
	response_pattern = "@@nyarz_duoshi",
	view_filter = function(self, selected, to_select)
		return #selected < 2 and sgs.Self:getHandcards():contains(to_select)
	end,
	view_as = function(self, cards)
		if #cards == 0 then return nil end
		local card = nyarz_duoshiCard:clone()
		for _,c in ipairs(cards) do
			card:addSubcard(c)
		end
		return card
	end,
	enabled_at_play = function(self, player)
		return false
	end,
}
nyarz_duoshiCard = sgs.CreateSkillCard{
	name = "nyarz_duoshi",
	will_throw = false,
	filter = function(self, selected, to_select)
		return #selected < 1 and to_select:objectName() ~= sgs.Self:objectName()
	end,
	feasible = function(self, targets, player)
		return #targets <= 1
	end,
	on_use = function(self, room, source, targets)
		local room = source:getRoom()
		if #targets > 0 then
			room:giveCard(source, targets[1], self, self:objectName(), false)
		else
			source:addToPile(self:objectName(), self:getSubcards())
		end
	end
}

nyarz_duoshi_useVS = sgs.CreateViewAsSkill{
	name = "nyarz_duoshi_use",
	n = 1,
	expand_pile = "nyarz_duoshi",
	response_pattern = "@@nyarz_duoshi_use",
	view_filter = function(self, selected, to_select)
		return sgs.Self:getPile("nyarz_duoshi"):contains(to_select:getEffectiveId())
		and to_select:isAvailable(sgs.Self)
	end,
	view_as = function(self, cards)
		if #cards == 1 then
			return cards[1]
		end
	end,
	enabled_at_play = function(self, player)
		return false
	end,
}

nyarz_duoshi = sgs.CreateTriggerSkill{
	name = "nyarz_duoshi",
	events = {sgs.TargetConfirmed,sgs.EventPhaseStart},
	frequency = sgs.Skill_NotFrequent,
	view_as_skill = nyarz_duoshiVS,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		if event == sgs.TargetConfirmed then
			if (not player:hasSkill(self:objectName())) then return false end
			local use = data:toCardUse()
			if use.from and use.card:getTypeId() ~= sgs.Card_TypeSkill and use.to:contains(player) then
				room:askForUseCard(player, "@@nyarz_duoshi", "@nyarz_duoshi-put")
			end
		elseif event == sgs.EventPhaseStart then
			if player:getPhase() ~= sgs.Player_NotActive then return false end
			for _,p in sgs.qlist(room:findPlayersBySkillName(self:objectName())) do
				room:sendCompulsoryTriggerLog(p, self:objectName(), true, true)
				while p:isAlive() and p:getPile(self:objectName()):length() > 0 do
					if (not room:askForUseCard(p, "@@nyarz_duoshi_use", "@nyarz_duoshi-use")) then break end
				end
				p:clearOnePrivatePile(self:objectName())
			end
		end
	end,
	can_trigger = function(self, target)
		return target and target:isAlive()
	end,
}

skills:append(nyarz_duoshi_useVS)
nyarz_luxun:addSkill(nyarz_lianying)
nyarz_luxun:addSkill(nyarz_lianying_buff)
nyarz_luxun:addSkill(nyarz_duoshi)
extension:insertRelatedSkills("nyarz_lianying", "#nyarz_lianying_buff")

sgs.LoadTranslationTable{
	["nyarz_luxun"] = "群阴·陆逊",
	["&nyarz_luxun"] = "陆逊",
	["#nyarz_luxun"] = "陈筹画策",
	["designer:nyarz_luxun"] = "Nyarz",

	["nyarz_lianying"] = "连营",
	[":nyarz_lianying"] = "当你失去最后的手牌后，你可以令你的手牌上限+1，然后摸牌至手牌上限。当你受到伤害后，重置以此法获得的手牌上限。",
	["nyarz_lianying:draw"] = "你可以令你的手牌上限+1，然后摸牌至手牌上限",
	[":&nyarz_lianying"] = "你的手牌上限增加 %src",
	["nyarz_duoshi"] = "度势",
	[":nyarz_duoshi"] = "当你成为牌的目标后，你可以：\
	①交给一名其他角色至多两张手牌。\
	②将至多两张手牌置于武将牌上，当前回合结束后你可以使用任意张以此法放置的牌，剩余的牌置入弃牌堆。",
	["@nyarz_duoshi-put"] = "你可以发动“度势”，请选择至多两张手牌",
	["@nyarz_duoshi-use"] = "你可以发动“度势”使用任意张因此技能放置的牌",
	["nyarz_duoshi_use"] = "度势",
	[":nyarz_duoshi_use"] = "每个回合结束后，你可以使用任意张“度势”放置的牌并将剩余牌置入弃牌堆。",

	["$nyarz_lianying1"] = "吾破敌之策，连环相扣，蜀军安能破之？",
	["$nyarz_lianying2"] = "敌军兵众虽锐，然以疑兵之计怠其心，亦可破之。",
	["$nyarz_duoshi1"] = "细心筹谋，以虑后计。",
	["$nyarz_duoshi2"] = "国之大计，当由吾辈共议之。",
	["~nyarz_luxun"] = "今陛下离散二宫，伤害骨肉，终有追悔莫及之时。",
}
-- AI

--连营

sgs.ai_skill_invoke.nyarz_lianying = true

--度势

sgs.ai_skill_use["@@nyarz_duoshi"] = function(self, prompt)
    if self.player:isNude() then return "." end
    if self:isWeak() and (not self.player:hasSkill("nyarz_lianying")) then return "." end
    --local use = room:getTag("nyarz_duoshi"):toCardUse()
    local cards = sgs.QList2Table(self.player:getHandcards())
    if self.player:getPhase() == sgs.Player_NotActive then
        self:sortByKeepValue(cards)
    else
        self:sortByKeepValue(cards, true)
    end
    local n = 2
    local give = {}
    for _,card in ipairs(cards) do
        table.insert(give, card:getEffectiveId())
        n = n - 1
        if n <= 0 then break end
    end
    if #self.friends_noself == 0 then
        return string.format("#nyarz_duoshi:%s:", table.concat(give, "+"))
    else
        self:sort(self.friends_noself, "defense")
        for _,card in ipairs(give) do
            local cc = sgs.Sanguosha:getCard(card)
            if cc:isKindOf("Jink") or cc:isKindOf("Nullification")
            or (cc:isKindOf("Peach") and not self.player:isWounded())
            or (cc:isKindOf("Analeptic") and self:getCardsNum("Slash") == 0)
            then
                return string.format("#nyarz_duoshi:%s:->%s", table.concat(give, "+"), self.friends_noself[1]:objectName())
            end
        end
        return string.format("#nyarz_duoshi:%s:", table.concat(give, "+"))
    end
    return "."
end

sgs.ai_skill_use["@@nyarz_duoshi_use"] = function(self, prompt)
    local cards = {}
    for _,id in sgs.qlist(self.player:getPile("nyarz_duoshi")) do
        local card = sgs.Sanguosha:getCard(id)
        table.insert(cards, card)
    end
    self:sortByUseValue(cards)
    for _,card in ipairs(cards) do
        if card:isAvailable(self.player) then
            if card:isKindOf("EquipCard") then
                return card:toString()
            end
            
            local usec = {isDummy=true,to=sgs.SPlayerList()}
            self:useCardByClassName(card, usec)
            if usec.card then
                if usec.to and usec.to:length() > 0 then
                    local tos = {}
                    for _,p in sgs.qlist(usec.to) do
                        table.insert(tos, p:objectName())
                    end
                    return card:toString().."->"..table.concat(tos, "+")
                else
                    return card:toString()
                end
            end
        end
    end
    return "."
end
