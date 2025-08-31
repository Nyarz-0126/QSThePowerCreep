-- 武诸葛亮
nyarz_zhugeliang_wu = sgs.General(extension, "nyarz_zhugeliang_wu", "shu", 7, true, false, false, 4)

nyarz_jingcui = sgs.CreateTriggerSkill{
	name = "nyarz_jingcui",
	events = {sgs.DrawNCards, sgs.EventPhaseStart},
	frequency = sgs.Skill_Compulsory,
	on_trigger = function(self, event, player, data, room)
		if event == sgs.EventPhaseStart then
			if player:getPhase() ~= sgs.Player_Start then return false end
			local n = 0
			for _,id in sgs.qlist(room:getDrawPile()) do
				local card = sgs.Sanguosha:getCard(id)
				if card:getNumber() == 7 then
					n = n + 1
				end
			end
			room:sendCompulsoryTriggerLog(player, self:objectName())
			room:broadcastSkillInvoke(self:objectName())
			
			local log = sgs.LogMessage()
			log.type = "$nyarz_jingcuicount"
			log.arg = n
			room:sendLog(log)

			n = math.min(n, player:getMaxHp())
			if player:getHp() < n then
				room:setPlayerProperty(player, "hp", sgs.QVariant(n))
			end
			local card_ids = room:getNCards(player:getHp())
			room:askForGuanxing(player, card_ids)
		elseif event == sgs.DrawNCards then
			local draw = data:toDraw()
			if draw.reason ~= "InitialHandCards" or draw.num > 6 then return false end
			draw.num = 7
			data:setValue(draw)
			room:sendCompulsoryTriggerLog(player, self:objectName())
			room:broadcastSkillInvoke(self:objectName())
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName())
	end,
}

nyarz_jingcui_dying = sgs.CreateTriggerSkill{
	name = "#nyarz_jingcui_dying",
	events = {sgs.Dying},
	frequency = sgs.Skill_NotFrequent,
	on_trigger = function(self, event, player, data, room)
		if player:getHandcardNum() == 0 then return false end
		local n = 0
		for _,id in sgs.qlist(room:getDrawPile()) do
			local card = sgs.Sanguosha:getCard(id)
			if card:getNumber() == 7 then
				n = n + 1
			end
		end
		if n == 0 then return false end

		local dying_data = data:toDying()
		local source = dying_data.who
		local prompt = string.format("dying:%s::%s:",source:getGeneralName(), n)
		if not room:askForSkillInvoke(player, "nyarz_jingcui", sgs.QVariant(prompt)) then return false end
		room:broadcastSkillInvoke("nyarz_jingcui")
		room:setPlayerMark(player, "nyarz_jingcui_lun", 1)

		for _,id in sgs.qlist(room:getDrawPile()) do
			local card = sgs.Sanguosha:getCard(id)
			if card:getNumber() == 7 then
				room:obtainCard(source, card, false)
				room:recover(source, sgs.RecoverStruct(player, nil, 1-source:getHp()))
				break
			end
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill("nyarz_jingcui") and target:getMark("nyarz_jingcui_lun") == 0
	end,
}

nyarz_zhizheVS = sgs.CreateViewAsSkill{
	name = "nyarz_zhizhe",
	n = 1,
	view_filter = function(self, selected, to_select)
		return sgs.Self:getMark("@nyarz_zhizhe_mark") == 1
		and #selected < 1
		and (to_select:isKindOf("BasicCard") or to_select:isNDTrick())
	end,
	view_as = function(self, cards)
		local pattern = sgs.Self:property("nyarz_zhizheshow"):toString()
		if pattern ~= "" then
			local card = sgs.Sanguosha:cloneCard(pattern, sgs.Card_SuitToBeDecided, -1) 
			card:setSkillName("nyarz_zhizhe")
			return card
		else
			if #cards == 0 then return nil end
			local cc = nyarz_zhizheCard:clone()
			cc:addSubcard(cards[1])
			return cc
		end
	end,
	enabled_at_play = function(self, player)
		return player:getMark("nyarz_zhizhe-Clear") == 0
	end,
	--[[enabled_at_nullification = function(self, player)
		if player:getMark("@nyarz_zhizhe_mark") == 1 then return false end
		local pattern = player:property("nyarz_zhizheshow"):toString()
		if pattern ~= "nullification" then return false end
		return player:getMark("nyarz_zhizhe-Clear") == 0
	end,]]
	enabled_at_response = function(self, player, pattern)
		return player:getMark("nyarz_zhizhe-Clear") == 0
		and string.find(player:property("nyarz_zhizheshow"):toString(), pattern)
	end,
}

