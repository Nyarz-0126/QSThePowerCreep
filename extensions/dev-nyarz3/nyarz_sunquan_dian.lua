-- 典孙权
nyarz_sunquan_dian = sgs.General(extension, "nyarz_sunquan_dian", "wei", 4, true, false, false)

nyarz_yingfu = sgs.CreateTriggerSkill{
	name = "nyarz_yingfu",
	events = {sgs.EventPhaseStart, sgs.TargetConfirmed},
	frequency = sgs.Skill_NotFrequent,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		if event == sgs.EventPhaseStart then
			if player:getPhase() == sgs.Player_RoundStart then
				room:setPlayerMark(player, "&nyarz_yingfu", 0)
			end

			if player:getPhase() == sgs.Player_Start then
				if player:getHandcardNum() >= 10 then return false end
				room:sendCompulsoryTriggerLog(player, self:objectName(), true, true, 1)
				local n = 10 - player:getHandcardNum()
				local obtain = sgs.Sanguosha:cloneCard("jink", sgs.Card_SuitToBeDecided, -1)
				for _,id in sgs.qlist(room:getDrawPile()) do
					obtain:addSubcard(sgs.Sanguosha:getCard(id))
					n = n - 1
					if n <= 0 then break end
				end
				room:obtainCard(player, obtain, false)
				room:ignoreCards(player, obtain:getSubcards())
				for _,id in sgs.qlist(obtain:getSubcards()) do
					if room:getCardOwner(id):objectName() == player:objectName() then
						room:setCardTip(id,"nyarz_yingfu")
					end
				end
				obtain:deleteLater()
			end

			if player:getPhase() == sgs.Player_NotActive then
				for _,card in sgs.qlist(player:getHandcards()) do
					room:setCardTip(card:getId(),"-nyarz_yingfu")
				end
			end
		end

		if event == sgs.TargetConfirmed then
			if player:getMark("&nyarz_yingfu") > 0 then return false end
			local use = data:toCardUse()
			if use.to:length() ~= 1 then return false end
			local target = nil
			if use.from:objectName() == player:objectName() then
				target = use.to:first()
			else
				target = use.from
				if not use.to:contains(player) then return false end
			end
			if target:getHandcardNum() < player:getHandcardNum() then
				room:sendCompulsoryTriggerLog(player, self:objectName(), true, true, 2)
				local n = 0
				local give = sgs.Sanguosha:cloneCard("jink", sgs.Card_SuitToBeDecided, -1)
				for _,card in sgs.qlist(player:getHandcards()) do
					if card:isDamageCard() then
						give:addSubcard(card)
						n = n + 1
					end
				end
				local choices = "give="..target:getGeneralName().."+all="..target:getGeneralName().."="..target:getKingdom()
				
				room:setPlayerMark(player, "nyarz_yingfucards", n)
				local _data = sgs.QVariant()
				_data:setValue(target)

				local choice = room:askForChoice(player, self:objectName(), choices, _data)
				if string.find(choice, "give") then
					local exchange = room:askForExchange(player, self:objectName(), 1, 1, false, "@nyarz_yingfu:"..target:getGeneralName(), false)
					room:giveCard(player, target, exchange, self:objectName(), false)
					room:addPlayerHistory(use.from, use.card:getClassName(), -1)
				end
				if string.find(choice, "all") then
					if player:getKingdom() ~= target:getKingdom() then
						local log = sgs.LogMessage()
						log.type = "#ChangeKingdom2"
						log.from = player
						log.arg = player:getKingdom()
						log.arg2 = target:getKingdom()
						room:sendLog(log)
						room:setPlayerProperty(player, "kingdom", sgs.QVariant(target:getKingdom()))
					end

					if give:subcardsLength() > 0 then
						room:giveCard(player, target, give, self:objectName(), true)
					end
					room:setPlayerMark(player, "&nyarz_yingfu", 1)
				end
				give:deleteLater()
			end
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName())
	end,
}

