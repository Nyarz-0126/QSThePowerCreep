
nyarz_dengai_god = sgs.General(extension, "nyarz_dengai_god", "god", 4, true, false, false)

nyarz_tuoyu = sgs.CreateTriggerSkill{
	name = "nyarz_tuoyu",
	events = {sgs.CardUsed,sgs.CardResponded},
	frequency = sgs.Skill_Compulsory,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		if event == sgs.CardUsed or event == sgs.CardResponded then
			if player:getMark("nyarz_tuoyu_expand") == 0 then return false end
			local card = nil
			if event == sgs.CardUsed then
				card = data:toCardUse().card
			else
				local response = data:toCardResponse()
				if response.m_isUse then card = response.m_card end
			end
			if (not card) or card:isKindOf("SkillCard") then return false end

			local all = {"nyarz_tuoyu_fengtian","nyarz_tuoyu_qingqu","nyarz_tuoyu_junshan"}
			local choices = {}
			for _,choice in ipairs(all) do
				if player:getMark(choice) > 0 then
					table.insert(choices, choice)
				end
			end
			local _data = sgs.QVariant()
			_data:setValue(card)
			local choice = room:askForChoice(player, self:objectName(), table.concat(choices,"+"), _data)
			room:broadcastSkillInvoke(self:objectName())
			
			local log = sgs.LogMessage()
			log.type = "$nyarz_tuoyu_effect"
			log.from = player
			log.arg = choice
			log.card_str = card:toString()
			room:sendLog(log)

			if choice == "nyarz_tuoyu_fengtian" then
				room:setCardFlag(card, "nyarz_tuoyu_fengtian")
				if card:isKindOf("Analeptic") and player:getHp() >= 1 then
					local ana = player:getMark("drank")
					ana = ana + 1
					room:setPlayerMark(player, "drank", ana)
				end
			elseif choice == "nyarz_tuoyu_qingqu" then
				room:addPlayerHistory(player, card:getClassName(), -1)
			elseif choice == "nyarz_tuoyu_junshan" then
				if event == sgs.CardUsed then
					local use = data:toCardUse()
					local no_respond_list = use.no_respond_list
					table.insert(no_respond_list, "_ALL_TARGETS")
					use.no_respond_list = no_respond_list
					data:setValue(use)
				end
			end
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName()) and target:isAlive()
	end,
}

nyarz_tuoyu_buff = sgs.CreateTriggerSkill{
	name = "#nyarz_tuoyu_buff",
	events = {sgs.DamageCaused,sgs.PreHpRecover},
	frequency = sgs.Skill_Compulsory,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		if event == sgs.DamageCaused then
			local damage = data:toDamage()
			if damage.chain then return false end
			if damage.card and damage.card:hasFlag("nyarz_tuoyu_fengtian") then
				local log = sgs.LogMessage()
				log.type = "$nyarz_tuoyu_buff"
				log.from = damage.from
				log.arg = "nyarz_tuoyu_damage"
				log.arg2 = "nyarz_tuoyu"
				log.arg3 = damage.damage
				log.arg4 = damage.damage + 1
				room:sendLog(log)

				damage.damage = damage.damage + 1
				data:setValue(damage)
			end
		end

		if event == sgs.PreHpRecover then
			local recover = data:toRecover()
			if recover.card and recover.card:hasFlag("nyarz_tuoyu_fengtian") then
				local log = sgs.LogMessage()
				log.type = "$nyarz_tuoyu_buff"
				log.from = recover.from
				log.arg = "nyarz_tuoyu_recover"
				log.arg2 = "nyarz_tuoyu"
				log.arg3 = recover.recover
				log.arg4 = recover.recover + 1
				room:sendLog(log)

				recover.recover = recover.recover + 1
				data:setValue(recover)
			end
		end
	end,
	can_trigger = function(self, target)
		return target 
	end,
}

nyarz_tuoyu_distance = sgs.CreateTargetModSkill{
	name = "#nyarz_tuoyu_distance",
	pattern = ".",
	distance_limit_func = function(self, from, card)
		if from:getMark("nyarz_tuoyu_expand") >= 3 then return 1000 end
		return 0
	end,
}

nyarz_xianjin = sgs.CreateTriggerSkill{
	name = "nyarz_xianjin",
	events = {sgs.Damage,sgs.Damaged},
	frequency = sgs.Skill_Compulsory,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		if event == sgs.Damage or event == sgs.Damaged then
			local n = data:toDamage().damage
			room:addPlayerMark(player, "&nyarz_xianjin", n)
			local first = true
			while(player:getMark("&nyarz_xianjin") >= 2) do
				room:sendCompulsoryTriggerLog(player, self:objectName(), true)
				room:removePlayerMark(player, "&nyarz_xianjin", 2)
				if first then
					room:broadcastSkillInvoke(self:objectName())
					if player:getMark("nyarz_tuoyu_expand") >= 3 then
						first = false
					else
						local all = {"nyarz_tuoyu_fengtian","nyarz_tuoyu_qingqu","nyarz_tuoyu_junshan"}
						local choices = {}
						for _,choice in ipairs(all) do
							if player:getMark(choice) == 0 then
								table.insert(choices, choice)
							end
						end

						local choice = room:askForChoice(player, self:objectName(), table.concat(choices,"+"), sgs.QVariant())
						room:setPlayerMark(player, choice, 1)
						room:addPlayerMark(player, "nyarz_tuoyu_expand", 1)

						local log = sgs.LogMessage()
						log.type = "$nyarz_tuoyu_expand_choice"
						log.from = player
						log.arg = choice
						room:sendLog(log)
					end
				end
				player:drawCards(1, self:objectName())
				if player:isDead() then return false end
			end
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName())
	end,
}