nyarz_zhizheCard = sgs.CreateSkillCard{
	name = "nyarz_zhizhe",
	will_throw = false,
	target_fixed = true,
	on_use = function(self, room, player, targets)
		local room = player:getRoom()
		local card_id = self:getSubcards():at(0)
		local name = sgs.Sanguosha:getCard(card_id):objectName()
		room:doSuperLightbox(player:getGeneralName(), self:objectName())
		room:showCard(player, card_id)
		room:setPlayerMark(player, "@nyarz_zhizhe_mark", 0)
		room:setPlayerMark(player, "nyarz_zhizhe-Clear", 0)
		room:setPlayerMark(player, "&nyarz_zhizhe+:+"..name, 1)
		room:setPlayerProperty(player, "nyarz_zhizheshow", sgs.QVariant(name))
		room:changeTranslation(player, "nyarz_zhizhe", 2)
		player:setSkillDescriptionSwap("nyarz_zhizhe", "%arg1", name)
	end,
}

nyarz_zhizhe = sgs.CreateTriggerSkill{
	name = "nyarz_zhizhe",
	events = {sgs.PreCardUsed, sgs.PreCardResponded},
	frequency = sgs.Skill_Limited,
	limit_mark = "@nyarz_zhizhe_mark",
	view_as_skill = nyarz_zhizheVS,
	on_trigger = function(self, event, player, data, room)
		local card = nil
		if event == sgs.PreCardUsed then
			card = data:toCardUse().card
		else
			card = data:toCardResponse().m_card
		end
		if card and card:getSkillName() == "nyarz_zhizhe" then
			room:addPlayerMark(player, "nyarz_zhizhe-Clear")
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill("nyarz_zhizhe")
	end,
}