nyarz_fengshao = sgs.CreateTriggerSkill{
	name = "nyarz_fengshao",
	events = {sgs.CardsMoveOneTime},
	frequency = sgs.Skill_Compulsory,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		local move = data:toMoveOneTime()
		if move.from and move.from:objectName() == player:objectName() and move.from_places:contains(sgs.Player_PlaceHand)
		and move.to and move.to:objectName() ~= player:objectName() and move.to_place == sgs.Player_PlaceHand then
			room:sendCompulsoryTriggerLog(player, self:objectName(), true, true)
			room:addPlayerMark(player, "nyarz_fengshao-Clear")
			local targets = sgs.SPlayerList()
			for _,p in sgs.qlist(room:getAlivePlayers()) do
				if p:getKingdom() == player:getKingdom() then
					targets:append(p)
				end
			end
			local target = room:askForPlayerChosen(player, targets, self:objectName(), "@nyarz_fengshao:"..player:getKingdom(), false, true)
			local choices 
			if target:getMark("nyarz_fengshaofrom"..player:objectName().."-Clear") > 0 then
				choices = "recover="..target:getGeneralName().."+renew="..target:getGeneralName()
			else
				choices = "damage="..target:getGeneralName().."+turn="..target:getGeneralName()
			end

			local _data = sgs.QVariant()
			_data:setValue(target)

			local choice = room:askForChoice(player, self:objectName(), choices, _data)
			room:addPlayerMark(target, "nyarz_fengshaofrom"..player:objectName().."-Clear")
			if string.find(choice, "recover") then
				if target:isWounded() then
					room:recover(target, sgs.RecoverStruct(player, nil, 2))
				end
			elseif string.find(choice, "renew") then
				if not target:faceUp() then
					target:turnOver()
				end
				if target:isChained() then
					target:setChained(false)
				end
			elseif string.find(choice, "damage") then
				room:damage(sgs.DamageStruct(nil, player, target, 1, sgs.DamageStruct_Fire))
			elseif string.find(choice, "turn") then
				target:turnOver()
				target:drawCards(2)
			end
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName()) and target:getMark("nyarz_fengshao-Clear") < 2
	end,
}

dianchange = sgs.CreateZeroCardViewAsSkill
{
	name = "dianchange&",
	frequency = sgs.Skill_Limited,
	view_as = function(self)
		return dianchangeCard:clone()
	end,
	enabled_at_play = function(self, player)
		return player:hasSkill("nyarz_yingfu") or player:hasSkill("nyarz_fengshao")
	end
}

dianchangeCard = sgs.CreateSkillCard
{
	name = "dianchange",
	target_fixed = true,
	on_use = function(self, room, source, targets)
		local room = source:getRoom()
		if source:getKingdom() ~= "wu" then
			local log = sgs.LogMessage()
			log.type = "#ChangeKingdom2"
			log.from = source
			log.arg = source:getKingdom()
			log.arg2 = "wu"
			room:sendLog(log)
			room:setPlayerProperty(source, "kingdom", sgs.QVariant("wu"))
		end
		if source:hasSkill("nyarz_yingfu") then
			room:detachSkillFromPlayer(source, "nyarz_yingfu")
			room:acquireSkill(source, "nyarz_shiwan", true)
		end
		if source:hasSkill("nyarz_fengshao") then
			room:detachSkillFromPlayer(source, "nyarz_fengshao")
			room:acquireSkill(source, "nyarz_fengshaoori", true)
		end
	end
}

