nyarz_liuchen = sgs.General(extension, "nyarz_liuchen", "shu", 4, true, false, false)

nyarz_zhanjue = sgs.CreateZeroCardViewAsSkill{
	name = "nyarz_zhanjue",
	response_pattern = "@@nyarz_zhanjue",
	view_as = function(self)
		return nyarz_zhanjueCard:clone()
	end,
	enabled_at_play = function(self, player)
		return (not player:hasUsed("#nyarz_zhanjue"))
	end
}

nyarz_zhanjueCard = sgs.CreateSkillCard{
	name = "nyarz_zhanjue",
	filter = function(self, targets, to_select, player)
		local duel = sgs.Sanguosha:cloneCard("duel", sgs.Card_SuitToBeDecided, -1)
		duel:setSkillName("nyarz_zhanjue")
		duel:deleteLater()

		local qtargets = sgs.PlayerList()
		for _,p in ipairs(targets) do
			qtargets:append(p)
		end

		duel:deleteLater()
		return duel and duel:targetFilter(qtargets, to_select, player) and not player:isProhibited(to_select, duel, qtargets)
	end,
	feasible = function(self, targets, player)
		local duel = sgs.Sanguosha:cloneCard("duel", sgs.Card_SuitToBeDecided, -1)
		duel:setSkillName("nyarz_zhanjue")
		duel:deleteLater()

		local qtargets = sgs.PlayerList()
		for _,p in ipairs(targets) do
			qtargets:append(p)
		end
		return duel and duel:targetsFeasible(qtargets, player)
	end,
	on_validate = function(self, cardUse)
		local source = cardUse.from
		local room = source:getRoom()

		local log = sgs.LogMessage()
		log.type = "#InvokeSkill"
		log.from = source
		log.arg = self:objectName()
		room:sendLog(log)

		source:throwAllHandCards()
		local n = source:getLostHp()
		n = math.max(1, n)
		if source:isAlive() then source:drawCards(n, self:objectName()) end
		

		local duel = sgs.Sanguosha:cloneCard("duel", sgs.Card_SuitToBeDecided, -1)
		duel:setSkillName("nyarz_zhanjue")

		return duel
	end,
}

nyarz_zhanjue_buff = sgs.CreateTriggerSkill{
	name = "nyarz_zhanjue",
	events = {sgs.Damaged, sgs.PreCardUsed},
	view_as_skill = nyarz_zhanjue,
	frequency = sgs.Skill_NotFrequent,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		if event == sgs.Damaged then
			if player:isAlive() then
				local n = player:getLostHp()
				n = math.max(1, n)
				if room:askForUseCard(player, "@@nyarz_zhanjue", "@nyarz_zhanjue:"..n) then
					room:addPlayerHistory(player, "#nyarz_zhanjue", -1)
				end
			end
		end
		if event == sgs.PreCardUsed then
			local use = data:toCardUse()
			if use.card and use.card:getSkillName() == "nyarz_zhanjue" then
				local no_offset_list = use.no_offset_list
				table.insert(no_offset_list, "_ALL_TARGETS")
				use.no_offset_list = no_offset_list
				data:setValue(use)
			end
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName())
	end,
}

