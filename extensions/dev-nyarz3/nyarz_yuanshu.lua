nyarz_yuanshu = sgs.General(extension, "nyarz_yuanshu", "qun", 4, true, true, false)

nyarz_canxiVS = sgs.CreateViewAsSkill{
	name = "nyarz_canxi",
	n = 1,
	frequency = sgs.Skill_Compulsory,
	view_filter = function(self, selected, to_select)
		return (not to_select:isKindOf("BasicCard"))
		and (#selected < 1)
	end,
	view_as = function(self, cards)
		if #cards == 1 then
			local card = nyarz_canxiCard:clone()
			card:addSubcard(cards[1])
			return card
		end
	end,
	enabled_at_play = function(self, player)
		return false 
	end,
	--[[enabled_at_nullification = function(self, player)
		if player:getPhase() ~= sgs.Player_NotActive and player:getMark("@nyarz_canxi_"..player:getKingdom()) > 0 then return true end
		for _,other in sgs.qlist(player:getAliveSiblings()) do
			if other:getPhase() ~= sgs.Player_NotActive then
				return player:getMark("@nyarz_canxi_"..other:getKingdom()) > 0
			end
		end
		return false 
	end,]]
	enabled_at_response = function(self, player, pattern)
		if pattern ~= "nullification" then return false end
		if player:getPhase() ~= sgs.Player_NotActive and player:getMark("@nyarz_canxi_"..player:getKingdom()) > 0 then return true end
		for _,other in sgs.qlist(player:getAliveSiblings()) do
			if other:getPhase() ~= sgs.Player_NotActive then
				return player:getMark("@nyarz_canxi_"..other:getKingdom()) > 0
			end
		end
		return false 
	end
}

nyarz_canxiCard = sgs.CreateSkillCard{
	name = "nyarz_canxi",
	will_throw = false,
	filter = function(self, targets, to_select, player)
		local qtargets = sgs.PlayerList()
		for _,p in ipairs(targets) do
			qtargets:append(p)
		end
	
		local card = sgs.Sanguosha:cloneCard("nullification", sgs.Card_SuitToBeDecided, -1)
		card:addSubcards(self:getSubcards())
		card:setSkillName("nyarz_canxi")
		card:deleteLater()

		if card:targetFixed() then return false end
		return card and card:targetFilter(qtargets, to_select, player) and not player:isProhibited(to_select, card, qtargets)
	end,
	feasible = function(self, targets, player)
		local card = sgs.Sanguosha:cloneCard("nullification", sgs.Card_SuitToBeDecided, -1)
		card:addSubcards(self:getSubcards())
		card:setSkillName("nyarz_canxi")
		card:deleteLater()

		local qtargets = sgs.PlayerList()
		for _,p in ipairs(targets) do
			qtargets:append(p)
		end

		if card and card:canRecast() and #targets == 0 then
			return false
		end

		return card and card:targetsFeasible(qtargets, player) 
	end,
	on_validate = function(self, cardUse)
		local source = cardUse.from
		local room = source:getRoom()

		local card = sgs.Sanguosha:cloneCard("nullification", sgs.Card_SuitToBeDecided, -1)
		card:addSubcards(self:getSubcards())
		card:setSkillName("nyarz_canxi")

		for _,p in sgs.qlist(room:getAlivePlayers()) do
			if p:getPhase() ~= sgs.Player_NotActive then
				room:setPlayerMark(source, "@nyarz_canxi_"..p:getKingdom(), 0)
				break
			end
		end

		return card
	end,
	on_validate_in_response = function(self, source)
		local room = source:getRoom()

		local card = sgs.Sanguosha:cloneCard("nullification", sgs.Card_SuitToBeDecided, -1)
		card:addSubcards(self:getSubcards())
		card:setSkillName("nyarz_canxi")

		for _,p in sgs.qlist(room:getAlivePlayers()) do
			if p:getPhase() ~= sgs.Player_NotActive then
				room:setPlayerMark(source, "@nyarz_canxi_"..p:getKingdom(), 0)
				break
			end
		end

		return card
	end,
}

nyarz_canxi = sgs.CreateTriggerSkill{
	name = "nyarz_canxi",
	events = {sgs.RoundStart,sgs.TargetConfirmed},
	frequency = sgs.Skill_Compulsory,
	view_as_skill = nyarz_canxiVS,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		if event == sgs.RoundStart then
			--room:sendCompulsoryTriggerLog(player, self:objectName(), true, true)
			for _,p in sgs.qlist(room:getAlivePlayers()) do
				room:setPlayerMark(player, "@nyarz_canxi_"..p:getKingdom(), 1)
			end
		end
		if event == sgs.TargetConfirmed then
			local use = data:toCardUse()
			if use.from and use.from:objectName() == player:objectName() then return false end
			if use.from:getMark("nyarz_canxi"..player:objectName().."-Clear") > 0 then return false end
			if (not (use.card:isKindOf("Slash") or use.card:isKindOf("TrickCard"))) then return false end
			if (not use.to:contains(player)) then return false end
			if player:getMark("@nyarz_canxi_"..use.from:getKingdom()) == 0 then return false end
			room:sendCompulsoryTriggerLog(player, self:objectName(), true, true)

			room:setPlayerMark(use.from, "nyarz_canxi"..player:objectName().."-Clear", 1)

			local log = sgs.LogMessage()
			log.type = "$nyarz_canxi_invalid"
			log.from = use.from
			log.to:append(player)
			log.card_str = use.card:toString()
			log.arg = self:objectName()
			room:sendLog(log)

			local nullified_list = use.nullified_list
			table.insert(nullified_list, player:objectName())
			use.nullified_list = nullified_list
			data:setValue(use)
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName())
	end,
}