nyarz_shiwan = sgs.CreateTriggerSkill{
	name = "nyarz_shiwan",
	events = {sgs.EventPhaseStart},
	frequency = sgs.Skill_Compulsory,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		room:sendCompulsoryTriggerLog(player, "nyarz_yingfu", true, true)
		player:drawCards(10)

		local give = sgs.Sanguosha:cloneCard("jink", sgs.Card_SuitToBeDecided, -1)
		for _,card in sgs.qlist(player:getHandcards()) do
			if card:isDamageCard() then
				give:addSubcard(card)
			end
		end

		if give:subcardsLength() == 0 then
			local log = sgs.LogMessage()
			log.type = "$nyarz_shiwannotcard"
			log.from = player
			room:sendLog(log)
			give:deleteLater()
			return false 
		end

		local targets = sgs.SPlayerList()
		for _,p in sgs.qlist(room:getAlivePlayers()) do
			if p:getKingdom() == "wei" then
				targets:append(p)
			end
		end
		if targets:length() == 0 then
			local log = sgs.LogMessage()
			log.type = "$nyarz_shiwannottarget"
			room:sendLog(log)
			give:deleteLater()
			return false 
		end

		local target = room:askForPlayerChosen(player, targets, self:objectName(), "@nyarz_shiwan:"..give:subcardsLength(), false, true)
		room:getThread():delay(500)
		if target:objectName() ~= player:objectName() then
			room:obtainCard(target, give, true)
		end
		give:deleteLater()
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName()) and target:getPhase() == sgs.Player_Start
	end,
}

nyarz_fengshaoori = sgs.CreateTriggerSkill{
	name = "nyarz_fengshaoori",
	events = {sgs.CardsMoveOneTime, sgs.Damaged},
	frequency = sgs.Skill_Compulsory,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		if event == sgs.CardsMoveOneTime then
			if player:getMark("diandamage_lun") > 0 and player:getMark("dianrecover_lun") > 0 then return false end
			local move = data:toMoveOneTime()
			if move.from and move.from:objectName() == player:objectName() and move.from_places:contains(sgs.Player_PlaceHand) then
				room:sendCompulsoryTriggerLog(player, "nyarz_fengshao", true, true)
				local targets = sgs.SPlayerList()
				for _,p in sgs.qlist(room:getAlivePlayers()) do
					if p:getKingdom() == "wu" then
						targets:append(p)
					end
				end
				if targets:length() == 0 then
					local log = sgs.LogMessage()
					log.type = "$nyarz_fengshaoorinottarget"
					room:sendLog(log)
					return false
				end
				local target = room:askForPlayerChosen(player, targets, self:objectName(), "@nyarz_fengshaoori:dianfirst", false, true)
				local choices = {}
				if player:getMark("diandamage_lun") == 0 then
					table.insert(choices, "damage="..target:getGeneralName())
				end
				if player:getMark("dianrecover_lun") == 0 then
					table.insert(choices, "recover="..target:getGeneralName())
				end
				local choice = room:askForChoice(player, self:objectName(), table.concat(choices, "+"))
				if string.find(choice, "damage") then
					player:addMark("diandamage_lun")
					room:damage(sgs.DamageStruct(nil, player, target, 1, sgs.DamageStruct_Fire))
				elseif string.find(choice, "recover") then
					player:addMark("dianrecover_lun")
					room:recover(target, sgs.RecoverStruct(player, nil, 1))
				end
			end
		end
		if event == sgs.Damaged then
			if player:getMark("dianturn_lun") > 0 and player:getMark("dianback_lun") > 0 then return false end
			room:getThread():delay(500)
			room:sendCompulsoryTriggerLog(player, "nyarz_fengshao", true, true)
			local targets = sgs.SPlayerList()
			for _,p in sgs.qlist(room:getAlivePlayers()) do
				if p:getKingdom() == "wu" then
					targets:append(p)
				end
			end
			if targets:length() == 0 then
				local log = sgs.LogMessage()
				log.type = "$nyarz_fengshaoorinottarget"
				room:sendLog(log)
				return false
			end
			local target = room:askForPlayerChosen(player, targets, self:objectName(), "@nyarz_fengshaoori:diansecond", false, true)
			local choices = {}
			if player:getMark("dianturn_lun") == 0 then
				table.insert(choices, "turn="..target:getGeneralName())
			end
			if player:getMark("dianback_lun") == 0 then
				table.insert(choices, "back="..target:getGeneralName())
			end
			local choice = room:askForChoice(player, self:objectName(), table.concat(choices, "+"))
			if string.find(choice, "turn") then
				player:addMark("dianturn_lun")
				target:turnOver()
			elseif string.find(choice, "back") then
				player:addMark("dianback_lun")
				if not target:faceUp() then
					target:turnOver()
				end
				if target:isChained() then
					target:setChained(false)
				end
			end
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName())
	end,
}

