-- 祭风卧龙
nyarz_zhugeliang_god = sgs.General(extension, "nyarz_zhugeliang_god", "god", 3, true, true, false)

nyarz_jifengVS = sgs.CreateViewAsSkill{
	name = "nyarz_jifeng",
	n = 1,
	response_pattern = "@@nyarz_jifeng",
	expand_pile = "#nyarz_jifeng",
	view_filter = function(self, selected, to_select)
		local pattern = sgs.Sanguosha:getCurrentCardUsePattern()
		if pattern == "@@nyarz_jifeng" then
			return to_select:getSuit() == sgs.Self:property("nyarz_jifeng_suit"):toInt()
		end 
		return to_select:objectName() == "fire_attack"
	end,
	view_as = function(self, cards)
		local pattern = sgs.Sanguosha:getCurrentCardUsePattern()
		if pattern == "@@nyarz_jifeng" then
			if #cards == 1 then
				local card = nyarz_WrapSelectCard:clone()
				card:addSubcard(cards[1])
				return card
			end
			return nil
		end
		if sgs.Self:getMark("nyarz_jifeng-PlayClear") == 1 and #cards == 0 then
			return nil
		end

		local card = nyarz_jifengCard:clone()
		if #cards == 1 then
			card:addSubcard(cards[1])
		end
		return card
	end,
	enabled_at_play = function(self, player)
		if player:getMark("nyarz_jifeng-PlayClear") == 0 then
			return true
		end
		for _, card in sgs.qlist(player:getHandcards()) do
			if card:objectName() == "fire_attack" then 
				return true
			end
		end
		return false
	end,
}

nyarz_jifengCard = sgs.CreateSkillCard{
	name = "nyarz_jifeng",
	will_throw = true,
	target_fixed = false,
	filter = function(self, targets, to_select, Self)
		if not to_select:isKongcheng()
		and (to_select:objectName() ~= Self:objectName() or not Self:isLastHandCard(self, true))
		and #targets <=  sgs.Sanguosha:correctCardTarget(sgs.TargetModSkill_ExtraTarget, Self, self, to_select) then
			local sp = sgs.PlayerList()
			for _, p in ipairs(targets) do
				sp:append(p)
			end
			return not Self:isProhibited(to_select, self, sp)
		end
		return false
	end,
	feasible = function(self, targets, player)
		return #targets > 0
	end,
	on_effect = function(self, effect)
		local room = effect.from:getRoom()
		if effect.to:isKongcheng() or effect.from:isDead() then 
			room:addPlayerMark(effect.from, "nyarz_jifeng-PlayClear")
			return
		end

		local show_card = room:askForCardShow(effect.to, effect.from, self:objectName())
		room:showCard(effect.to, show_card:getEffectiveId())

		local card_ids = room:getNCards(4)
		room:returnToTopDrawPile(card_ids)
		effect.from:setTag("nyarz_jifeng_cards", ToData(card_ids)) --ai
		room:setPlayerProperty(effect.from, "nyarz_jifeng_suit", sgs.QVariant(show_card:getSuit()))
		room:notifyMoveToPile(effect.from, card_ids, "nyarz_jifeng", sgs.Player_DrawPile, true)
		local throw = room:askForUseCard(effect.from, "@@nyarz_jifeng", "@nyarz_jifeng:"..show_card:getSuitString().."::"..effect.to:getGeneralName())
		room:notifyMoveToPile(effect.from, card_ids, "nyarz_jifeng", sgs.Player_DrawPile, false)
		if throw then
			local tag = "nyarz_jifeng_from_"..effect.from:objectName()
			room:throwCard(throw, "nyarz_jifeng", nil, effect.from)
			room:setPlayerFlag(effect.to, tag)
			room:damage(sgs.DamageStruct(self, effect.from, effect.to, 1, sgs.DamageStruct_Fire))
			if effect.to:hasFlag(tag) then
				room:setPlayerFlag(effect.to, "-"..tag)
				room:addPlayerMark(effect.to, "&nyarz_jifeng")
				if self:subcardsLength() == 0 then
					room:addPlayerMark(effect.from, "nyarz_jifeng-PlayClear")
				end
			end
		else
			effect.from:setFlags("FireAttackFailed_" .. effect.to:objectName())
			room:addPlayerMark(effect.to, "&nyarz_jifeng")
			if self:subcardsLength() == 0 then
				room:addPlayerMark(effect.from, "nyarz_jifeng-PlayClear")
			end
		end
	end,
}