nyarz_qingwang = sgs.CreateTriggerSkill{
	name = "nyarz_qingwang",
	events = {sgs.CardsMoveOneTime, sgs.Damage},
	frequency = sgs.Skill_NotFrequent,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		if event == sgs.CardsMoveOneTime then
			if player:getMark("nyarz_qingwang-Clear") > 0 then return false end 
			local move = data:toMoveOneTime()
			if move.from and move.from:objectName() == player:objectName()
			and (bit32.band(move.reason.m_reason, sgs.CardMoveReason_S_MASK_BASIC_REASON) == sgs.CardMoveReason_S_REASON_DISCARD)
			and (move.from_places:contains(sgs.Player_PlaceHand) or move.from_places:contains(sgs.Player_PlaceEquip)) then
				local canselected = sgs.SPlayerList()
				for _,p in sgs.qlist(room:getOtherPlayers(player)) do
					if (not p:isNude()) then
						canselected:append(p)
					end
				end
				if canselected:isEmpty() then return false end
				local n = move.card_ids:length()
				local targets = room:askForPlayersChosen(player, canselected,
				self:objectName(), 0, n, "@nyarz_qingwang:"..n, true, true)
				if targets and (not targets:isEmpty()) then
					room:broadcastSkillInvoke(self:objectName())
					room:setPlayerMark(player, "nyarz_qingwang-Clear", 1)
					local tag = sgs.QVariant()
					tag:setValue(player)
					room:setTag("ny_qingwang_target", tag)


					for _,target in sgs.qlist(targets) do
						if (not target:isNude()) then
							local get = room:askForExchange(target, self:objectName(), 1, 1, true, "nyarz_qingwang_give:"..player:objectName(), false)
							if get and (get:subcardsLength() > 0) then
								player:obtainCard(get, false)
								for _,id in sgs.qlist(get:getSubcards()) do
									if sgs.Sanguosha:getCard(id):isKindOf("Slash") then
										room:setPlayerMark(player, "nyarz_qingwang_slash-Clear", 1)
										room:setPlayerMark(target, "nyarz_qingwang_slashto_"..player:objectName().."-Clear", 1)
										local _player = sgs.SPlayerList()
										_player:append(player)
										room:addPlayerMark(target, "&nyarz_qingwang_giveslash-Clear", 1, _player)
									end
								end
							end
						end
						if player:isDead() then return false end
					end
				end
			end
		end
		if event == sgs.Damage then
			if player:getMark("nyarz_qingwang_slash-Clear") == 0 then return false end
			local first = true
			if player:isWounded() then
				room:sendCompulsoryTriggerLog(player, self:objectName(), true, true)
				room:recover(player, sgs.RecoverStruct(self:objectName(), player, 1))
				first = false
			end
			if room:askForSkillInvoke(player, self:objectName(), sgs.QVariant("draw")) then
				if first then room:broadcastSkillInvoke(self:objectName()) end
				for _,target in sgs.qlist(room:getOtherPlayers(player)) do
					if target:getMark("nyarz_qingwang_slashto_"..player:objectName().."-Clear") > 0 and target:isAlive() then
						target:drawCards(1, self:objectName())
					end
				end
			end
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName())
		and target:isAlive()
	end,
}

nyarz_liuchen:addSkill(nyarz_zhanjue_buff)
nyarz_liuchen:addSkill(nyarz_zhanjue)
nyarz_liuchen:addSkill(nyarz_qingwang)

sgs.LoadTranslationTable{
	["nyarz_liuchen"] = "群阴·刘谌",
	["&nyarz_liuchen"] = "刘谌",
	["#nyarz_liuchen"] = "血荐轩辕",
	["designer:nyarz_liuchen"] = "Nyarz",

	["nyarz_zhanjue"] = "战绝",
	[":nyarz_zhanjue"] = "出牌阶段限一次或当你受到伤害后，你可以弃置所有手牌（没有则不弃）并摸X张牌，视为你使用了一张不能被无懈可击的【决斗】。（X为你的已损体力值且至少为1）",
	["@nyarz_zhanjue"] = "你可以弃置所有手牌（没有则不弃）并摸 %src 张牌，视为你使用了一张不能被无懈可击的【决斗】",
	["nyarz_qingwang"] = "勤王",
	[":nyarz_qingwang"] = "每回合限一次，当你因弃置而失去牌时，你可以令至多等量名其他角色各交给你一张牌。\
	若你以此法获得了【杀】，你于本回合内造成伤害后恢复1点体力，且可以令本回合内交给你【杀】的角色各摸一张牌。",
	["@nyarz_qingwang"] = "你可以发动“勤王”令至多 %src 名其他角色交给你一张牌",
	["nyarz_qingwang:draw"] = "你可以发动“勤王”令本回合内交给你【杀】的角色各摸一张牌",
	["nyarz_qingwang_give"] = "请交给%src一张牌",
	["nyarz_qingwang_giveslash"] = "勤王给杀",

	["$nyarz_zhanjue1"] = "既抱必死之心，何存偷生之意！",
	["$nyarz_zhanjue2"] = "宁在雨中高歌死，绝不寄人篱下活！",
	["$nyarz_qingwang1"] = "关张赵黄马，毅魂归来兮！",
	["$nyarz_qingwang2"] = "狼烟起，大汉危，请公发兵来援！",
	["~nyarz_liuchen"] = "羞见基业弃与他人。",
}