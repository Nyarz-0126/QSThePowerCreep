nyarz_zhujun = sgs.General(extension, "nyarz_zhujun", "qun", 4, true, false, false)

nyarz_yangjieVS = sgs.CreateZeroCardViewAsSkill
{
	name = "nyarz_yangjie",
	response_pattern = "@@nyarz_yangjie",
	view_as = function(self)
		return nyarz_yangjieCard:clone()
	end,
	enabled_at_play = function()
		return false 
	end
}

nyarz_yangjieCard = sgs.CreateSkillCard
{
	name = "nyarz_yangjie",
	filter = function(self, targets, to_select, player)
		local qtargets = sgs.PlayerList()
		for _,p in ipairs(targets) do
			qtargets:append(p)
		end
	
		local slash = sgs.Sanguosha:cloneCard("fire_slash", sgs.Card_SuitToBeDecided, -1)
		slash:setSkillName(self:objectName())

		slash:deleteLater()
		return slash and slash:targetFilter(qtargets, to_select, player) and not player:isProhibited(to_select, slash, qtargets)
	end,
	feasible = function(self, targets, player)
		local slash = sgs.Sanguosha:cloneCard("fire_slash", sgs.Card_SuitToBeDecided, -1)
		slash:setSkillName(self:objectName())
		slash:deleteLater()
		local qtargets = sgs.PlayerList()
		for _,p in ipairs(targets) do
			qtargets:append(p)
		end
		return slash and slash:targetsFeasible(qtargets, player)
	end,
	on_validate = function(self, cardUse)
		local source = cardUse.from
		local room = source:getRoom()

		local slash = sgs.Sanguosha:cloneCard("fire_slash", sgs.Card_SuitToBeDecided, -1)
		slash:setSkillName("_nyarz_yangjie")
		room:setCardFlag(slash, "RemoveFromHistory")
		local tag = {}
		for _,p in sgs.qlist(cardUse.to) do
			table.insert(tag, p:objectName())
		end
		slash:setTag("nyarz_yangjietargets", sgs.QVariant(table.concat(tag, "+")))
		
		return slash
	end,
}

nyarz_yangjie = sgs.CreateTriggerSkill{
	name = "nyarz_yangjie",
	events = {sgs.DamageCaused, sgs.EventPhaseStart},
	frequency = sgs.Skill_NotFrequent,
	view_as_skill = nyarz_yangjieVS,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		if event == sgs.EventPhaseStart then
			if player:getPhase() ~= sgs.Player_Play then return false end
			room:askForUseCard(player, "@@nyarz_yangjie", "@nyarz_yangjie")
		end

		if event == sgs.DamageCaused then
			local damage = data:toDamage()
			if damage.chain then return false end
			if not damage.card then return false end
			local tag = damage.card:getTag("nyarz_yangjietargets"):toString():split("+")
			if not tag then return false end
			if table.contains(tag, damage.to:objectName()) then
				local tt = sgs.QVariant()
				tt:setValue(damage.to)
				player:setTag("nyarz_yangjieto", tt)

				local choices = {"damage="..damage.to:getGeneralName()}
				if damage.to:isWounded() then
					table.insert(choices, "recover="..damage.to:getGeneralName())
				end
				local choice = room:askForChoice(player, self:objectName(), table.concat(choices, "+"))

				if string.find(choice, "damage") then
					local log = sgs.LogMessage()
					log.type = "$nyarz_yangjiedamage"
					log.from = player
					log.arg = damage.to:getGeneralName()
					room:sendLog(log)

					local log2 = CreateDamageLog(damage, 1, self:objectName(), true)
					room:sendLog(log2)
					damage.damage = damage.damage + 1
					data:setValue(damage)
				else
					local log = sgs.LogMessage()
					log.type = "$nyarz_yangjierecover"
					log.from = player
					log.arg = damage.to:getGeneralName()
					room:sendLog(log)

					room:recover(damage.to, sgs.RecoverStruct(player, nil, 1))
					return true
				end
			end
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName())
	end,
}

