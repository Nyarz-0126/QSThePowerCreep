nyarz_dongzhuo = sgs.General(extension, "nyarz_dongzhuo$", "qun", 4, true, false, false)

nyarz_benghuai = sgs.CreateTriggerSkill{
	name = "nyarz_benghuai$",
	events = {sgs.GameStart,sgs.EventPhaseEnd},
	frequency = sgs.Skill_Compulsory,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		if event == sgs.GameStart then
			room:sendCompulsoryTriggerLog(player, self:objectName(), true, true)
			room:gainMaxHp(player, 4, self:objectName())
			room:recover(player, sgs.RecoverStruct(self:objectName(), player, 4))
		end
		if event == sgs.EventPhaseEnd then
			if player:getPhase() == sgs.Player_Finish then 
				room:sendCompulsoryTriggerLog(player, self:objectName(), true, true)
				local choices = "hp+max+all"
				local choice = room:askForChoice(player, self:objectName(), choices)
				local log = sgs.LogMessage()
				log.type = "$nyarz_benghuai_select"
				log.from = player
				log.arg = "nyarz_benghuai:"..choice
				room:sendLog(log)

				if string.find(choice, "hp") or string.find(choice, "all") then
					room:loseHp(player, 1)
				end
				if player:isDead() then return false end
				if string.find(choice, "max") or string.find(choice, "all") then
					room:loseMaxHp(player, 1)
				end
				if player:isDead() then return false end
				if string.find(choice, "all") then
					player:drawCards(2, self:objectName())
				end
			end
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasLordSkill(self:objectName())
	end,
}

nyarz_baonve = sgs.CreateTriggerSkill{
	name = "nyarz_baonve",
	events = {sgs.Death},
	frequency = sgs.Skill_Compulsory,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		local death = data:toDeath()
		if death.who:objectName() == player:objectName() then return false end
		if death.damage and death.damage.from and death.damage.from:objectName() == player:objectName() then else return false end
		room:sendCompulsoryTriggerLog(player, self:objectName(), true, true)
		if player:getMark("&nyarz_baonve_damage") > 0 then
			local n = death.who:getMaxHp()
			local log = sgs.LogMessage()
			log.type = "$nyarz_baonve_add_damage_log"
			log.from = player
			log.arg = n
			log.arg2 = n + player:getMark("&nyarz_baonve_damage")
			room:sendLog(log)

			local only = sgs.SPlayerList()
			only:append(player)
			room:addPlayerMark(player, "&nyarz_baonve_damage", n, only)
			return false
		end
		local used = 0
		local only = sgs.SPlayerList()
		only:append(player)
		room:addPlayerMark(player, "&nyarz_baonve_damage", death.who:getMaxHp(), only)
		while(true)do
			room:broadcastSkillInvoke(self:objectName())
			used = used + 1
			local others = room:getOtherPlayers(player)
			others = sgs.QList2Table(others)
			local target = others[math.random(1,#others)]

			local log = sgs.LogMessage()
			log.type = "$nyarz_baonve_damage_log"
			log.from = player
			log.to:append(target)
			log.arg = used
			log.arg2 = player:getMark("&nyarz_baonve_damage") - 1
			room:sendLog(log)

			room:removePlayerMark(player, "&nyarz_baonve_damage", 1)
			room:damage(sgs.DamageStruct(self:objectName(), player, target, 1, sgs.DamageStruct_Normal))
			room:getThread():delay(1000)
			if player:isDead() then return false end
			if player:getMark("&nyarz_baonve_damage") <= 0 then return false end
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName()) and target:isAlive()
	end,
}

nyarz_hengzheng = sgs.CreateTriggerSkill{
	name = "nyarz_hengzheng",
	events = {sgs.EventPhaseStart},
	frequency = sgs.Skill_NotFrequent,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		if player:getHandcardNum() > player:getHp() then return false end
		if room:askForSkillInvoke(player, self:objectName(), sgs.QVariant("get")) then
			room:broadcastSkillInvoke(self:objectName())
			room:loseHp(player, 1)
			if player:isDead() then return false end
			for _,other in sgs.qlist(room:getOtherPlayers(player)) do
				if (not other:isNude()) and other:isAlive() then
					local give = room:askForExchange(other, self:objectName(), 1, 1, true, "@nyarz_hengzheng:"..player:getGeneralName(), false)
					room:obtainCard(player, give, false)
					if player:isDead() then return false end
					room:getThread():delay(500)
				end
			end
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName()) and target:getPhase() == sgs.Player_Start
	end, 
}

nyarz_jiuchi = sgs.CreateViewAsSkill
{
	name = "nyarz_jiuchi",
	n = 1,
	view_filter = function(self, selected, to_select)
		return (to_select:getSuit() == sgs.Card_Spade) and #selected < 1
	end,
	view_as = function(self, cards)
		local card = nyarz_jiuchiCard:clone()
		if #cards > 0 then
			card:addSubcard(cards[1])
		end
		return card
	end,
	enabled_at_play = function(self, player)
		local analeptic = sgs.Sanguosha:cloneCard("analeptic")
		analeptic:setSkillName(self:objectName())
		return analeptic:isAvailable(player) and player:getMark("nyarz_jiuchi-Clear") == 0
	end,
	enabled_at_response = function(self, player, pattern)
		return string.find(pattern, "analeptic") and player:getMark("nyarz_jiuchi-Clear") == 0
	end
}