nyarz_jifeng = sgs.CreateTriggerSkill{
	name = "nyarz_jifeng",
	events = {sgs.DamageInflicted, sgs.Damage},
	view_as_skill = nyarz_jifengVS,
	on_trigger = function(self, event, player, data, room)
		if event == sgs.DamageInflicted then
			-- 增加伤害
			local damage = data:toDamage()
			if damage.nature == sgs.DamageStruct_Fire then
				local n = player:getMark("&nyarz_jifeng")
				if n == 0 then return false end

				room:broadcastSkillInvoke(self:objectName())
				room:setPlayerMark(player, "&nyarz_jifeng", 0)
				room:sendLog(CreateDamageLog(damage, n, "nyarz_jifeng", true))
				damage.damage = damage.damage + n
				data:setValue(damage)
			end
		elseif event == sgs.Damage then
			-- 确认伤害
			local damage = data:toDamage()
			if damage.card and damage.damage > 0 and damage.from and damage.card:objectName() == self:objectName() then
				room:setPlayerFlag(damage.to, "-nyarz_jifeng_from_"..damage.from:objectName())
			end
		end
	end,
	can_trigger = function(self, target)
		return target and target:isAlive()
	end,
}

nyarz_yueyin = sgs.CreateTriggerSkill{
	name = "nyarz_yueyin",
	events = {sgs.DamageInflicted,sgs.TargetConfirmed},
	frequency = sgs.Skill_Compulsory,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom() 
		if event == sgs.TargetConfirmed then
			local use = data:toCardUse()
			local card = use.card
			local typeid = card:getTypeId()
			if typeid > sgs.Card_TypeSkill and use.to:contains(player) then
				room:addPlayerMark(player, "nyarz_yueyin"..typeid.."-Clear")
				if typeid == sgs.Card_TypeTrick and player:getMark("nyarz_yueyin"..typeid.."-Clear") > 1 then
					room:sendCompulsoryTriggerLog(player, self:objectName(), true, true)
					player:drawCards(1)
				end
			end
		elseif event == sgs.DamageInflicted then
			local damage = data:toDamage()
			if damage.card then
				local typeid = damage.card:getTypeId()
				if typeid > sgs.Card_TypeSkill and player:getMark("nyarz_yueyin"..typeid.."-Clear") < 2 then
					return false
				end
			end

			local log = sgs.LogMessage()
			log.type = "$nyarz_yueyinforseen"
			log.from = player
			log.arg = self:objectName()
			log.arg2 = damage.damage
			room:sendLog(log)
			room:broadcastSkillInvoke(self:objectName())
			return true
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName())
	end,
}

