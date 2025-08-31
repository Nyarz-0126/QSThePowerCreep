

nyarz_yangyi = sgs.General(extension, "nyarz_yangyi", "shu", 3, true, false, false)

nyarz_dingcuo = sgs.CreateTriggerSkill{
	name = "nyarz_dingcuo",
	events = {sgs.Damage, sgs.Damaged},
	frequency = sgs.Skill_NotFrequent,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		if room:askForSkillInvoke(player, self:objectName(), sgs.QVariant("draw")) then
			room:broadcastSkillInvoke(self:objectName())
			local ids = player:drawCardsList(2, self:objectName())
			local first = sgs.Sanguosha:getCard(ids:first())
			local second = sgs.Sanguosha:getCard(ids:last())
			if not first:sameColorWith(second) then
				room:askForDiscard(player, self:objectName(), 1, 1, false, false)
				room:addPlayerMark(player, "&nyarz_dingcuo-Clear", 1)
				if player:getMark("&nyarz_dingcuo-Clear") >= player:getMaxHp() and player:isAlive() then
					local log = sgs.LogMessage()
					log.type = "$nyarz_dingcuo_failed"
					log.from = player
					log.arg = self:objectName()
					room:sendLog(log)

					room:setPlayerMark(player, "nyarz_dingcuo_failed-Clear", 1)
					room:setPlayerMark(player, "&nyarz_dingcuo-Clear", 0)

					if player:getHandcardNum() > player:getMaxHp() then
						local n = player:getHandcardNum() - player:getMaxHp()
						room:askForDiscard(player, self:objectName(), n, n, false, false)
					end
				end
			end
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName())
		and target:isAlive() and target:getMark("nyarz_dingcuo_failed-Clear") == 0
	end,
}

nyarz_juanxiaVS = sgs.CreateZeroCardViewAsSkill
{
	name = "nyarz_juanxia",
	response_pattern = "@@nyarz_juanxia",
	view_as = function(self)
		return nyarz_juanxiaCard:clone()
	end,
	enabled_at_play = function(self, player)
		return false
	end
}

nyarz_juanxiaCard = sgs.CreateSkillCard
{
	name = "nyarz_juanxia",
	filter = function(self, targets, to_select, player)
		local qtargets = sgs.PlayerList()
		for _,p in ipairs(targets) do
			qtargets:append(p)
		end
	
		local pattern = player:property("nyarz_juanxia_card"):toString()
		local card = sgs.Sanguosha:cloneCard(pattern, sgs.Card_SuitToBeDecided, -1)
		card:setSkillName("nyarz_juanxia")

		if card:targetFixed() then return false end

		card:deleteLater()
		return card and card:targetFilter(qtargets, to_select, player) and not player:isProhibited(to_select, card, qtargets)
	end,
	feasible = function(self, targets, player)
		local user_string = sgs.Self:property("nyarz_juanxia_card"):toString()
		local use_card = sgs.Sanguosha:cloneCard(user_string, sgs.Card_SuitToBeDecided, -1)
		use_card:setSkillName("nyarz_juanxia")
		use_card:deleteLater()

		local qtargets = sgs.PlayerList()
		for _,p in ipairs(targets) do
			qtargets:append(p)
		end

		if use_card and use_card:canRecast() and #targets == 0 then
			return false
		end

		return use_card and use_card:targetsFeasible(qtargets, player) 
	end,
	on_validate = function(self, cardUse)
		local source = cardUse.from
		local room = source:getRoom()

		local pattern = source:property("nyarz_juanxia_card"):toString()

		local card = sgs.Sanguosha:cloneCard(pattern, sgs.Card_SuitToBeDecided, -1)
		card:setSkillName(self:objectName())

		return card
	end,
}

nyarz_juanxia = sgs.CreateTriggerSkill{
	name = "nyarz_juanxia",
	events = {sgs.Damage, sgs.EventPhaseStart, sgs.TargetConfirmed},
	frequency = sgs.Skill_NotFrequent,
	view_as_skill = nyarz_juanxiaVS,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		if event == sgs.Damage then
			room:addPlayerMark(player, "nyarz_juanxia_damage-Clear", 1)
		end
		if event == sgs.TargetConfirmed then
			local use = data:toCardUse()
			if use.card:getSkillName() == "nyarz_juanxia" and use.from:objectName() == player:objectName() then
				for _,target in sgs.qlist(use.to) do
					if target:objectName() ~= player:objectName() then
						room:addPlayerMark(target, "&nyarz_juanxia-SelfClear", 1)
						room:addPlayerMark(target, "nyarz_juanxia"..player:objectName().."-SelfClear", 1)
					end
				end
			end
		end
		if event == sgs.EventPhaseStart then
			if player:getPhase() ~= sgs.Player_Finish then return false end
			local n = 1 + player:getMark("nyarz_juanxia_damage-Clear")
			if room:askForSkillInvoke(player, self:objectName(), sgs.QVariant("use:"..n), false) then
				local all = {}
				local used = {}
				for _,id in sgs.qlist(sgs.Sanguosha:getRandomCards()) do
					local card = sgs.Sanguosha:getCard(id)
					if card:isNDTrick() and (not table.contains(all, card:objectName())) then
						table.insert(all, card:objectName())
					end
				end

				for i = 1, n, 1 do
					if player:isDead() then return false end
					local choices = {}
					local unable = {}
					for _,name in ipairs(all) do
						local card = sgs.Sanguosha:cloneCard(name, sgs.Card_SuitToBeDecided, -1)
						card:deleteLater()
						if card:isAvailable(player) then
							table.insert(choices, name)
						else
							table.insert(unable, name)
						end
					end
					for _,name in ipairs(used) do
						table.insert(unable, name)
					end
					table.insert(choices, "cancel")

					local choice = room:askForChoice(player, self:objectName(), table.concat(choices, "+"), sgs.QVariant(), table.concat(unable, "+"), nil)
					if choice == "cancel" then return false end
					table.insert(used, choice)
					table.removeOne(all, choice)
					room:setPlayerProperty(player, "nyarz_juanxia_card", sgs.QVariant(choice))
					if not room:askForUseCard(player, "@@nyarz_juanxia", "@nyarz_juanxia:"..choice) then return false end
				end
			end
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName())
		and target:isAlive()
	end,
}

