-- 孙寒华
nyarz_sunhanhua = sgs.General(extension, "nyarz_sunhanhua", "wu", 3, false, false, false)

nyarz_miaojian = sgs.CreateZeroCardViewAsSkill{
	name = "nyarz_miaojian",
	view_as = function(self)
		return nyarz_miaojianCard:clone()
	end,
	enabled_at_play = function(self, player)
		return not player:hasUsed("#nyarz_miaojian")
	end,
}

nyarz_miaojianCard = sgs.CreateSkillCard{
	name = "nyarz_miaojian",
	filter = function(self, targets, to_select)
		local player = sgs.Self
		local qtargets = sgs.PlayerList()
		for _,p in ipairs(targets) do
			qtargets:append(p)
		end
		local card = sgs.Sanguosha:cloneCard("_stabs_slash", sgs.Card_SuitToBeDecided, -1)
		card:setSkillName(self:objectName())
		card:deleteLater()
		return card and card:targetFilter(qtargets, to_select, player) and not player:isProhibited(to_select, card, qtargets)
	end, 
	on_validate = function(self, cardUse)
		local source = cardUse.from
		local room = source:getRoom()
		local card = sgs.Sanguosha:cloneCard("_stabs_slash", sgs.Card_SuitToBeDecided, -1)
		card:setSkillName(self:objectName())
		room:setCardFlag(card, "RemoveFromHistory")
		return card
	end,
}

nyarz_miaojian_give = sgs.CreateTriggerSkill{
	name = "#nyarz_miaojian_give",
	events = {sgs.Damage},
	frequency = sgs.Skill_Compulsory,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		local damage = data:toDamage()
		if damage.card
		and damage.card:getSkillName() == "nyarz_miaojian"
		and not damage.to:isNude()
		and (damage.to:isAlive()) then
			room:sendCompulsoryTriggerLog(player, "nyarz_miaojian")
			local card = room:askForExchange(damage.to, "nyarz_miaojian", 1, 1, true, "@nyarz_miaojian:"..player:getGeneralName(), false)
			room:obtainCard(player, card, false)
		end  
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill("nyarz_miaojian")
	end,
}

nyarz_miaojian_buff = sgs.CreateTargetModSkill{
	name = "#nyarz_miaojian_buff",
	residue_func = function(self, from, card)
		if card:getSkillName() == "nyarz_miaojian" then return nyarz_max_residue end
		return 0
	end,
	distance_limit_func = function(self, from, card)
		if card:getSkillName() == "nyarz_miaojian" then return nyarz_max_distance end
		return 0
	end,
}

nyarz_lianhua = sgs.CreateTriggerSkill{
	name = "nyarz_lianhua",
	events = {sgs.Dying},
	frequency = sgs.Skill_NotFrequent,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		local dying = data:toDying()
		if dying.who:objectName() == player:objectName() then
			local rec = player:getMaxHp() - player:getHp()
			local n = math.max(player:getMaxHp() - player:getHandcardNum(), 0)
			local prompt = string.format("dying:%s::%s:", rec, n)
			if room:askForSkillInvoke(player, self:objectName(), sgs.QVariant(prompt)) then
				room:setPlayerMark(player, "nyarz_lianhua_lun", 1)
				room:broadcastSkillInvoke(self:objectName())
				room:recover(player, sgs.RecoverStruct(player, nil, rec))
				if n > 0 then
					room:drawCards(player, n, self:objectName())
				end
			end
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName()) and target:getMark("nyarz_lianhua_lun") == 0
	end,
}

nyarz_lianhua_damage = sgs.CreateTriggerSkill{
	name = "#nyarz_lianhua_damage",
	events = {sgs.DamageInflicted},
	frequency = sgs.Skill_Compulsory,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		local damage = data:toDamage()

		local log = sgs.LogMessage()
		log.type = "$nyarz_lianhua_damageup"
		log.from = player
		log.arg = "nyarz_lianhua"
		log.arg2 = damage.damage
		log.arg3 = damage.damage + 1
		room:sendLog(log)
		room:broadcastSkillInvoke("nyarz_lianhua")

		damage.damage = damage.damage + 1
		data:setValue(damage)
	end,
	can_trigger = function(self, target)
		return target and target:getMark("nyarz_lianhua_lun") > 0
	end,
}

