-- 赵娥
nyarz_zhaoe = sgs.General(extension, "nyarz_zhaoe", "qun", 3, false, false, false)

nyarz_yanshi = sgs.CreateTriggerSkill{
	name = "nyarz_yanshi",
	events = {sgs.CardUsed,sgs.CardResponded},
	frequency = sgs.Skill_Compulsory,
	change_skill = true,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		local card = nil
		if event == sgs.CardUsed then
			card = data:toCardUse().card
		elseif event == sgs.CardResponded then
			card = data:toCardResponse().m_card
		end
		if (not card) or card:getTypeId() == sgs.Card_TypeSkill then return false end

		room:broadcastSkillInvoke(self:objectName())
		room:sendCompulsoryTriggerLog(player, self:objectName())
		if player:getChangeSkillState(self:objectName()) <= 1 then
			room:setChangeSkillState(player, self:objectName(), 2)
			local choices = {"losehp"}
			if player:canDiscard(player, "he") then
				table.insert(choices,"discard")
			end
			local choice = room:askForChoice(player, self:objectName(), table.concat(choices,"+"))
			if choice == "discard" then
				room:askForDiscard(player, self:objectName(), 1, 1, false, true)
			elseif choice == "losehp" then
				room:loseHp(player, 1)
			end
		elseif player:getChangeSkillState(self:objectName()) == 2 then
			room:setChangeSkillState(player, self:objectName(), 1)
			local choices = {"drawcard"}
			if player:isWounded() then
				table.insert(choices,"recoverhp")
			end
			local choice = room:askForChoice(player, self:objectName(), table.concat(choices,"+"))
			if choice == "drawcard" then
				room:drawCards(player, 1, self:objectName())
			elseif choice == "recoverhp" then
				room:recover(player, sgs.RecoverStruct(player, nil, 1))
			end
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName())
	end,
}

nyarz_renchou = sgs.CreateZeroCardViewAsSkill{
	name = "nyarz_renchou",
	view_as = function(self,card)
		return nyarz_renchouCard:clone()
	end,
	enabled_at_play = function(self,player)
		return true
	end,
}

nyarz_renchouCard = sgs.CreateSkillCard{
	name = "nyarz_renchou",
	filter = function(self, targets, to_select, Self)
		return #targets == 0 and (to_select:getHandcardNum() == Self:getHandcardNum()) ~= (to_select:getHp() == Self:getHp())
	end,
	on_validate = function(self, card_use)
		local room = card_use.from:getRoom()
		local card = sgs.Sanguosha:cloneCard("slash", sgs.Card_NoSuit, 0)
		card:setSkillName(self:objectName())
		room:setCardFlag(card, "RemoveFromHistory")
		return card
	end,
}

nyarz_zhaoe:addSkill(nyarz_yanshi)
nyarz_zhaoe:addSkill(nyarz_renchou)

sgs.LoadTranslationTable{
	["nyarz_zhaoe"] = "群阴·赵娥",
	["&nyarz_zhaoe"] = "赵娥",
	["#nyarz_zhaoe"] = "怀刃血仇",
	["designer:nyarz_zhaoe"] = "Nyarz",

	["nyarz_yanshi"] = "言誓",
	[":nyarz_yanshi"] = "锁定技，转换技，在你使用或打出一张牌后，你：\
	阳：弃一张牌或失去一点体力；\
	阴：摸一张牌或回复一点体力。",
	[":nyarz_yanshi1"] = "锁定技，转换技，在你使用或打出一张牌后，你：\
	阳：弃一张牌或失去一点体力；\
	<font color=\"#01A5AF\"><s>阴：摸一张牌或回复一点体力。</s></font>",
	[":nyarz_yanshi2"] = "锁定技，转换技，在你使用或打出一张牌后，你：\
	<font color=\"#01A5AF\"><s>阳：弃一张牌或失去一点体力；</s></font>\
	阴：摸一张牌或回复一点体力。",
	["nyarz_yanshi:discard"] = "弃一张牌",
	["nyarz_yanshi:losehp"] = "失去一点体力",
	["nyarz_yanshi:drawcard"] = "摸一张牌",
	["nyarz_yanshi:recoverhp"] = "回复一点体力",
	["nyarz_renchou"] = "刃仇",
	[":nyarz_renchou"] = "<font color=#008000><b>出牌阶段，</b></font>你选择一名体力值与手牌数有且仅有一项与你相同的角色，视为对其使用了一张不计次数和无视距离的【杀】。",

	["$nyarz_yanshi1"] = "当以贼血，污此白刃！",
	["$nyarz_yanshi2"] = "骨肉至亲，血脉相连。",
	["$nyarz_yanshi3"] = "挟长持短，昼夜哀酸！",
	["$nyarz_renchou1"] = "禄福夜雪白，都亭朝露红！",
	["$nyarz_renchou2"] = "塞亡父之冤魂，血三弟之永恨！",
	["~nyarz_zhaoe"] = "乞就刑戮，肃明王法……",
}
-- AI
--刃仇

local nyarz_renchou_skill = {}
nyarz_renchou_skill.name = "nyarz_renchou"
table.insert(sgs.ai_skills, nyarz_renchou_skill)
nyarz_renchou_skill.getTurnUseCard = function(self, inclusive)
	local card = sgs.Sanguosha:cloneCard("slash", sgs.Card_SuitToBeDecided, -1)
	card:deleteLater()
	if not self.player:isCardLimited(card, sgs.Card_MethodUse) then
		return sgs.Card_Parse("#nyarz_renchou:.:")
	end
end

sgs.ai_skill_use_func["#nyarz_renchou"] = function(card, use, self)
	local target = nil
	self:sort(self.enemies, "defense")
	self.enemies = sgs.reverse(self.enemies)
	local target = nil
	for _, enemy in ipairs(self.enemies) do
		if  ((self.player:getHandcardNum() == enemy:getHandcardNum() and self.player:getHp() ~= enemy:getHp()) 
		or (self.player:getHandcardNum() ~= enemy:getHandcardNum() and self.player:getHp() == enemy:getHp())) then
			use.card = card
			target = enemy
		end
	end
	if target then
		local card_str = "#nyarz_renchou:.:->"..target:objectName()
		local acard = sgs.Card_Parse(card_str)
		assert(acard)
		use.card = acard
		if use.to then
			use.to:append(target)
		end
	end
end