local function chsize(tmp)
	if not tmp then
		return 0
	elseif tmp > 240 then
		return 4
	elseif tmp > 225 then
		return 3
	elseif tmp > 192 then
		return 2
	else
		return 1
	end
end

local function utf8len(str)
	local length = 0
	local currentIndex = 1
	while currentIndex <= #str do
		local tmp = string.byte(str, currentIndex)
		currentIndex  = currentIndex + chsize(tmp)
		length = length + 1
	end
	return length
end

nyarz_pizhi = sgs.CreateTriggerSkill{
	name = "nyarz_pizhi",
	events = {sgs.CardFinished,sgs.CardsMoveOneTime--[[,sgs.EventPhaseStart]]},
	frequency = sgs.Skill_Compulsory,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		if event == sgs.CardFinished then
			local target
			for _,p in sgs.qlist(room:getAlivePlayers()) do
				if p:getPhase() == sgs.Player_Play then
					target = p
					break
				end
			end
			if (not target) or target:objectName() == player:objectName() then return false end
			local use = data:toCardUse()
			if use.card:isKindOf("SkillCard") then return false end
			local num = 0
			if use.card:isKindOf("Slash") then 
				num = 1
			else
				num = utf8len(sgs.Sanguosha:translate(use.card:objectName()))
			end
			if num >= player:getHp() then
				room:sendCompulsoryTriggerLog(player, self:objectName(), true, true)
				--room:addPlayerMark(player, "&nyarz_pizhi", 1)
				room:setPlayerMark(target, "nyarz_pizhi"..player:objectName().."-Clear", 1)
				target:endPlayPhase()
			end
		end
		if event == sgs.CardsMoveOneTime then
			local move = data:toMoveOneTime()
			if (not move.from) then return false end
			local target = room:findPlayerByObjectName(move.from:objectName())
			if target and target:getMark("nyarz_pizhi"..player:objectName().."-Clear") > 0
			and (bit32.band(move.reason.m_reason, sgs.CardMoveReason_S_MASK_BASIC_REASON) == sgs.CardMoveReason_S_REASON_DISCARD)
			and target:getPhase() == sgs.Player_Discard then
				local obtain = sgs.Sanguosha:cloneCard("jink", sgs.Card_SuitToBeDecided, -1)
				for _,id in sgs.qlist(move.card_ids) do
					if room:getCardPlace(id) == sgs.Player_DiscardPile then
						obtain:addSubcard(sgs.Sanguosha:getCard(id))
					end
				end
				if (not obtain:getSubcards():isEmpty()) then
					room:sendCompulsoryTriggerLog(player, self:objectName(), true, true)
					room:obtainCard(player, obtain, true)
				end
				obtain:deleteLater()
			end
		end
		--[[if event == sgs.EventPhaseStart then
			if player:getPhase() == sgs.Player_Finish and player:getMark("&nyarz_pizhi") > 0 then
				room:sendCompulsoryTriggerLog(player, self:objectName(), true, true)
				player:drawCards(player:getMark("&nyarz_pizhi"), self:objectName())
			end
		end]]

	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName())
	end,
}