nyarz_qingshi = sgs.CreateTriggerSkill{
	name = "nyarz_qingshi",
	events = {sgs.CardUsed, sgs.CardResponded},
	frequency = sgs.Skill_NotFrequent,
	on_trigger = function(self, event, player, data, room)
		local card = nil
		if event == sgs.CardUsed then
			card = data:toCardUse().card
		elseif event == sgs.CardResponded then
			local response = data:toCardResponse()
			if response.m_isUse then
				card = response.m_card
			end
		end
        if (not card) or card:getTypeId() == sgs.Card_TypeSkill then return false end

        local name
		if card:isKindOf("Slash") then
			if player:getMark("nyarz_qingshislashClear") > 0 then return false end
			for _, c in sgs.qlist(player:getHandcards()) do
				if c:isKindOf("Slash") then
					name = "slash"
					break
				end
			end
		elseif player:getMark("nyarz_qingshi"..card:objectName().."-Clear") == 0 then
			for _, c in sgs.qlist(player:getHandcards()) do
				if c:objectName() == card:objectName() then
					name = card:objectName()
					break
				end
			end
		end
		if name == nil 
		or not room:askForSkillInvoke(player, self:objectName(), data, false) then
			return false
		end

		local choices = {"drawall"}
		local damageto
		room:setPlayerMark(player, "nyarz_qingshi_use", 0) --ai
		if event == sgs.CardUsed then
			local use = data:toCardUse()
			room:setPlayerMark(player, "nyarz_qingshi_use", 1)
			player:setTag("nyarz_qingshi_use", ToData(use)) --ai
			if use.to:length() > 0 and card:isDamageCard() then
				table.insert(choices,"damage="..card:objectName())
				damageto = use.to
			end
		end
		table.insert(choices,"drawself="..name)
		local choice = room:askForChoice(player, self:objectName(), table.concat(choices,"+"))

		if choice == "drawall" then
			room:setPlayerMark(player, "nyarz_qingshi_use", 2) --ai
			local targets = room:askForPlayersChosen(player, room:getAlivePlayers(), self:objectName(), 0, 999, "@nyarz_qingshi_drawall", true, true)
			if targets:isEmpty() then
				targets = sgs.SPlayerList()
				for _,p in sgs.qlist(room:getAlivePlayers()) do
					if p:getMark("nyarz_qingshi_last"..player:objectName()) == 1 then
						targets:append(p)
					end
				end
				local log = sgs.LogMessage()
				log.type = "#ChoosePlayerWithSkill"
				log.from = player
				log.arg = self:objectName()
				log.to = targets
				room:sendLog(log)
			else
				for _,p in sgs.qlist(room:getAlivePlayers()) do
					if targets:contains(p) then
						room:setPlayerMark(p, "nyarz_qingshi_last"..player:objectName(), 1)
					else
						room:setPlayerMark(p, "nyarz_qingshi_last"..player:objectName(), 0)
					end
				end
			end

			room:broadcastSkillInvoke(self:objectName())
			for _, p in sgs.qlist(targets) do
				room:drawCards(p, 1, self:objectName())
			end
		elseif string.find(choice, "damage") then
			room:setPlayerMark(player, "nyarz_qingshi_use", 3) --ai
			local targets = room:askForPlayersChosen(player, damageto, self:objectName(), 0, 999, "@nyarz_qingshi_damage", false, false)
			if targets then
				local log = sgs.LogMessage()
				log.type = "$nyarz_qingshi_damage"
				log.from = player
				log.to = targets
				log.arg = self:objectName()
				log.card_str = card:toString()
				room:sendLog(log)
				room:broadcastSkillInvoke(self:objectName())
				local names = {}
				for _, p in sgs.qlist(targets) do
					table.insert(names, p:objectName())
				end
				room:setCardFlag(card, "nyarz_qingshidamage")
				card:setTag("nyarz_qingshitarget", sgs.QVariant(table.concat(names,"+")))
			end
		elseif string.find(choice, "drawself") then
			local log = sgs.LogMessage()
			log.type = "$nyarz_qingshi_drawself"
			log.from = player
			log.arg = self:objectName()
			log.arg2 = 2
			log.arg3 = name
			room:sendLog(log)
			room:broadcastSkillInvoke(self:objectName())
			room:setPlayerMark(player, "nyarz_qingshi"..name.."-Clear", 1)
			room:drawCards(player, 2, self:objectName())
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName())
	end,
}

nyarz_qingshibuff = sgs.CreateTriggerSkill{
	name = "#nyarz_qingshibuff",
	events = {sgs.DamageCaused,sgs.CardFinished},
	frequency = sgs.Skill_Compulsory,
	on_trigger = function(self, event, player, data, room)
		if event == sgs.DamageCaused then
			local damage = data:toDamage()
			if damage.card and damage.card:hasFlag("nyarz_qingshidamage") then
				local names = damage.card:getTag("nyarz_qingshitarget"):toString():split("+")
				if table.contains(names, damage.to:objectName()) then
					room:sendLog(CreateDamageLog(damage, 1, "nyarz_qingshi", true))
					damage.damage = damage.damage + 1
					data:setValue(damage)
				end
			end
		elseif event == sgs.CardFinished then
			local card = data:toCardUse().card
			if card:hasFlag("nyarz_qingshidamage") then
				card:removeTag("nyarz_qingshitarget")
			end
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill("nyarz_qingshi")
	end,
}