nyarz_jiuchiCard = sgs.CreateSkillCard
{
	name = "nyarz_jiuchi",
	will_throw = false,
	target_fixed = true,
	feasible = function(self, targets, player)
		local analeptic = sgs.Sanguosha:cloneCard("analeptic", sgs.Card_SuitToBeDecided, -1)
		analeptic:setSkillName(self:objectName())
		if self:getSubcards():length() > 0 then
			analeptic:addSubcards(self:getSubcards())
		end
		analeptic:deleteLater()
		local qtargets = sgs.PlayerList()
		for _,p in ipairs(targets) do
			qtargets:append(p)
		end
		return analeptic and analeptic:targetsFeasible(qtargets, player)
	end,
	on_validate = function(self, cardUse)
		local source = cardUse.from
		local room = source:getRoom()
		local analeptic = sgs.Sanguosha:cloneCard("analeptic", sgs.Card_SuitToBeDecided, -1)
		analeptic:setSkillName(self:objectName())
		if self:getSubcards():length() > 0 then
			analeptic:addSubcards(self:getSubcards())
		else
			room:setPlayerMark(source, "nyarz_jiuchi-Clear", 1)

			local log = sgs.LogMessage()
			log.type = "$nyarz_jiuchi_failed"
			log.from = source
			log.arg = self:objectName()
			room:sendLog(log)
		end
		return analeptic
	end,
	on_validate_in_response = function(self, source)
		local room = source:getRoom()

		local analeptic = sgs.Sanguosha:cloneCard("analeptic", sgs.Card_SuitToBeDecided, -1)
		analeptic:setSkillName(self:objectName())
		if self:getSubcards():length() > 0 then
			analeptic:addSubcards(self:getSubcards())
		else
			room:setPlayerMark(source, "nyarz_jiuchi-Clear", 1)

			local log = sgs.LogMessage()
			log.type = "$nyarz_jiuchi_failed"
			log.from = source
			log.arg = self:objectName()
			room:sendLog(log)
		end
		return analeptic
	end,
}

nyarz_jiuchi_target = sgs.CreateTargetModSkill{
	name = "#nyarz_jiuchi_target",
	pattern = "Analeptic",
	residue_func = function(self, from, card) 
		if from:hasSkill("nyarz_jiuchi") then return 1000 end
		return 0
	end,
}

nyarz_dongzhuo:addSkill(nyarz_benghuai)
nyarz_dongzhuo:addSkill(nyarz_baonve)
nyarz_dongzhuo:addSkill(nyarz_hengzheng)
nyarz_dongzhuo:addSkill(nyarz_jiuchi)
nyarz_dongzhuo:addSkill(nyarz_jiuchi_target)
extension:insertRelatedSkills("nyarz_jiuchi", "#nyarz_jiuchi_target")

sgs.LoadTranslationTable{
	["nyarz_dongzhuo"] = "群阴·董卓",
	["&nyarz_dongzhuo"] = "董卓",
	["#nyarz_dongzhuo"] = "天魔乱舞",
	["designer:nyarz_dongzhuo"] = "Nyarz",

	["nyarz_benghuai"] = "崩坏",
	[":nyarz_benghuai"] = "主公技，锁定技，游戏开始时，你加4点体力上限并回复4点体力。\
	你的结束阶段，你须选择一项执行：①失去1点体力；②失去1点体力上限；背水：摸2张牌。",
	["nyarz_benghuai:hp"] = "失去1点体力",
	["nyarz_benghuai:max"] = "失去1点体力上限",
	["nyarz_benghuai:all"] = "背水：摸2张牌",
	["$nyarz_benghuai_select"] = "%from 选择了 %arg",
	["nyarz_baonve"] = "暴虐",
	[":nyarz_baonve"] = "锁定技，在你杀死一名角色后，你随机对其他角色造成共计X点伤害（X为该角色体力上限）。",
	["nyarz_baonve_damage"] = "剩余伤害",
	["$nyarz_baonve_add_damage_log"] = "%from 将分配的伤害增加了 %arg 点， 剩余 %arg2 点",
	["$nyarz_baonve_damage_log"] = "%from 将第 %arg 点伤害分配给了 %to 剩余 %arg2 点伤害。",
	["nyarz_hengzheng"] = "横征",
	[":nyarz_hengzheng"] = "准备阶段，若你的手牌数不大于体力值，你可以失去1点体力，令所有其他角色依次交给你一张牌。",
	["nyarz_hengzheng:get"] = "你可以失去1点体力，令所有其他角色依次交给你一张牌",
	["@nyarz_hengzheng"] = "请交给 %src 一张牌",
	["nyarz_jiuchi"] = "酒池",
	[":nyarz_jiuchi"] = "你可以将至多1张♠牌当作【酒】使用。若你没有使用实体牌，此技能于本回合内失效。你使用【酒】无次数限制。",
	["$nyarz_jiuchi_failed"] = "%from 的 %arg 将在本回合内失效",

	["$nyarz_benghuai1"] = "崩坏",
	["$nyarz_benghuai2"] = "崩坏",
	["$nyarz_baonve1"] = "暴虐",
	["$nyarz_baonve2"] = "暴虐",
	["$nyarz_hengzheng1"] = "横征",
	["$nyarz_hengzheng2"] = "横征",
	["$nyarz_jiuchi1"] = "酒池",
	["$nyarz_jiuchi2"] = "酒池",
	["~nyarz_dongzhuo"] = "群阴·董卓",
}