nyarz_sunquan_dian:addSkill(nyarz_yingfu)
nyarz_sunquan_dian:addSkill(nyarz_fengshao)
nyarz_sunquan_dian:addSkill(dianchange)
if not sgs.Sanguosha:getSkill("nyarz_shiwan") then skills:append(nyarz_shiwan) end
if not sgs.Sanguosha:getSkill("nyarz_fengshaoori") then skills:append(nyarz_fengshaoori) end

sgs.LoadTranslationTable{
	["nyarz_sunquan_dian"] = "群阴·典孙权",
	["&nyarz_sunquan_dian"] = "典孙权",
	["#nyarz_sunquan_dian"] = "大魏吴王",
	["designer:nyarz_sunquan_dian"] = "Nyarz",

	["nyarz_yingfu"] = "影附",
	[":nyarz_yingfu"] = "锁定技，准备阶段，你将手牌摸至10张。以此法获得的牌不计入本回合手牌上限。\
	当你使用牌指定唯一目标后或成为牌的唯一目标后，若对方手牌数小于你，你须执行一项：\
	①交给其一张手牌，令此牌不计入次数限制。\
	②将势力调整至与其相同，然后你交给其手牌中的所有伤害类牌，此技能失效直到你的下个回合开始。",
	["nyarz_yingfu:give"] = "交给%src一张手牌",
	["nyarz_yingfu:all"] = "调整为%arg势力并交给%src所有伤害类牌",
	["@nyarz_yingfu"] = "请交给 %src 一张手牌",
	["nyarz_fengshao"] = "封烧",
	[":nyarz_fengshao"] = "锁定技，每回合限两次，其他角色获得你的手牌后，你须选择一名与你势力相同的角色，然后执行一项：\
	①对其造成1点火焰伤害。若其本回合内成为过此技能的目标，改为回复2点体力。\
	②令其翻面并摸两张牌。若其本回合内成为过此技能的目标，改为复原武将牌。",
	["@nyarz_fengshao"] = "请选择一名 %src 势力角色",
	["nyarz_fengshao:recover"] = "令%src回复2点体力",
	["nyarz_fengshao:renew"] = "令%src复原武将牌",
	["nyarz_fengshao:damage"] = "对%src造成1点火焰伤害",
	["nyarz_fengshao:turn"] = "令%src翻面并摸两张牌",
	["dianchange"] = "切换",
	[":dianchange"] = "限定技，你将失去“影附”和“封烧”，获得“原-十万”和“原-封烧”,随后你将势力转换为“吴”。",
	----彩蛋----
	["$nyarz_shiwannotcard"] = "%from 手中没有伤害类牌。",
	["$nyarz_shiwannottarget"] = "场上没有魏势力角色。",
	["nyarz_shiwan"] = "十万",
	[":nyarz_shiwan"] = "锁定技，准备阶段，你摸10张牌，然后你须将手牌中的伤害类牌交给一名魏势力角色。",
	["@nyarz_shiwan"] = "你须将手牌中的伤害类牌交给其中一名魏势力角色(共%src张)",
	["nyarz_fengshaoori"] = "封烧",
	[":nyarz_fengshaoori"] = "锁定技，每轮每项各限一次，当你失去手牌时，你须选择一名吴势力角色，然后：①对其造成1点火焰伤害；②令其回复1点体力。\
	当你受到伤害后，你须选择一名吴势力角色，然后：①令其翻面。；②令其复原武将牌。",
	["@nyarz_fengshaoori"] = "你选择一名吴势力角色 %src",
	["dianfirst"] = "对其造成1点火焰伤害或令其回复1点体力",
	["diansecond"] = "令其翻面或复原武将牌",
	["$nyarz_fengshaoorinottarget"] = "场上没有吴势力角色",
	["nyarz_fengshaoori:damage"] = "对%src造成1点火焰伤害",
	["nyarz_fengshaoori:recover"] = "令%src回复1点体力",
	["nyarz_fengshaoori:turn"] = "令%src翻面",
	["nyarz_fengshaoori:back"] = "令%src复原武将牌",
}