nyarz_zhugeliang_wu:addSkill(nyarz_jingcui)
nyarz_zhugeliang_wu:addSkill(nyarz_jingcui_dying)
nyarz_zhugeliang_wu:addSkill(nyarz_qingshi)
nyarz_zhugeliang_wu:addSkill(nyarz_qingshibuff)
nyarz_zhugeliang_wu:addSkill(nyarz_zhizhe)
extension:insertRelatedSkills("nyarz_jingcui","#nyarz_jingcui_dying")
extension:insertRelatedSkills("nyarz_qingshi","#nyarz_qingshibuff")

sgs.LoadTranslationTable{
	["nyarz_zhugeliang_wu"] = "群阴·武诸葛亮",
	["&nyarz_zhugeliang_wu"] = "武诸葛亮",
	["#nyarz_zhugeliang_wu"] = "千古一相",
	["designer:nyarz_zhugeliang_wu"] = "Nyarz",

	["nyarz_jingcui"] = "尽瘁",
	[":nyarz_jingcui"] = "锁定技，游戏开始时，你将手牌摸到7张。\
	准备阶段，你将体力值回复至与牌堆中点数为7的牌相等，然后你观看牌堆顶的X张牌并以任意顺序放回牌堆顶或牌堆底。（X为你的体力值）\
	每轮限一次，一名角色处于濒死状态时，你可以令其获得牌堆中一张点数为7的牌，然后将体力值回复到1点。",
	["$nyarz_jingcuicount"] = "牌堆中点数为7的牌共有 %arg 张。",
	["nyarz_jingcui:dying"] = "你可以交给%src一张手牌和牌堆中一张点数为7的牌，令其将体力值回复到1点。<br/>牌堆中共有%arg张点数为7的牌。",
	["nyarz_qingshi"] = "情势",
	[":nyarz_qingshi"] = "当你使用一张牌时，若你的手牌中有牌名相同的牌，你可以选择一项：\
	①令任意名角色摸1张牌。\
	②令此牌对任意名目标造成的伤害+1。\
	③摸两张牌然后本回合不能再为此牌名的牌发动“情势”。",
	["nyarz_qingshi:drawall"] = "令任意名角色摸1张牌",
	["nyarz_qingshi:damage"] = "使用【%src】对任意名目标造成的伤害+1",
	["nyarz_qingshi:drawself"] = "本回合使用【%src】时不能发动“情势”并摸2张牌",
	["@nyarz_qingshi_drawall"] = "令任意名角色摸1张牌",
	["@nyarz_qingshi_damage"] = "对任意名目标造成的伤害+1",
	["$nyarz_qingshi_damage"] = "%from 发动“%arg”，目标为 %to，令 %card 对其造成的伤害+1。",
	["$nyarz_qingshi_drawself"] = "%from 发动“%arg”，摸了 %arg2 张牌，本回合使用 %arg3 时不能发动“%arg”",


	["$nyarz_qingshidrawalllog"] = "%arg 选择了%arg2。",
	["nyarz_qingshidrawall"] = "你可以令任意名角色摸1张牌",
	["$nyarz_qingshidamagelog"] = "%arg 选择了令 %card %arg2。",
	["nyarz_qingshidamagemore"] = "对任意名目标造成的伤害+1",
	["nyarz_qingshidamage"] = "你可以令【%src】对任意名目标造成的伤害+1",

	["$nyarz_qingshidrawselflog"] = "%arg 摸了两张牌，然后本回合使用【%arg2】时不能再触发“情势”。",
	["$nyarz_qingshidamageup"] = "%arg 受到的伤害因 %arg2 由 %arg3 点增加到了 %arg4 点。",
	["nyarz_zhizhe"] = "智哲",
	[":nyarz_zhizhe"] = "限定技，出牌阶段，你可以展示一张基本牌或普通锦囊牌，然后每回合限一次，你可以视为使用或打出了一张“智哲”展示牌。",
	[":nyarz_zhizhe2"] = "每回合限一次，你可以视为使用或打出了一张【%arg1】。",

	["$nyarz_jingcui1"] = "此身抱薪，可付丹鼎，五十四年春秋昭炎汉长明。",
	["$nyarz_jingcui2"] = "南征北伐，誓还旧都，二十四代王业不偏安一隅。",
	["$nyarz_qingshi1"] = "平二川，定三足，恍惚草堂梦里，挥斥千古风流。",
	["$nyarz_qingshi2"] = "战群儒，守空城，今摆乱石八阵，笑谈将军死生。",
	["$nyarz_zhizhe1"] = "三顾之谊铭心，隆中之言在耳，请托臣讨贼兴复之效。",
	["$nyarz_zhizhe2"] = "著大义于四海，揽天下之弼士，诚如是，则汉室可兴。",
	["~nyarz_zhugeliang_wu"] = "一别隆中三十载，归来犹唱梁甫吟。",
}
-- AI
--尽瘁