nyarz_qixing = sgs.CreateTriggerSkill{
	name = "nyarz_qixing",
	events = {sgs.Death},
	frequency = sgs.Skill_Compulsory,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		local death = data:toDeath()
		if death.who:objectName() ~= player:objectName() then return false end
		local targets = {}
		for _,p in sgs.qlist(room:getAlivePlayers()) do
			table.insert(targets, p)
		end
		room:sendCompulsoryTriggerLog(player, self:objectName(), true, true)
		local ta = room:askForPlayerChosen(player, room:getAlivePlayers(), self:objectName(), "@nyarz_qixing", true, true)
		if ta then
			local log = sgs.LogMessage()
			log.type = "$nyarz_qixingelse"
			log.arg = ta:getGeneralName()
			log.arg2 = self:objectName()
			room:sendLog(log)
			table.removeOne(targets, ta)
		end
		if #targets == 0 then return false end

		for i = 1, 7, 1 do
			local now = {}
			for _,p in ipairs(targets) do
				if p:getHp() > 1 then
					table.insert(now, p)
				end
			end
			if #now == 0 then break end
			local target = now[math.random(1, #now)]
			local log = sgs.LogMessage()
			log.type = "$nyarz_qixingdamage"
			log.from = target
			log.arg = self:objectName()
			log.arg2 =  i
			room:sendLog(log)
			local damage = sgs.DamageStruct(self:objectName(), nil, target, 1, sgs.DamageStruct_Thunder)
			room:damage(damage)
			room:getThread():delay(800)
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName())
	end,
}

nyarz_zhugeliang_god:addSkill(nyarz_jifeng)
nyarz_zhugeliang_god:addSkill(nyarz_yueyin)
nyarz_zhugeliang_god:addSkill(nyarz_qixing)

sgs.LoadTranslationTable{
	["nyarz_zhugeliang_god"] = "群阴·祭风卧龙",
	["#nyarz_zhugeliang_god"] = "祭风卧龙",
	["&nyarz_zhugeliang_god"] = "诸葛亮",
	["designer:nyarz_zhugeliang_god"] = "Nyarz",

	["nyarz_jifeng"] = "祭风",
	[":nyarz_jifeng"] = "出牌阶段，你可以视为使用一张【火攻】，然后可以选择牌堆顶的四张牌中一张牌代替手牌弃置；"..
	"若此牌未造成伤害，你令目标下次受到的火焰伤害+1，且你没有使用【火攻】实体牌，此技能于本阶段内失效。",
	["@nyarz_jifeng"] = "你可以弃置一张 %src 牌对 %arg 造成1点火焰伤害",
	["#nyarz_jifeng"] = "祭风",
	["nyarz_yueyin"] = "月隐",
	[":nyarz_yueyin"] = "锁定技，防止非游戏牌对你造成的伤害。当你成为卡牌的目标时，若这不是你本回合第一次成为该类型的牌的目标，防止此牌对你造成的伤害。若此牌为锦囊牌，你摸一张牌。",
	["$nyarz_yueyinforseen"] = "%from 的“%arg”触发，防止了即将受到的 %arg2 点伤害。",
	["nyarz_qixing"] = "祈星",
	[":nyarz_qixing"] = "锁定技，你死亡时，将7点雷电伤害随机分配给存活的其他角色。你可以令一名角色不成为此伤害的目标，该伤害至多使角色将体力值降至1点。",
	["@nyarz_qixing"] = "请选择一名不受“祈星”伤害的角色",
	["$nyarz_qixingelse"] = "%arg 将不会受到 %arg2 的伤害。",
	["$nyarz_qixingdamage"] = "%from 将受到 %arg 的第 %arg2 点雷电伤害。",

	["$nyarz_jifeng1"] = "诱敌深入，焚其粮草，敌无委积，必败！",
	["$nyarz_jifeng2"] = "天时地利，更兼人和，佐以火攻，必胜！",
	["$nyarz_yueyin1"] = "天覆地载，龙变其中。",
	["$nyarz_yueyin2"] = "行则为阵，立则为营。",
	["$nyarz_qixing1"] = "七星八阵，敌军将溃。",
	["$nyarz_qixing2"] = "七星不灭，法力不绝。",
	["~nyarz_zhugeliang_god"] = "可恨，未能助君成业……",
}
-- AI
--祭风

local nyarz_jifeng_skill = {}
nyarz_jifeng_skill.name = "nyarz_jifeng"
table.insert(sgs.ai_skills, nyarz_jifeng_skill)
nyarz_jifeng_skill.getTurnUseCard = function(self, inclusive)
	if self.player:getMark("nyarz_jifeng-PlayClear") == 0 then
		return sgs.Card_Parse("#nyarz_jifeng:.:")
	end
	for _, card in sgs.qlist(self.player:getHandcards()) do
		if card:objectName() == "fire_attack" then
			return sgs.Card_Parse(string.format("#nyarz_jifeng:%s:", card:getId()))
		end
	end
end

sgs.ai_skill_use_func["#nyarz_jifeng"] = function(card,use,self)
	self:sort(self.enemies, "defense")
	for _, p in ipairs(self.enemies) do
		if not p:isKongcheng() then
			use.card = card
			use.to:append(p)
			return
		end
	end
end

sgs.ai_skill_use["@@nyarz_jifeng"] = function(self, prompt)
	local st = self.player:property("nyarz_jifeng_suit"):toInt()
	local card_ids = self.player:getTag("nyarz_jifeng_cards"):toIntList()
	for _,id in sgs.qlist(card_ids) do
		local c = sgs.Sanguosha:getCard(id)
		if c:getSuit() == st then
			return "#nyarz_WrapSelect:"..c:getEffectiveId()..":"
		end
	end

	local cards = sgs.QList2Table(self.player:getCards("h"))
	self:sortByKeepValue(cards)
	for _,c in ipairs(cards) do
		if c:getSuit() == st then
			return "#nyarz_WrapSelect:"..c:getEffectiveId()..":"
		end
	end
	return "."
end

--月隐
sgs.ai_need_damaged.nyarz_yueyin = function (self, from, player, card)
	if not player:hasSkill("nyarz_yueyin") then return false end
	local typeid = card:getTypeId()
	if typeid > sgs.Card_TypeSkill and player:getMark("nyarz_yueyin"..typeid.."-Clear") < 2 then
		return false
	end
	return self:isEnemy(player)
end

--祈星

sgs.ai_skill_playerchosen.nyarz_qixing = function(self, targets)
	if self.player:getRole() == "loyalist" then
		for _,p in sgs.qlist(self.room:getAlivePlayers()) do
			if p:getRole() == "lord" then
				return p
			end
		end
	end
	self:sort(self.friends, "hp")
	for _,p in ipairs(self.friends) do
		if p:isAlive() then
			return p
		end
	end
	return nil
end
sgs.ai_use_priority.nyarz_jifeng = sgs.ai_use_priority.FireAttack + 0.1