nyarz_yangjiebuff = sgs.CreateTargetModSkill{
	name = "#nyarz_yangjiebuff",
	residue_func = function(self, from, card)
		if card:getSkillName() == "nyarz_yangjie" then return 1000 end
		return 0
	end,
	distance_limit_func = function(self, from, card)
		if card:getSkillName() == "nyarz_yangjie" then return 1000 end
		return 0
	end,
}

nyarz_juxiang = sgs.CreateTriggerSkill{
	name = "nyarz_juxiang",
	events = {sgs.QuitDying},
	frequency = sgs.Skill_NotFrequent,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		if not player:isAlive() then return false end
		local targets = room:findPlayersBySkillName(self:objectName())
		for _,p in sgs.qlist(targets) do
			if p:getMark("nyarz_juxiang_lun") == 0 and p:objectName() ~= player:objectName() then
				room:setPlayerFlag(player, "nyarz_juxiangtarget")
				local prompt = string.format("dying:%s::%s:", player:getGeneralName(), player:getMaxHp())
				if room:askForSkillInvoke(p, self:objectName(), sgs.QVariant(prompt)) then
					room:broadcastSkillInvoke(self:objectName())
					room:setPlayerFlag(player, "-nyarz_juxiangtarget")
					room:addPlayerMark(p, "nyarz_juxiang_lun")
					p:drawCards(player:getMaxHp())
					room:damage(sgs.DamageStruct(nil, p, player, 1, sgs.DamageStruct_Normal))
				end
				room:setPlayerFlag(player, "-nyarz_juxiangtarget")
			end
			if not player:isAlive() then return false end
		end
	end,
	can_trigger = function(self, target)
		return target 
	end,
}

nyarz_houlu = sgs.CreateTriggerSkill{
	name = "nyarz_houlu",
	events = {sgs.EventPhaseStart, sgs.Damage, sgs.CardUsed, sgs.CardResponded, sgs.Death},
	frequency = sgs.Skill_NotFrequent,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()

		if event == sgs.EventPhaseStart then
			if player:getPhase() ~= sgs.Player_Start then return false end
			local _data = sgs.QVariant()
			_data:setValue(player)
			local targets = room:findPlayersBySkillName(self:objectName())
			for _,p in sgs.qlist(targets) do
				if p:getMark("nyarz_houluused_lun") == 0 and p:isAlive() then
					if room:askForSkillInvoke(p, self:objectName(), _data) then
						room:broadcastSkillInvoke(self:objectName(), 1)
						room:addPlayerMark(p, "nyarz_houluused_lun")
						room:addPlayerMark(player, "&nyarz_houlu-Clear")
						room:addPlayerMark(player, "nyarz_houlufrom"..p:objectName().."-Clear")
						player:drawCards(3)
					end
				end
				if player:isDead() then return false end
			end
		end

		if event == sgs.Damage then
			if player:getMark("&nyarz_houlu-Clear") > 0 then
				room:setPlayerMark(player, "nyarz_houludamage-Clear", 1)
			end
		end

		if event == sgs.Death then
			local target = data:toDeath().who
			if target:objectName() ~= player:objectName() then return false end
			if not player:hasSkill(self:objectName()) then return false end
			for _,p in sgs.qlist(room:getAlivePlayers()) do
				if p:getMark("&nyarz_houlu-Clear") > 0 then
					if p:getMark("nyarz_houlufrom"..player:objectName().."-Clear") > 0 then
						room:removePlayerMark(p, "nyarz_houlufrom"..player:objectName().."-Clear")
						room:removePlayerMark(p, "&nyarz_houlu-Clear")
					end
				end
			end
		end

		if event == sgs.CardUsed or event == sgs.CardResponded then
			if player:getMark("&nyarz_houlu-Clear") == 0 then return false end
			local card = nil
			if event == sgs.CardUsed then
				card = data:toCardUse().card
			elseif event == sgs.CardResponded then
				local response = data:toCardResponse()
				card = response.m_card
			end
			if card:isKindOf("SkillCard") then return false end
			if not card then return false end
			room:addPlayerMark(player, "nyarz_houlunum-Clear")
			if player:getMark("nyarz_houlunum-Clear") >= 2 then
				room:setPlayerMark(player, "nyarz_houlunum-Clear", 0)
				local cant = true
				local targets = room:findPlayersBySkillName(self:objectName())
				for _,p in sgs.qlist(targets) do
					if player:getMark("nyarz_houlufrom"..p:objectName().."-Clear") > 0 then
						room:sendCompulsoryTriggerLog(p, self:objectName(), true)
						if player:getMark("nyarz_houludamage-Clear") == 0 then
							room:broadcastSkillInvoke(self:objectName(), 3)
							room:damage(sgs.DamageStruct(nil, p, player, 1, sgs.DamageStruct_Normal))
							if p:objectName() == player:objectName() then cant = false end
						else
							room:broadcastSkillInvoke(self:objectName(), 2)
						end
						if player:isAlive() then
							player:drawCards(2)
						end
					end
					if player:isDead() then return false end
				end
				if cant and player:isAlive() then
					room:setPlayerMark(player, "nyarz_houludamage-Clear", 0)
				end
			end
		end
	end,
	can_trigger = function(self, target)
		return target 
	end,
}

