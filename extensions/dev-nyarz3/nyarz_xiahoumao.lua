nyarz_xiahoumao = sgs.General(extension, "nyarz_xiahoumao", "wei", 4, true, false, false)

nyarz_cuguo = sgs.CreateTriggerSkill{
	name = "nyarz_cuguo",
	--events = {sgs.SlashMissed,sgs.PostCardEffected,sgs.TrickEffect},
	events = {sgs.CardOffset},
	frequency = sgs.Skill_Compulsory,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		local effect = data:toCardEffect()
		if player:getMark("nyarz_cuguo-Clear") > 0 then 
			if effect.card:hasFlag("nyarz_cuguo"..effect.to:objectName()) then
				room:setCardFlag(effect.card, "-nyarz_cuguo"..effect.to:objectName())
				room:askForDiscard(player, self:objectName(), 1, 1, false, false)
			end
		end
		if player:getMark("nyarz_cuguo-Clear") == 0 then 
			room:sendCompulsoryTriggerLog(player, self:objectName(), true, true)
			room:addPlayerMark(player, "nyarz_cuguo-Clear", 1)
			room:setCardFlag(effect.card, "nyarz_cuguo"..effect.to:objectName())
			local log = sgs.LogMessage()
			log.type = "$nyarz_cuguo_effect"
			log.to:append(effect.to)
			log.card_str = effect.card:toString()
			room:sendLog(log)
			room:cardEffect(effect.card, player, effect.to)
		end
		--[[if (event == sgs.SlashMissed) and player:hasSkill(self:objectName()) then
			local effect = data:toSlashEffect()
			room:addPlayerMark(player, "nyarz_cuguo-Clear", 1)
			if effect.slash:hasFlag("nyarz_cuguo_"..effect.to:objectName()) then
				room:sendCompulsoryTriggerLog(player, self:objectName(), true, true)
				room:setCardFlag(effect.slash, "-nyarz_cuguo_"..effect.to:objectName())
				room:askForDiscard(effect.from, self:objectName(), 1, 1, false, true)
			end
			--if player:isNude() then return false end
			if effect.to:isDead() then return false end
			if player:getMark("nyarz_cuguo-Clear") == 1 then
				room:sendCompulsoryTriggerLog(player, self:objectName(), true, true)
				room:setCardFlag(effect.slash, "nyarz_cuguo_"..effect.to:objectName())
				--room:cardEffect(effect.slash, player, effect.to)
				local log = sgs.LogMessage()
				log.type = "$nyarz_cuguo_effect"
				log.to:append(effect.to)
				log.card_str = effect.slash:toString()
				room:sendLog(log)

				room:slashEffect(effect)
			end
		end
		if (event == sgs.TrickEffect) then
			--若生效，给牌一个flag
			local effect = data:toCardEffect()
			if effect.card:isKindOf("TrickCard") then
				room:setCardFlag(effect.card,"cuguoeffct")
			end
		end
		if (event == sgs.PostCardEffected) then
			local effect = data:toCardEffect()
			if effect.card:isKindOf("TrickCard") and effect.from and effect.from:hasSkill(self:objectName()) then
				if not effect.card:hasFlag("cuguoeffct") then
					room:addPlayerMark(effect.from, "nyarz_cuguo-Clear", 1)
					if effect.card:hasFlag("reeffct") then
						room:sendCompulsoryTriggerLog(effect.from, self:objectName(), true, true)
						room:setCardFlag(effect.card, "-reeffct")
						room:askForDiscard(effect.from, self:objectName(), 1, 1, false, true)
					end
					if effect.from:isNude() then return false end
					if effect.to:isDead() then return false end
					if (effect.from:getMark("nyarz_cuguo-Clear") == 1) then
						room:sendCompulsoryTriggerLog(effect.from, self:objectName(), true, true)
						room:setCardFlag(effect.card, "reeffct")
						
						local log = sgs.LogMessage()
						log.type = "$nyarz_cuguo_effect"
						log.to:append(effect.to)
						log.card_str = effect.card:toString()
						room:sendLog(log)

						room:cardEffect(effect.card, effect.from, effect.to)
					end
				end
			end
		end]]

	end,
	can_trigger = function(self, target)
		return target and target:isAlive() and target:hasSkill(self:objectName())
	end,
}

nyarz_tongwei = sgs.CreateViewAsSkill
{
	name = "nyarz_tongwei",
	n = 999,
	view_filter = function(self, selected, to_select)
		return true
	end,
	view_as = function(self, cards)
		if #cards > 0 then
			local card = nyarz_tongweiCard:clone()
			for _,cc in ipairs(cards) do
				card:addSubcard(cc)
			end
			return card
		end
	end,
	enabled_at_play = function(self, player)
		--return true
		return not player:hasUsed("#nyarz_tongwei")
	end
}