nyarz_chongxu = sgs.CreateTriggerSkill{
	name = "nyarz_chongxu",
	events = {sgs.EnterDying},
	frequency = sgs.Skill_Compulsory,
	priority = 4,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		local dying = data:toDying()
		if dying.damage and dying.damage.from and dying.damage.from:hasSkill(self:objectName()) then
			room:sendCompulsoryTriggerLog(dying.damage.from, self:objectName(), true, true)

			local log = sgs.LogMessage()
			log.type = "$nyarz_chongxukill"
			log.arg = dying.damage.from:getGeneralName()
			log.arg2 = dying.who:getGeneralName()
			log.arg3 = self:objectName()
			room:sendLog(log)
			room:getThread():delay(1000)

			room:killPlayer(dying.who, dying.damage)
			room:gainMaxHp(dying.damage.from, 1, self:objectName())
		end
	end,
	can_trigger = function(self, target)
		return target ~= nil
	end,
}

nyarz_sunhanhua:addSkill(nyarz_miaojian)
nyarz_sunhanhua:addSkill(nyarz_miaojian_give)
nyarz_sunhanhua:addSkill(nyarz_miaojian_buff)
nyarz_sunhanhua:addSkill(nyarz_lianhua)
nyarz_sunhanhua:addSkill(nyarz_lianhua_damage)
nyarz_sunhanhua:addSkill(nyarz_chongxu)
extension:insertRelatedSkills("nyarz_miaojian", "#nyarz_miaojian_give")
extension:insertRelatedSkills("nyarz_miaojian", "#nyarz_miaojian_buff")
extension:insertRelatedSkills("nyarz_lianhua", "#nyarz_lianhua_damage")

stabs_slash = sgs.Sanguosha:cloneCard("slash" ,sgs.Card_SuitToBeDecided, -1)
stabs_slash:setObjectName("_stabs_slash")
stabs_slash:setParent(extension)

stabs_slash_on_trigger = sgs.CreateTriggerSkill{
	name = "stabs_slash_on_trigger",
	frequency = sgs.Skill_Compulsory,
	priority = 4,
	global = true,
	events = {sgs.CardOffset},
	can_trigger = function(self,target)
		return target and target:isAlive()
	end,
	on_trigger = function(self,event,player,data)
		local room = player:getRoom()
		local effect = data:toCardEffect()
		if effect.card
		and effect.card:objectName()=="_stabs_slash"
		and effect.offset_card:isKindOf("Jink") then
			Skill_msg("yj_stabs_slash",effect.from)
			return not room:askForDiscard(effect.to,"_stabs_slash",1,1,true,false,"_stabs_slash0")
		end
	end,
}
if not sgs.Sanguosha:getSkill("stabs_slash_on_trigger") then skills:append(stabs_slash_on_trigger) end