sgs.ai_skill_invoke.nyarz_jingcui = function(self, data)
	local target = nil
	for _,p in sgs.qlist(self.room:getAlivePlayers()) do
		if p:getHp() <= 0 then 
			target = p
			break
		end
	end
	if not self:isFriend(target) then return false end
	local n = nil
	if target:objectName() ~= self.player:objectName() then
		n = self:getCardsNum("Peach")
		for _,card in sgs.qlist(target:getHandcards()) do
			if card:objectName() == "peach" or card:objectName() == "analeptic" then n = n + 1 end
		end
		if self.player:getMark("nyarz_zhizheused") > 0 then
			if self.player:getMark("nyarz_zhizhe-Clear") == 0 then
				local pattern = self.player:property("nyarz_zhizheshow"):toString()
				if pattern == "peach" then n = n + 1 end
			end
		end
	else
		n = self:getCardsNum("Peach") + self:getCardsNum("Analeptic")
		if self.player:getMark("nyarz_zhizheused") > 0 then
			if self.player:getMark("nyarz_zhizhe-Clear") == 0 then
				local pattern = self.player:property("nyarz_zhizheshow"):toString()
				if pattern == "peach" or pattern == "analeptic" then n = n + 1 end
			end
		end
	end
	if n >= 1 - target:getHp() then return false end
	return true
end

--情势

sgs.ai_skill_invoke.nyarz_qingshi = true