nyarz_zhujun:addSkill(nyarz_yangjie)
nyarz_zhujun:addSkill(nyarz_yangjieVS)
nyarz_zhujun:addSkill(nyarz_yangjiebuff)
nyarz_zhujun:addSkill(nyarz_juxiang)
nyarz_zhujun:addSkill(nyarz_houlu)
extension:insertRelatedSkills("nyarz_yangjie", "#nyarz_yangjiebuff")

sgs.LoadTranslationTable{
	["nyarz_zhujun"] = "群阴·朱儁",
	["&nyarz_zhujun"] = "朱儁",
	["#nyarz_zhujun"] = "功成师克",
	["designer:nyarz_zhujun"] = "Nyarz",

	["nyarz_yangjie"] = "佯解",
	[":nyarz_yangjie"] = "出牌阶段开始时，你可以视为使用一张无距离和次数限制的【火杀】。\
	此牌对目标造成伤害时，你选择一项：①令此牌伤害+1;②防止此伤害并令其回复一点体力。",
	["nyarz_yangjie:damage"] = "令此牌对%src伤害+1",
	["nyarz_yangjie:recover"] = "防止此伤害并令%src回复一点体力",
	["@nyarz_yangjie"] = "你可以视为使用一张无距离和次数限制的【火杀】",
	["$nyarz_yangjiedamage"] = "%from 选择了 令此牌对 %arg 伤害+1。",
	["$nyarz_yangjierecover"] = "%from 选择了 防止此伤害并令 %arg 回复一点体力。",
	["nyarz_juxiang"] = "拒降",
	[":nyarz_juxiang"] = "每轮限一次，一名其他角色脱离濒死状态时,你可以摸X张牌并对其造成1点伤害。(X为其体力上限)",
	["nyarz_juxiang:dying"] = "你可以发动“拒降”摸 %arg 张牌并对 %src 造成1点伤害",
	["nyarz_houlu"] = "厚禄",
	[":nyarz_houlu"] = "每轮限一次，一名角色的准备阶段，你可以令其摸三张牌。本回合中，以下效果对该角色适用：\
	①每当其使用或打出两张牌，你对其造成1点伤害，然后令其摸两张牌。\
	②在其造成伤害后，防止下一次本技能对其造成的伤害。",

	["$nyarz_yangjie1"] = "全军彻围，待其出城迎敌，再攻敌自散矣！",
	["$nyarz_yangjie2"] = "佯解敌围，而后城外击之，此为易破之道！",
	["$nyarz_juxiang1"] = "今非秦项之际，如若受之，徒增逆意！",
	["$nyarz_juxiang2"] = "兵有形同而势异者，此次乞降断不可受！",
	["$nyarz_houlu1"] = "交汝统领，勿负我望！",
	["$nyarz_houlu2"] = "有功自当行赏，来人呈上！",
	["$nyarz_houlu3"] = "叉出去！罚其二十军杖！",
	["~nyarz_zhujun"] = "郭汜小竖！气煞我也！嗯……",
}