nyarz_tongweiCard = sgs.CreateSkillCard
{
	name = "nyarz_tongwei",
	will_throw = false,
	filter = function(self, targets, to_select)
		return to_select:objectName() ~= sgs.Self:objectName()
		and #targets < 1
	end,
	on_effect = function(self, effect)
		local room = effect.from:getRoom()
		local source = effect.from

		local log = sgs.LogMessage()
		log.from = source
		log.type = "$RecastCard"
		log.card_str = table.concat(sgs.QList2Table(self:getSubcards()), "+")
		room:sendLog(log)

		local reason = sgs.CardMoveReason(sgs.CardMoveReason_S_REASON_RECAST, source:objectName(), self:objectName(), "")
		room:moveCardTo(self, nil, nil, sgs.Player_DiscardPile, reason)

		if source:isDead() then return false end

		source:drawCards(self:subcardsLength(), "recast")
		
		if source:isDead() then return false end
		if effect.to:isDead() then return false end

		if effect.to:getMark("nyarz_tongwei+"..source:objectName()) > 0 then
			local max = effect.to:getMark("nyarz_tongwei_max+"..source:objectName())
			local min = effect.to:getMark("nyarz_tongwei_min+"..source:objectName())
			local mark = string.format("&nyarz_tongwei+%s+~+%s+#%s",min,max,source:objectName())
			room:setPlayerMark(effect.to, mark, 0)
			room:removePlayerMark(effect.to, "nyarz_tongwei", 1)
		end

		local max = 1
		local min = 13
		for _,id in sgs.qlist(self:getSubcards()) do
			local card = sgs.Sanguosha:getCard(id)
			if card:getNumber() < min then min = card:getNumber() end
			if card:getNumber() > max then max = card:getNumber() end
		end

		local mark = string.format("&nyarz_tongwei+%s+~+%s+#%s",min,max,source:objectName())
		room:setPlayerMark(effect.to, mark, 1)
		room:setPlayerMark(effect.to, "nyarz_tongwei+"..source:objectName(), 1)
		room:addPlayerMark(effect.to, "nyarz_tongwei", 1)
		room:setPlayerMark(effect.to, "nyarz_tongwei_max+"..source:objectName(), max)
		room:setPlayerMark(effect.to, "nyarz_tongwei_min+"..source:objectName(), min)
	end
}

local function NYtongweiTricks(room, from, to)
	local tricks = {}
	for _,id in sgs.qlist(sgs.Sanguosha:getRandomCards()) do
		local card = sgs.Sanguosha:getCard(id)
		if card:isNDTrick() and (not table.contains(tricks, card:objectName())) then
			table.insert(tricks, card:objectName())
		end
	end
	local can = {}
	local cant = {}
	for _,trick in ipairs(tricks) do
		local card = sgs.Sanguosha:cloneCard(trick, sgs.Card_SuitToBeDecided, -1)
		card:setSkillName("nyarz_tongwei")
		card:deleteLater()
		if card:isAvailable(from) and room:getCardTargets(from, card):contains(to) then
			table.insert(can, trick)
		else 
			table.insert(cant, trick)
		end
	end
	return can, cant
end

