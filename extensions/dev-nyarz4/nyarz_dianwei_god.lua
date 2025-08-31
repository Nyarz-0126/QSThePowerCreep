
nyarz_dianwei_god = sgs.General(extension, "nyarz_dianwei_god", "god", 4, true, false, false)

nyarz_juanjia = sgs.CreateFilterSkill{
	name = "nyarz_juanjia",
	view_filter = function(self, to_select)
		local room = sgs.Sanguosha:currentRoom()
		local place = room:getCardPlace(to_select:getEffectiveId())
		return (to_select:isKindOf("Armor")) and (place == sgs.Player_PlaceHand)
	end,
	view_as = function(self, card)
		local slash = sgs.Sanguosha:cloneCard("slash", card:getSuit(), card:getNumber())
		slash:setSkillName(self:objectName())
		local _card = sgs.Sanguosha:getWrappedCard(card:getId())
		_card:takeOver(slash)
		return _card
	end,
}

nyarz_juanjia_start = sgs.CreateTriggerSkill{
	name = "#nyarz_juanjia_start",
	events = {sgs.GameStart,sgs.DamageCaused},
	frequency = sgs.Skill_Compulsory,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		if event == sgs.GameStart then
			room:sendCompulsoryTriggerLog(player, "nyarz_juanjia", true, true)
			player:throwEquipArea(1)
		end
		if event == sgs.DamageCaused then
			local damage = data:toDamage()
			if damage.card and damage.card:getSkillName() == "nyarz_juanjia" and (not damage.chain) then
				local log = sgs.LogMessage()
				log.type = "$nyarz_juanjia_damage"
				log.from = player
				log.arg = "nyarz_juanjia"
				log.arg2 = damage.damage
				log.arg3 = damage.damage + 1
				room:sendLog(log)
				damage.damage = damage.damage + 1
				data:setValue(damage)
			end
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName())
	end,
}

nyarz_juanjia_buff = sgs.CreateTargetModSkill{
	name = "#nyarz_juanjia_buff",
	residue_func = function(self, from, card)
		if card:getSkillName() == "nyarz_juanjia" then return 1000 end
		return 0
	end,
	distance_limit_func = function(self, from, card)
		if card:getSkillName() == "nyarz_juanjia" then return 1000 end
		return 0
	end,
}

nyarz_qiexie = sgs.CreateTriggerSkill{
	name = "nyarz_qiexie",
	events = {sgs.EventPhaseStart},
	frequency = sgs.Skill_Compulsory,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		if player:getPhase() ~= sgs.Player_Start then return false end
		local skills = player:getTag("nyarz_qiexie_skills"):toString():split("+")
		local n = 3
		if #skills > 0 then
			for _,skill in ipairs(skills) do
				if player:hasSkill(skill) then
					n = n - 1
				end
			end
			if n <= 0 then return false end
		else
			skills = {}
		end
		room:sendCompulsoryTriggerLog(player, self:objectName(), true, true)

		local allnames = sgs.Sanguosha:getLimitedGeneralNames()
		local max = 5
		local count = #allnames
		local choices = {}
		while(max > 0)do
			local index = math.random(1,count)
			local selected = allnames[index]
			allnames[selected] = nil
			selected = sgs.Sanguosha:getGeneral(selected)
			local skill = selected:getVisibleSkillList()
			for _,sk in sgs.qlist(skill) do
				if not player:hasSkill(sk:objectName()) then
					local translation = sgs.Sanguosha:translate(":"..sk:objectName())
					if string.find(translation,"【杀】") or string.find(translation,"【火杀】") or string.find(translation,"【雷杀】") or string.find(translation,"【冰杀】") then
					--or string.find(translation,"[杀]") or string.find(translation,"[火杀]") or string.find(translation,"[雷杀]") or string.find(translation,"[冰杀]") then
						table.insert(choices,sk:objectName())
						max = max - 1
					end
				end
				if max <= 0 then break end
			end
		end
		table.insert(choices, "cancel")

		local new_skills = {}
		local can = math.min(n,2)
		for i = 1, can, 1 do
			local choice = room:askForChoice(player, self:objectName(), table.concat(choices, "+"), sgs.QVariant(), table.concat(new_skills, "+"))
			if choice == "cancel" then break end
			table.insert(new_skills, choice)
			table.removeOne(choices, choice)
		end
		if #new_skills > 0 then
			for _,sk in ipairs(new_skills) do
				room:acquireSkill(player, sk, true)
			end
		end
		for _,skill in ipairs(skills) do
			if player:hasSkill(skill) then
				table.insert(new_skills, skill)
			end
		end
		player:setTag("nyarz_qiexie_skills", sgs.QVariant(table.concat(new_skills,"+")))
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName())
	end,
}