sgs.ai_skill_choice["nyarz_qingshi"] = function(self, choices, data)
	if self.player:getMark("nyarz_qingshi_use") == 1 then
		local use = self.player:getTag("nyarz_qingshi_use"):toCardUse()
		if use.to:length() > 0 and use.card:isDamageCard() then
			local enemynum = 0
			local weakenemy = false
			for _,p in sgs.qlist(use.to) do
				if self:isEnemy(p) then
					enemynum = enemynum + 1
					if p:getHp() <= 2 or p:getHandcardNum() <= 2 then
						weakenemy = true
						break
					end
				end
			end
			if enemynum > 1 or weakenemy then
				return choices:split("+")[2]
			end
		end
		local num = 0
		for _,card in sgs.qlist(self.player:getHandcards()) do
			if card:objectName() == use.card:objectName() 
				or (card:isKindOf("Slash") and use.card:isKindOf("Slash")) then
				if card:isAvailable(self.player) then
					num = num + 1
				end
			end
		end
		if num > 1 then
			return "drawall"
		end
	end
	
	if (#self.friends == 2 and self.player:getHandcardNum() >3) or #self.friends > 2 then
		return "drawall"
	end
	for _,choice in ipairs(choices:split("+")) do
		if string.find(choice, "drawself") then
			return choice
		end
	end
end


sgs.ai_skill_playerschosen.nyarz_qingshi = function(self,targets,max_num,min_num)
	local targets = {}
	if self.player:getMark("nyarz_qingshi_use") == 2 then
		table.insert(targets, self.player)
		for _,p in sgs.qlist(self.room:getOtherPlayers(self.player)) do
			if self:isFriend(p) then
				table.insert(targets, p)
			end
		end
	elseif self.player:getMark("nyarz_qingshi_use") == 3 then
		for _,p in sgs.qlist(self.room:getAlivePlayers()) do
			if self:isEnemy(p) then
				table.insert(targets, p)
			end
		end
	end
	return targets
end

sgs.ai_card_intention.nyarz_qingshi = function(self, card, from, tos)
	if self.player:getMark("nyarz_qingshi_use") == 2 then
		for _,to in ipairs(tos) do
			sgs.updateIntention(from, to, -40)
		end
	elseif self.player:getMark("nyarz_qingshi_use") == 3 then
		for _,to in ipairs(tos) do
			sgs.updateIntention(from, to, 60)
		end
	end
end

--智哲

local nyarz_zhizhe_skill = {}
nyarz_zhizhe_skill.name = "nyarz_zhizhe"
table.insert(sgs.ai_skills, nyarz_zhizhe_skill)
nyarz_zhizhe_skill.getTurnUseCard = function(self, inclusive)
	if self.player:getMark("@nyarz_zhizhe_mark") == 1 then
		local names = {"peach", "nullification", "archery_attack", "savage_assault", "snatch", "drowning", "fire_attack", "duel", "dismantlement"}
		if self.player:getHandcardNum() == 0 then return end
		for _,card in sgs.qlist(self.player:getHandcards()) do
			if table.contains(names, card:objectName()) then
				return sgs.Card_Parse("#nyarz_zhizhe:.:")
			end
		end
		return
	end
	if self.player:getMark("nyarz_zhizhe-Clear") > 0 then return end
	local pattern = self.player:property("nyarz_zhizheshow"):toString()
	local card_str = string.format("%s:nyarz_zhizhe[%s:%s]=.", pattern, "no_suit", 0)
	local usec = sgs.Card_Parse(card_str)
	assert(usec)
	return usec
end

sgs.ai_skill_use_func["#nyarz_zhizhe"] = function(card, use, self)
	local handcards = self.player:getCards("h")
	handcards = sgs.QList2Table(handcards)
	local usecard
	self:sortByUseValue(handcards, inverse)
	local names = {"peach", "nullification", "archery_attack", "savage_assault", "snatch", "drowning", "fire_attack", "duel", "dismantlement"}
	for _,card in ipairs(handcards) do
		if table.contains(names, card:objectName()) then
			usecard = card
			break
		end
	end

	if usecard then
		local card_str = string.format("#nyarz_zhizhe:%d:", usecard:getId())
		local acard = sgs.Card_Parse(card_str)
		assert(acard)
		use.card = acard
	end
end

sgs.ai_cardsview_valuable.nyarz_zhizhe = function(self, class_name, player)
	if self.player:getMark("nyarz_zhizhe-Clear") > 0 then return end
	if self.player:getMark("@nyarz_zhizhe_mark") == 1 then return end
	local classname2objectname = {
		["Slash"] = "slash", ["Jink"] = "jink",
		["Peach"] = "peach", ["Analeptic"] = "analeptic",
		["FireSlash"] = "fire_slash", ["ThunderSlash"] = "thunder_slash",
		["Nullification"] = "nullification",
	}
	local name = classname2objectname[class_name]
	if not name then return end
	local pattern = self.player:property("nyarz_zhizheshow"):toString()
	if string.find(pattern, name) or pattern == name or string.find(name, pattern) then
		return string.format("%s:nyarz_zhizhe[%s:%s]=.", pattern, "no_suit", 0)
	end
	return
end

sgs.ai_use_priority.nyarz_zhizhe = 8

sgs.ai_card_priority.nyarz_zhizhe = function(self,card)
	if card:getSkillName() == "nyarz_zhizhe" then
		if self.useValue
		then return 1 end
		return 0.08
	end
end