nyarz_juanxia_slash = sgs.CreateTriggerSkill{
	name = "#nyarz_juanxia_slash",
	events = {sgs.EventPhaseStart},
	frequency = sgs.Skill_NotFrequent,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		if player:getMark("&nyarz_juanxia-SelfClear") == 0 then return false end
		for _,p in sgs.qlist(room:getOtherPlayers(player)) do
			if player:getMark("nyarz_juanxia"..p:objectName().."-SelfClear") > 0 then
				local n = player:getMark("nyarz_juanxia"..p:objectName().."-SelfClear")
				local slash = sgs.Sanguosha:cloneCard("slash", sgs.Card_SuitToBeDecided, -1)
				slash:setSkillName("_nyarz_juanxia")
				slash:deleteLater()

				if not player:isProhibited(p, slash) then
					local prompt = string.format("slash:%s::%s:", p:getGeneralName(), n)
					room:setPlayerFlag(p, "nyarz_juanxia_target")
					if room:askForSkillInvoke(player, "nyarz_juanxia", sgs.QVariant(prompt), false) then
						for i = 1, n, 1 do
							local slash = sgs.Sanguosha:cloneCard("slash", sgs.Card_SuitToBeDecided, -1)
							slash:setSkillName("_nyarz_juanxia")
							if not player:isProhibited(p, slash) then
								room:useCard(sgs.CardUseStruct(slash, player, p))
								room:getThread():delay(500)
								if player:isDead() or p:isDead() then break end
							end
						end
					end
					room:setPlayerFlag(p, "-nyarz_juanxia_target")
				end
			end
		end
	end,
	can_trigger = function(self, target)
		return target and target:getPhase() == sgs.Player_Finish
	end,
}

nyarz_yangyi:addSkill(nyarz_dingcuo)
nyarz_yangyi:addSkill(nyarz_juanxia)
nyarz_yangyi:addSkill(nyarz_juanxiaVS)
nyarz_yangyi:addSkill(nyarz_juanxia_slash)
extension:insertRelatedSkills("nyarz_juanxia", "#nyarz_juanxia_slash")

sgs.LoadTranslationTable{
	["nyarz_yangyi"] = "群阴·杨仪",
	["&nyarz_yangyi"] = "杨仪",
	["#nyarz_yangyi"] = "驭雷伏乱",
	["designer:nyarz_yangyi"] = "Nyarz",

	["nyarz_dingcuo"] = "定措",
	[":nyarz_dingcuo"] = "在你造成或受到伤害后，你可以摸两张牌。若这两张牌颜色不同，你弃置一张手牌。\
	若你于一回合内因此技能弃置的牌不小于你的体力上限，你将手牌数弃置至体力上限，然后该技能于本回合内失效。",
	["$nyarz_dingcuo_failed"] = "%from 的技能 %arg 将于本回合内失效",
	["nyarz_dingcuo:draw"] = "你可以发动“定措”摸两张牌",
	["nyarz_juanxia"] = "狷狭",
	[":nyarz_juanxia"] = "结束阶段，你可以视为使用了至多X+1张不同牌名的普通锦囊牌（X为你本回合不因此技能造成伤害的次数）。成为这些牌目标的其他角色可以于其下个结束阶段视为对你使用了等量的【杀】。",
	["nyarz_juanxia:use"] = "你可以发动“狷狭”视为使用了至多%src张不同牌名的普通锦囊牌",
	["nyarz_juanxia:slash"] = "你可以视为对%src使用了%arg张【杀】",
	["@nyarz_juanxia"] = "请使用【%src】",

	["$nyarz_dingcuo1"] = "奋笔墨为锄，茁大汉以壮、慷国士以慨。",
	["$nyarz_dingcuo2"] = "执金戈为尺，定国之方圆、立人之规矩。",
	["$nyarz_juanxia1"] = "放之海内，知我者少、同我者无，可谓高处胜寒。",
	["$nyarz_juanxia2"] = "满堂朱紫，能文者不武，为将者少谋，唯吾兼备。",
	["~nyarz_yangyi"] = "幼主昏聩，群臣无谋，国将亡。",
}