nyarz_tongwei_buff = sgs.CreateTriggerSkill{
	name = "#nyarz_tongwei_buff",
	events = {sgs.CardFinished,sgs.PreCardUsed},
	frequency = sgs.Skill_NotFrequent,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		if event == sgs.PreCardUsed then
			local use = data:toCardUse()
			if use.card:isKindOf("SkillCard") then return false end
			if use.card:getSkillName() == "nyarz_tongwei" then
				local tos = sgs.SPlayerList()
				for _,p in sgs.qlist(room:getOtherPlayers(player)) do
					if use.card:hasFlag("nyarz_tongwei+"..p:objectName()) then
						tos:append(p)
					end
				end
				if use.card:objectName() == "collateral" and tos:length() > 0 then
					local target = tos:at(0)
					local targets = sgs.SPlayerList()
					for _,p in sgs.qlist(room:getOtherPlayers(target)) do
						if target:inMyAttackRange(p) then
							targets:append(p)
						end
					end
					if (not targets:isEmpty()) then
						local to = room:askForPlayerChosen(player, targets, self:objectName(), "@nyarz_tongwei-collateral", false, false)
						--tos:append(to)

						local tag = sgs.QVariant()
						--tag:setValue(to)
						target:setTag("collateralVictim", tag)
					end
				end
				if (not tos:isEmpty())  then
					use.to = tos
					data:setValue(use)
				end
			end
			return false 
		end

		if player:getMark("nyarz_tongwei") <= 0 then return false end

		local use = data:toCardUse()
		if use.card:isKindOf("SkillCard") then return false end
		local num = use.card:getNumber()
		room:setPlayerMark(player, "nyarz_tongwei", 0)

		for _,p in sgs.qlist(room:getOtherPlayers(player)) do
			if p:isAlive() and player:getMark("nyarz_tongwei+"..p:objectName()) > 0 then
				room:setPlayerMark(player, "nyarz_tongwei+"..p:objectName(), 0)
				room:sendCompulsoryTriggerLog(p, "nyarz_tongwei", true)

				local max = player:getMark("nyarz_tongwei_max+"..p:objectName())
				local min = player:getMark("nyarz_tongwei_min+"..p:objectName())
				local mark = string.format("&nyarz_tongwei+%s+~+%s+#%s",min,max,p:objectName())
				room:setPlayerMark(player, mark, 0)

				if num >= min and num <= max then
					local can, cant = NYtongweiTricks(room, p, player)
					local types = {}
					if (not can) or (#can <= 0) then types = "Slash"
					else types = "Slash+Trick" end
					local ctype =  room:askForChoice(p, "nyarz_tongwei", types, data)
					local pattern 
					if ctype == "Slash" then
						pattern = room:askForChoice(p, "nyarz_tongwei_slash", "slash+thunder_slash+fire_slash", data)
					else
						pattern = room:askForChoice(p, "nyarz_tongwei_trick", table.concat(can, "+"), data, table.concat(cant, "+"))
					end
					local card = sgs.Sanguosha:cloneCard(pattern, sgs.Card_SuitToBeDecided, -1)
					card:setSkillName("_nyarz_tongwei")
					room:setCardFlag(card, "nyarz_tongwei+"..player:objectName())
					room:useCard(sgs.CardUseStruct(card, p, player))
				else
					room:broadcastSkillInvoke("nyarz_tongwei")
				end
			end
			if player:isDead() then return false end
		end
	end,
	can_trigger = function(self, target)
		return target and target:isAlive()
	end,
}

nyarz_tongwei_dis = sgs.CreateTargetModSkill{
	name = "#nyarz_tongwei_dis",
	pattern = ".",
	distance_limit_func = function(self, from, card)
		if card:getSkillName() == "nyarz_tongwei" then return 1000 end
		return 0
	end,
}

nyarz_xiahoumao:addSkill(nyarz_cuguo)
nyarz_xiahoumao:addSkill(nyarz_tongwei)
nyarz_xiahoumao:addSkill(nyarz_tongwei_buff)
nyarz_xiahoumao:addSkill(nyarz_tongwei_dis)
extension:insertRelatedSkills("nyarz_tongwei", "#nyarz_tongwei_buff")
extension:insertRelatedSkills("nyarz_tongwei", "#nyarz_tongwei_dis")

sgs.LoadTranslationTable{
	["nyarz_xiahoumao"] = "群阴·夏侯楙",
	["&nyarz_xiahoumao"] = "夏侯楙",
	["#nyarz_xiahoumao"] = "束甲之鸟",
	["designer:nyarz_xiahoumao"] = "Nyarz",

	["nyarz_cuguo"] = "蹙国",
	[":nyarz_cuguo"] = "锁定技，当你每回合第一次使用牌被抵消后，你令此牌对目标角色再结算一次，然后若仍被抵消，你弃置一张牌。",
	["$nyarz_cuguo_effect"] = "%card 将对 %to 再结算一次",
	["nyarz_tongwei"] = "统围",
	[":nyarz_tongwei"] = "出牌阶段限一次，你可以选择一名其他角色并重铸任意张牌。当其下一次使用牌结算后，若此牌点数不大于你重铸牌中点数最大的且不小于点数最小的，你视为对其使用一张【杀】或普通锦囊牌。",
	["@nyarz_tongwei-collateral"] = "请为此【借刀杀人】选择出杀目标",
	["nyarz_tongwei_slash"] = "统围",
	["nyarz_tongwei_trick"] = "统围",
	["nyarz_tongwei:Slash"] = "【杀】",
	["nyarz_tongwei:Trick"] = "普通锦囊牌",

	["$nyarz_cuguo1"] = "身担父命，怎可蜷于宫阙。",
	["$nyarz_cuguo2"] = "体承国运，岂能缩居朝堂。",
	["$nyarz_tongwei1"] = "集关西诸路大军，必雪当年长坂坡之耻。",
	["$nyarz_tongwei2"] = "手织天网十万尺，欲擒飞龙落彀中。",
	["~nyarz_xiahoumao"] = "一将无能，徒累死三军。",
}