nyarz_qijin = sgs.CreateTriggerSkill{
	name = "nyarz_qijin",
	events = {sgs.EventPhaseStart},
	frequency = sgs.Skill_Wake,
	waked_skills = "nyarz_cuixin",
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		if player:getPhase() ~= sgs.Player_NotActive then return false end

		local target = nil
		for _,p in sgs.qlist(room:findPlayersBySkillName(self:objectName())) do
			if  p:getMark("nyarz_qijin_wake") == 0 then
				if p:canWake(self:objectName()) or p:getMark("nyarz_tuoyu_expand") >= 3 then
					target = p
					break
				end
			end
		end
		if target then
			room:sendCompulsoryTriggerLog(target, self:objectName(), true, true)
			room:notifySkillInvoked(target, self:objectName())
			room:loseMaxHp(target, 1)
			room:setPlayerMark(target, "nyarz_qijin_wake", 1)
			room:acquireSkill(target, "nyarz_cuixin", true)

			local swap = room:askForPlayerChosen(target, room:getOtherPlayers(target), self:objectName(), "@nyarz_qijin", true, true)
			if swap then room:swapSeat(target, swap) end

			local log = sgs.LogMessage()
			log.type = "$nyarz_qijin_wake"
			log.from = target
			log.arg = self:objectName()
			room:sendLog(log)

			target:gainAnExtraTurn()
		end
	end,
	can_trigger = function(self, target)
		return target ~= nil
	end,
}

nyarz_cuixin = sgs.CreateTriggerSkill{
	name = "nyarz_cuixin",
	events = {sgs.TargetConfirmed},
	frequency = sgs.Skill_NotFrequent,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		local use = data:toCardUse()
		if use.from:objectName() ~= player:objectName() then return false end
		if (not use.to:contains(player)) and use.to:length() == 1 then
			local _data = sgs.QVariant()
			for _,p in sgs.qlist(use.to) do
				if (not p:isNude()) then
					_data:setValue(p)
					if room:askForSkillInvoke(player, self:objectName(), _data) then
						room:broadcastSkillInvoke(self:objectName())
						local card = room:askForCardChosen(player, p, "he", self:objectName(), true)
						room:obtainCard(player, card, false)
					end
				end
			end
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName())
	end,
}

nyarz_dengai_god:addSkill(nyarz_tuoyu)
nyarz_dengai_god:addSkill(nyarz_tuoyu_buff)
nyarz_dengai_god:addSkill(nyarz_tuoyu_distance)
nyarz_dengai_god:addSkill(nyarz_xianjin)
nyarz_dengai_god:addSkill(nyarz_qijin)
extension:insertRelatedSkills("nyarz_tuoyu","#nyarz_tuoyu_buff")
extension:insertRelatedSkills("nyarz_xianjin","#nyarz_tuoyu_distance")
if not sgs.Sanguosha:getSkill("nyarz_cuixin") then skills:append(nyarz_cuixin) end

sgs.LoadTranslationTable{
	["nyarz_dengai_god"] = "群阴·神邓艾",
	["&nyarz_dengai_god"] = "邓艾",
	["#nyarz_dengai_god"] = "神兵天降",
	["designer:nyarz_dengai_god"] = "Nyarz",

	["nyarz_tuoyu"] = "拓域",
	[":nyarz_tuoyu"] = "锁定技，当你使用一张牌时，须选择以下一项已解锁的效果执行（初始均未解锁）：①丰田：伤害值和回复量+1；②清渠：此牌不计入次数限制；③峻山：此牌不可被响应。",
	["$nyarz_tuoyu_expand_choice"] = "%from 选择了解锁 %arg",
	["$nyarz_tuoyu_effect"] = "%from 为使用的 %card 选择了效果 %arg",
	["$nyarz_tuoyu_buff"] = "%from 造成的 %arg 效果因 %arg2 由 %arg3 点增加到了 %arg4 点",
	["nyarz_tuoyu_fengtian"] = "丰田：伤害值和回复量+1",
	["nyarz_tuoyu_qingqu"] = "清渠：此牌不计入次数限制",
	["nyarz_tuoyu_junshan"] = "峻山：此牌不可被响应",
	["nyarz_tuoyu_recover"] = "治疗",
	["nyarz_tuoyu_damage"] = "伤害",
	["nyarz_xianjin"] = "险进",
	[":nyarz_xianjin"] = "每当你造成或受到共计2点伤害时，你解锁一项“拓域”未解锁的效果并摸一张牌。若均已解锁，你使用牌无距离限制。",
	["nyarz_qijin"] = "奇径",
	[":nyarz_qijin"] = "觉醒技，每个回合结束时，若你已解锁“拓域”的全部效果，你减一点体力上限并获得“摧心”，然后你可以与一名其他角色交换座次，最后你执行一个额外的回合。",
	["$nyarz_qijin_wake"] = "%from 因 %arg 的效果将执行一个额外的回合",
	["@nyarz_qijin"] = "你可以与一名其他角色交换座次",
	["nyarz_cuixin"] = "摧心",
	[":nyarz_cuixin"] = "在你使用牌仅指定一名其他角色为目标时，你可以观看其手牌并获得该角色一张牌。",

	["$nyarz_tuoyu1"] = "拓域",
	["$nyarz_tuoyu2"] = "拓域",
	["$nyarz_xianjin1"] = "险进",
	["$nyarz_xianjin2"] = "险进",
	["$nyarz_qijin1"] = "奇径",
	["$nyarz_qijin2"] = "奇径",
	["$nyarz_cuixin1"] = "摧心",
	["$nyarz_cuixin2"] = "摧心",
	["~nyarz_dengai_god"] = "群阴·神邓艾",
}