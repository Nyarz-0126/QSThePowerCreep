nyarz_xurong = sgs.General(extension, "nyarz_xurong", "qun", 4, true, false, false)

nyarz_xionghuo = sgs.CreateTriggerSkill{
	name = "nyarz_xionghuo",
	events = {sgs.DamageCaused, sgs.Damage},
	frequency = sgs.Skill_Compulsory,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		local damage = data:toDamage()
		if damage.to:objectName() == player:objectName() then return false end

		if event == sgs.DamageCaused then
			if player:getPhase() ~= sgs.Player_Play then return false end
			room:broadcastSkillInvoke(self:objectName())
			room:sendLog(CreateDamageLog(damage, 1, self:objectName(), true))
			damage.damage = damage.damage + 1
			data:setValue(damage)
		end

		if event == sgs.Damage then
			if damage.to:isDead() then return false end
			if damage.damage ~= 1 then return false end
			room:sendCompulsoryTriggerLog(player, self:objectName(), true, true)
			room:loseHp(damage.to, damage.to:getHp())
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName())
	end,
}


nyarz_shajve = sgs.CreateTriggerSkill{
	name = "nyarz_shajve",
	events = {sgs.EnterDying, sgs.QuitDying, sgs.PreCardUsed},
	frequency = sgs.Skill_Compulsory,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		if event == sgs.PreCardUsed then
			local use = data:toCardUse()
			if use.card and use.card:hasFlag("nyarz_shajve") then
				local log = sgs.LogMessage()
				log.type = "#ChoosePlayerWithSkill"
				log.from = player
				log.arg = "nyarz_shajve"
				log.to = use.to
				room:sendLog(log)
				room:broadcastSkillInvoke("nyarz_shajve")
			end
		end

		if event == sgs.EnterDying then
			for _,p in sgs.qlist(room:getOtherPlayers(player)) do
				if p:hasSkill("nyarz_shajve") and p:isAlive() then
					room:sendCompulsoryTriggerLog(p, "nyarz_shajve", true, true)
					p:drawCards(1, "nyarz_shajve")
				end
			end
		end
		if event == sgs.QuitDying then
			for _,p in sgs.qlist(room:getOtherPlayers(player)) do
				if player:isDead() then break end
				if p:hasSkill("nyarz_shajve") and p:isAlive() then
					room:setPlayerFlag(p, "nyarz_shajve")
					room:askForUseSlashTo(p, player, "@nyarz_shajve:"..player:getGeneralName(), false, false, false, p, nil, "nyarz_shajve")
					room:setPlayerFlag(p, "-nyarz_shajve")
				end
			end
		end
	end,
	can_trigger = function(self, target)
		return target ~= nil
	end,
}

nyarz_shajve_buff = sgs.CreateTargetModSkill{
	name = "#nyarz_shajve_buff",
	residue_func = function(self, from, card)
		if from:hasFlag("nyarz_shajve") then return 999 end
		return 0
	end,
	distance_limit_func = function(self, from, card)
		if from:hasFlag("nyarz_shajve") then return 999 end
		return 0
	end,
}

nyarz_xurong:addSkill(nyarz_xionghuo)
nyarz_xurong:addSkill(nyarz_shajve)
nyarz_xurong:addSkill(nyarz_shajve_buff)
extension:insertRelatedSkills("nyarz_shajve", "#nyarz_shajve_buff")

sgs.LoadTranslationTable{
	["nyarz_xurong"] = "群阴·徐荣",
	["&nyarz_xurong"] = "徐荣",
	["#nyarz_xurong"] = "怒燎横空",
	["designer:nyarz_xurong"] = "Nyarz",

	["nyarz_xionghuo"] = "凶镬",
	[":nyarz_xionghuo"] = "锁定技，你于出牌阶段内对其他角色造成的伤害+1。你对其他角色仅造成1点伤害后，令其失去所有体力。",
	["nyarz_shajve"] = "杀绝",
	[":nyarz_shajve"] = "锁定技，其他角色进入濒死时，你摸一张牌。其他角色脱离濒死后，你可以对其使用一张无距离限制的【杀】。",
	["@nyarz_shajve"] = "你可以对 %src 使用一张【杀】",

	["$nyarz_xionghuo1"] = "鼎汇春秋，引江河入镬，升腾万古风流。",
	["$nyarz_xionghuo2"] = "将者临战，执霜刃摧敌，醉邀袍泽分炙。",
	["$nyarz_shajve1"] = "围我数重亦如何？今烈刃在手，且试剑苍穹。",
	["$nyarz_shajve2"] = "我欲雄立天下，弘武烈之士，逐四海之潮。",
	["~nyarz_xurong"] = "为将死战，可得其所。",
}