nyarz_cuijue = sgs.CreateZeroCardViewAsSkill
{
	name = "nyarz_cuijue",
	view_as = function(self)
		return nyarz_cuijueCard:clone()
	end,
	enabled_at_play = function(self, player)
		return player:getMark("nyarz_cuijue-Clear") == 0
	end
}

nyarz_cuijueCard = sgs.CreateSkillCard
{
	name = "nyarz_cuijue",
	filter = function(self, targets, to_select)
		return #targets == 0 and sgs.Self:inMyAttackRange(to_select) 
		and to_select:getMark("nyarz_cuijue_"..sgs.Self:objectName().."-Clear") == 0
	end,
	on_effect = function(self, effect)
		local room = effect.from:getRoom()
		local skills = effect.from:getVisibleSkillList()
		local choices = {}
		for _,skill in sgs.qlist(skills) do
			if not skill:isAttachedLordSkill() then
				table.insert(choices, skill:objectName())
			end
		end
		local choice = room:askForChoice(effect.from, self:objectName(), table.concat(choices, "+"))
		room:detachSkillFromPlayer(effect.from, choice)
		local translation = sgs.Sanguosha:translate(":"..choice)
		if string.find(translation,"【杀】") or string.find(translation,"【火杀】") 
		or string.find(translation,"【雷杀】") or string.find(translation,"【冰杀】") then
			effect.from:drawCards(2, self:objectName())
		else room:setPlayerMark(effect.from, "nyarz_cuijue-Clear", 1) end

		room:setPlayerMark(effect.to, "nyarz_cuijue_"..effect.from:objectName().."-Clear", 1)
		room:damage(sgs.DamageStruct(self:objectName(), effect.from, effect.to, 1, sgs.DamageStruct_Normal))
	end
}

nyarz_dianwei_god:addSkill(nyarz_juanjia)
nyarz_dianwei_god:addSkill(nyarz_juanjia_start)
nyarz_dianwei_god:addSkill(nyarz_juanjia_buff)
nyarz_dianwei_god:addSkill(nyarz_qiexie)
nyarz_dianwei_god:addSkill(nyarz_cuijue)
extension:insertRelatedSkills("nyarz_juanjia","#nyarz_juanjia_buff")
extension:insertRelatedSkills("nyarz_juanjia","#nyarz_juanjia_start")

sgs.LoadTranslationTable{
	["nyarz_dianwei_god"] = "群阴·神典韦",
	["&nyarz_dianwei_god"] = "典韦",
	["#nyarz_dianwei_god"] = "古之恶来",
	["designer:nyarz_dianwei_god"] = "Nyarz",

	["nyarz_juanjia"] = "捐甲",
	[":nyarz_juanjia"] = "锁定技，游戏开始时，你废除防具栏。你手牌中的防具牌均视为无距离和次数限制且伤害+1的【杀】。",
	["$nyarz_juanjia_damage"] = "%from 造成的伤害因 %arg 的效果由 %arg2 点增加到了 %arg3 点",
	["nyarz_qiexie"] = "挈挾",
	[":nyarz_qiexie"] = "锁定技，准备阶段，你从五个与【杀】有关的技能中选择至多两个获得，你至多同时拥有3个以此法获得的技能。",
	["nyarz_cuijue"] = "摧决",
	[":nyarz_cuijue"] = "出牌阶段，你可以失去一个技能并指定攻击范围内的一名本回合未以此法选择过的角色，你对其造成1点伤害。若你失去的技能与【杀】无关，此技能直到回合结束失效，否则你摸两张牌。",

	["$nyarz_juanjia1"] = "捐甲",
	["$nyarz_juanjia2"] = "捐甲",
	["$nyarz_qiexie1"] = "挈挾",
	["$nyarz_qiexie2"] = "挈挾",
	["$nyarz_cuijue1"] = "摧决",
	["$nyarz_cuijue2"] = "摧决",
	["~nyarz_dianwei_god"] = "群阴·神典韦",
}