sgs.LoadTranslationTable{
	["nyarz_sunhanhua"] = "群阴·孙寒华",
	["&nyarz_sunhanhua"] = "孙寒华",
	["#nyarz_sunhanhua"] = "莲华熠熠",
	["designer:nyarz_sunhanhua"] = "Nyarz",

	["nyarz_miaojian"] = "妙剑",
	[":nyarz_miaojian"] = "出牌阶段限一次，你可以视为使用了一张无距离和次数限制的【刺杀】。若此牌造成了伤害，令目标交给你一张牌。",
	["@nyarz_miaojian"] = "请交给 %src 一张牌",
	["nyarz_lianhua"] = "莲华",
	[":nyarz_lianhua"] = "每轮限一次，当你处于濒死状态时，你可以将体力值回复至体力上限，将手牌摸至体力上限。本轮游戏中，你受到的伤害+1。",
	["nyarz_lianhua:dying"] = "你可以发动“莲华”回复%src点体力并摸%arg张牌",
	["$nyarz_lianhua_damageup"] = "%from 受到的伤害因 %arg 由 %arg2 点增加到 %arg3 点。",
	["nyarz_chongxu"] = "冲虚",
	[":nyarz_chongxu"] = "锁定技，在你造成的伤害令一名其他角色进入濒死状态后，令其跳过濒死结算，然后你加一点体力上限。",
	["$nyarz_chongxukill"] = "%arg 击杀了 %arg2 , %arg2 因 %arg3 的效果无力回天。",

	["_stabs_slash"] = "刺杀",
	[":_stabs_slash"] = "基本牌<br /><b>时机</b>：出牌阶段<br /><b>目标</b>：攻击范围内的一名其他角色<br /><b>效果</b>：对目标角色造成1点伤害。<br /><br /><b>额外效果</b>：目标使用【闪】抵消此【刺杀】时，其需弃置一张手牌，否则此【刺杀】依旧造成伤害。",
	["_stabs_slash0"] = "刺杀:请弃置一张手牌，否则此【刺杀】依旧造成伤害",

	["$nyarz_miaojian1"] = "指天而妖星殒晦，召雷而紫电飞腾。",
	["$nyarz_miaojian2"] = "欲界鬼神皆剑摄，一挥万里跃游雷。",
	["$nyarz_lianhua1"] = "护吾三界之内，安然六合之中。",
	["$nyarz_lianhua2"] = "持之刀枪不入，执之可遮箭风。",
	["$nyarz_chongxu1"] = "逍遥紫清，维度天经，削我死录，保命南生。",
	["$nyarz_chongxu2"] = "通神彻视，洞睹三清，得乘飞景，俱升帝庭",
	["~nyarz_sunhanhua"] = "归根曰静，静曰复命......",
}
-- AI
--妙剑

local nyarz_miaojian_skill = {}
nyarz_miaojian_skill.name = "nyarz_miaojian"
table.insert(sgs.ai_skills, nyarz_miaojian_skill)
nyarz_miaojian_skill.getTurnUseCard = function(self, inclusive)
    if self.player:hasUsed("#nyarz_miaojian") then return end
	return sgs.Card_Parse("#nyarz_miaojian:.:")
end

sgs.ai_skill_use_func["#nyarz_miaojian"] = function(card, use, self)
	self:sort(self.enemies, "defense")
	local targets = {}
    local qtargets = sgs.PlayerList()
    local players = sgs.SPlayerList()
	local usecard = sgs.Sanguosha:cloneCard("_stabs_slash", sgs.Card_SuitToBeDecided, -1)
    usecard:setSkillName("nyarz_miaojian")
	for _, enemy in ipairs(self.enemies) do
		local player = self.player
		if usecard:targetFilter(qtargets, enemy, player) and (not player:isProhibited(enemy, usecard, qtargets)) 
        and (not enemy:hasArmorEffect("vine")) then
			table.insert(targets, enemy:objectName())
            qtargets:append(enemy)
            players:append(enemy)
		end
	end
	usecard:deleteLater()
	if #targets > 0 then
		local card_str = string.format("#nyarz_miaojian:.:->%s", table.concat(targets, "+"))
		local acard = sgs.Card_Parse(card_str)
		assert(acard)
		use.card = acard
		if use.to then
			use.to = players
		end
	end
end

sgs.ai_use_priority.nyarz_miaojian = sgs.ai_use_priority.Slash-0.1

--刺杀

sgs.ai_skill_discard._stabs_slash = function(self,max,min)
	local player = self.player
	local cards = sgs.QList2Table(self.player:getCards("h"))
	self:sortByKeepValue(cards)
	local dis = {}
	if #cards >= 1 then
		table.insert(dis, cards[1]:getEffectiveId())
	end
	return dis
end

--莲华

sgs.ai_skill_invoke.nyarz_lianhua = function(self, data)
    local peachs = self:getCardsNum("Analeptic") + self:getCardsNum("Peach")
    return peachs + self.player:getHp() < 1
end