nyarz_zhonggu = sgs.CreateTriggerSkill{
	name = "nyarz_zhonggu",
	events = {sgs.Death,sgs.CardUsed,sgs.CardResponded,sgs.EventPhaseEnd,sgs.EventPhaseStart},
	frequency = sgs.Skill_Compulsory,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		if event == sgs.Death then
			if (not player:hasSkill(self:objectName())) then return false end
			local death = data:toDeath()
			if death.who:objectName() ~= player:objectName() then
				for _,p in sgs.qlist(room:getOtherPlayers(player)) do
					if p:getKingdom() == death.who:getKingdom() then return false end
				end
			end
			room:sendCompulsoryTriggerLog(player, self:objectName(), true, true)
			local old = player:getTag("nyarz_zhonggu"):toString():split("+")
			if old and (#old > 0) then
				for _,p in sgs.qlist(room:getOtherPlayers(player)) do
					for _,pattern in ipairs(old) do
						room:removePlayerCardLimitation(p, "use,response", pattern)
					end
				end
			end
			local new = {}
			local obtain = sgs.Sanguosha:cloneCard("jink", sgs.Card_SuitToBeDecided, -1)
			for _,id in sgs.qlist(room:getDrawPile()) do
				local card = sgs.Sanguosha:getCard(id)
				if card:isKindOf("EquipCard") then continue end
				local pattern = card:getClassName().."|.|.|."
				if card:isKindOf("Slash") then pattern = "Slash|.|.|." end
				if (not table.contains(new, pattern))  then
					table.insert(new, pattern)
					obtain:addSubcard(card)
				end
				if #new >= 3 then break end
			end
			if #new > 0 then
				room:obtainCard(player, obtain, true)
				room:showCard(player, obtain:getSubcards())
				for _,p in sgs.qlist(room:getOtherPlayers(player)) do
					for _,pattern in ipairs(new) do
						room:setPlayerCardLimitation(p, "use,response", pattern, false)
					end
				end
			end
			obtain:deleteLater()
		end
		if event == sgs.CardUsed or event == sgs.CardResponded then
			if player:getPhase() ~= sgs.Player_Play then return false end
			local card
			if event == sgs.CardUsed then
				card = data:toCardUse().card
			else
				local response = data:toCardResponse()
				if response.m_isUse then
					card = response.m_card
				end
			end
			if (not card) or (card:isKindOf("SkillCard")) then return false end
			room:setPlayerMark(player, "nyarz_zhonggu-PlayClear", 1)
		end
		if event == sgs.EventPhaseEnd then
			if player:getPhase() == sgs.Player_Play
			and player:getMark("nyarz_zhonggu-PlayClear") == 0 then
				for _,p in sgs.qlist(room:findPlayersBySkillName(self:objectName())) do
					if player:isDead() or player:getMark("nyarz_zhonggu-PlayClear") > 0 then return false end
					room:sendCompulsoryTriggerLog(p, self:objectName(), true, true)
					if player:getMark("nyarz_zhonggu+"..p:objectName()) == 0 then
						room:addPlayerMark(p, "&nyarz_zhonggu_draw", 1)
						room:addPlayerMark(player, "nyarz_zhonggu+"..p:objectName(), 1)
					end
					room:loseHp(player, 1)
					room:getThread():delay(300)
				end
			end
		end
		if event == sgs.EventPhaseStart then
			if player:getPhase() == sgs.Player_Finish and player:hasSkill(self:objectName())
			and player:getMark("&nyarz_zhonggu_draw") > 0 then
				room:sendCompulsoryTriggerLog(player, self:objectName(), true, true)
				player:drawCards(player:getMark("&nyarz_zhonggu_draw"), self:objectName())
			end
		end
	end,
	can_trigger = function(self, target)
		return target and target:isAlive()
	end,
}

nyarz_yuanshu:addSkill(nyarz_canxi)
nyarz_yuanshu:addSkill(nyarz_canxiVS)
nyarz_yuanshu:addSkill(nyarz_pizhi)
nyarz_yuanshu:addSkill(nyarz_zhonggu)

sgs.LoadTranslationTable{
	["nyarz_yuanshu"] = "群阴·袁术",
	["&nyarz_yuanshu"] = "袁术",
	["#nyarz_yuanshu"] = "挥毫九州",
	["designer:nyarz_yuanshu"] = "Nyarz",

	["nyarz_canxi"] = "残玺",
	[":nyarz_canxi"] = "锁定技，其他角色每回合对你使用的首张【杀】或锦囊牌无效。你可将一张非基本牌当作【无懈可击】使用，然后本轮“残玺”对该势力角色失效。",
	["$nyarz_canxi_invalid"] = "%from 对 %to 使用的 %card 因 %arg 的效果对其无效",
	["nyarz_pizhi"] = "圮秩",
	[":nyarz_pizhi"] = "锁定技，其他角色的出牌阶段内，你使用牌名字数不小于体力值的牌结算后，结束当前出牌阶段。当前回合角色于其弃牌阶段弃置牌后，你获得之。",
	["nyarz_zhonggu"] = "冢骨",
	[":nyarz_zhonggu"] = "锁定技，①一个势力的最后一名其他角色死亡后，你摸三张不同牌名的非装备牌并展示，令所有其他角色不能使用或打出同名牌直到你下次发动此技能。\
	②一名角色没有使用过牌的出牌阶段结束时，其失去一点体力。你的结束阶段，摸此效果生效角色数张牌。",
	[":&nyarz_zhonggu_draw"] = "结束阶段，你摸 %src 张牌",
	["nyarz_zhonggu_draw"] = "冢骨",

	["$nyarz_canxi1"] = "生不能尊以九五，死何瞑目于九泉。",
	["$nyarz_canxi2"] = "高祖斩蛇成汉祚，英雄碎玺造山河。",
	["$nyarz_pizhi1"] = "欲复此间山河者，当出三公之家、当奋四世余烈。",
	["$nyarz_pizhi2"] = "天命在野，汉既失其鹿，天下人当共逐之。",
	["$nyarz_zhonggu1"] = "岁月将老，既得此世之荣光，何顾后世之风雨。",
	["$nyarz_zhonggu2"] = "春秋蹉跎，多少王侯将相，皆成黄土一抔。",
	["~nyarz_yuanshu"] = "英雄不死则已，死则举大名尔！",
}