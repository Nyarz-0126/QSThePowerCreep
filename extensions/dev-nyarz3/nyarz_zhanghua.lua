nyarz_zhanghua = sgs.General(extension, "nyarz_zhanghua", "jin", 3, true, false, false)

nyarz_chuanwu = sgs.CreateTriggerSkill{
	name = "nyarz_chuanwu",
	events = {sgs.Damage,sgs.Damaged},
	frequency = sgs.Skill_Compulsory,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		if player:isDead() then return false end
		local skills = {}
		for _,skill in sgs.qlist(player:getVisibleSkillList()) do
			if not skill:isAttachedLordSkill() then
				table.insert(skills, skill:objectName())
			end
		end

		room:sendCompulsoryTriggerLog(player, self:objectName(), true, true)
		local choice = room:askForChoice(player, self:objectName(), table.concat(skills, "+"))
		local all = player:getTag("nyarz_chuanwu"):toString():split("+")
		if (not all) or (#all <= 0) then all = {} end
		table.insert(all, choice)
		player:setTag("nyarz_chuanwu", sgs.QVariant(table.concat(all, "+")))
		room:detachSkillFromPlayer(player, choice)
		if player:isAlive() then player:drawCards(player:getAttackRange(), self:objectName()) end
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName())
	end,
}

nyarz_chuanwu_buff = sgs.CreateTriggerSkill{
	name = "#nyarz_chuanwu_buff",
	events = {sgs.EventPhaseStart},
	frequency = sgs.Skill_Compulsory,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		if player:getPhase() ~= sgs.Player_NotActive then return false end
		for _,target in sgs.qlist(room:getAlivePlayers()) do
			local all = target:getTag("nyarz_chuanwu"):toString():split("+")
			if (not all) or (#all <= 0) then 
			else
				room:sendCompulsoryTriggerLog(target, "nyarz_chuanwu", true, true)
				for _,skill in ipairs(all) do
					room:acquireSkill(target, skill)
					if target:isDead() then break end
				end
				target:removeTag("nyarz_chuanwu")
			end
		end
	end,
	can_trigger = function(self, target)
		return target and target:isAlive()
	end,
}

nyarz_bihun = sgs.CreateTriggerSkill{
	name = "nyarz_bihun",
	events = {sgs.CardFinished},
	frequency = sgs.Skill_Compulsory,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		local use = data:toCardUse()
		if not (use.card:isKindOf("BasicCard") or use.card:isNDTrick()) then return false end
		if player:isDead() then return false end
		if use.card:subcardsLength() <= 0 then return false end
		--if room:getCardPlace(use.card:getEffectiveId()) == sgs.Player_PlaceHand then return false end
		local targets = sgs.SPlayerList()
		for _,to in sgs.qlist(use.to) do
			if to:isAlive() and to:objectName() ~= player:objectName() then targets:append(to) end
		end
		if targets:isEmpty() then return false end
		--room:sendCompulsoryTriggerLog(player, self:objectName(), true, true)
		local target = room:askForPlayerChosen(player, targets, self:objectName(), "@nyarz_bihun:"..use.card:objectName(), false, true)
		room:broadcastSkillInvoke(self:objectName())
		room:obtainCard(target, use.card, true)
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName())
	end,
}

nyarz_jianhe = sgs.CreateViewAsSkill
{
	name = "nyarz_jianhe",
	n = 999,
	view_filter = function(self, selected, to_select)
		if #selected > 0 then
			return getTypeString(selected[1]) == getTypeString(to_select)
		else
			return true
		end
	end,
	view_as = function(self, cards)
		if #cards > 1 then
			local cc = nyarz_jianheCard:clone()
			for _,card in ipairs(cards) do
				cc:addSubcard(card)
			end 
			return cc
		end
	end,
	enabled_at_play = function(self, player)
		return true
	end
}

nyarz_jianheCard = sgs.CreateSkillCard
{
	name = "nyarz_jianhe",
	will_throw = false,
	filter = function(self, targets, to_select)
		local mark = string.format("&nyarz_jianhe_%s+#%s-PlayClear", "skill", sgs.Self:objectName())
		return #targets < 1 and to_select:getMark(mark) == 0
	end,
	on_effect = function(self, effect)
		local room = effect.from:getRoom()
		local player = effect.from

		local log = sgs.LogMessage()
		log.type = "$RecastCard"
		log.from = effect.from
		log.card_str = table.concat(sgs.QList2Table(self:getSubcards()), "+")
		room:sendLog(log)

		local reason = sgs.CardMoveReason(sgs.CardMoveReason_S_REASON_RECAST, effect.from:objectName(), self:objectName(), "")
		local move = sgs.CardsMoveStruct(self:getSubcards(), nil, sgs.Player_DiscardPile, reason)
		room:moveCardsAtomic(move, true)

		if player:isAlive() then player:drawCards(self:subcardsLength(), "recast") end
		if effect.to:isDead() then return false end
		local ctype = getTypeString(sgs.Sanguosha:getCard(self:getSubcards():at(0)))
		local prompt = string.format("@nyarz_jianhe:%s::%s:", self:subcardsLength(), ctype)

		if ctype == "BasicCard" then
			room:setPlayerMark(effect.to, "nyarz_jianhe_type", 1)
		elseif ctype == "TrickCard" then
			room:setPlayerMark(effect.to, "nyarz_jianhe_type", 2)
		else
			room:setPlayerMark(effect.to, "nyarz_jianhe_type", 3)
		end
		room:setPlayerMark(effect.to, "nyarz_jianhe", self:subcardsLength())

		local recast = room:askForExchange(effect.to, self:objectName(), self:subcardsLength(), self:subcardsLength(), true, prompt, true, ctype)
		if recast then
			local log2 = sgs.LogMessage()
			log2.type = "$RecastCard"
			log2.from = effect.to
			log2.card_str = table.concat(sgs.QList2Table(recast:getSubcards()), "+")
			room:sendLog(log2)

			local reason1 = sgs.CardMoveReason(sgs.CardMoveReason_S_REASON_RECAST, effect.to:objectName(), self:objectName(), "")
			local move1 = sgs.CardsMoveStruct(recast:getSubcards(), nil, sgs.Player_DiscardPile, reason1)
			room:moveCardsAtomic(move1, true)
			if effect.to:isAlive() then effect.to:drawCards(self:subcardsLength(), "recast") end
		else
			room:damage(sgs.DamageStruct(self:objectName(), effect.from, effect.to, 1, sgs.DamageStruct_Thunder))
		end
		if effect.to:isAlive() and effect.from:isAlive() then
			local items = {"card", "skill"}
			local choices = {}
			for _,item in ipairs(items) do
				local mark = string.format("&nyarz_jianhe_%s+#%s-PlayClear", item, effect.from:objectName())
				if effect.to:getMark(mark) <= 0 then
					table.insert(choices, item)
				end
			end
			local data = sgs.QVariant()
			data:setValue(effect.to)
			local choice = room:askForChoice(player, self:objectName(), table.concat(choices, "+"), data)

			local log3 = sgs.LogMessage()
			log3.type = "$nyarz_jianhe_chosen"
			log3.from = effect.from
			log3.arg = "nyarz_jianhe:"..choice
			room:sendLog(log3)

			local mark = string.format("&nyarz_jianhe_%s+#%s-PlayClear", choice, effect.from:objectName())
			room:setPlayerMark(effect.to, mark, 1)
		end
	end 
}

nyarz_jianhe_buff = sgs.CreateProhibitSkill{
	name = "#nyarz_jianhe_buff",
	is_prohibited = function(self, from, to, card)
		if from and to and card and (not card:isKindOf("SkillCard")) then
			local mark = string.format("&nyarz_jianhe_%s+#%s-PlayClear", "card", from:objectName())
			return to:getMark(mark) > 0
		end
	end,
}

nyarz_zhanghua:addSkill(nyarz_chuanwu)
nyarz_zhanghua:addSkill(nyarz_chuanwu_buff)
nyarz_zhanghua:addSkill(nyarz_bihun)
nyarz_zhanghua:addSkill(nyarz_jianhe)
nyarz_zhanghua:addSkill(nyarz_jianhe_buff)
extension:insertRelatedSkills("nyarz_chuanwu", "#nyarz_chuanwu_buff")
extension:insertRelatedSkills("nyarz_jianhe", "#nyarz_jianhe_buff")

sgs.LoadTranslationTable{
	["nyarz_zhanghua"] = "群阴·张华",
	["&nyarz_zhanghua"] = "张华",
	["#nyarz_zhanghua"] = "双剑化龙",
	["designer:nyarz_zhanghua"] = "Nyarz",
 
	["nyarz_chuanwu"] = "穿屋",
	[":nyarz_chuanwu"] = "锁定技，你造成或受到伤害后，须失去一个技能直到回合结束，然后摸X张牌（X为你的攻击范围）。",
	["nyarz_bihun"] = "弼昏",
	[":nyarz_bihun"] = "锁定技，你使用的基本牌或普通锦囊牌结算后，令此牌目标包含的一名其他角色获得之。",
	["@nyarz_bihun"] = "你须令一名目标角色获得此【%src】",
	["nyarz_jianhe"] = "剑合",
	[":nyarz_jianhe"] = "出牌阶段，你可以选择一名角色并重铸任意至少两张相同类型的牌，除非其重铸等张与你重铸的牌类型相同的牌，否则其受到1点雷电伤害。\
	然后你选择本阶段未为该角色选择的一项：①本阶段不能对其使用牌；②本阶段不能对其发动“剑合”。",
	["@nyarz_jianhe"] = "请重铸 %src 张 %arg <br/>或取消并受到1点雷电伤害",
	["nyarz_jianhe:card"] = "本阶段不能对其使用牌",
	["nyarz_jianhe:skill"] = "本阶段不能对其发动“剑合”",
	["nyarz_jianhe_card"] = "剑合：牌",
	["nyarz_jianhe_skill"] = "剑合：技",
	["$nyarz_jianhe_chosen"] = "%from 选择了 %arg",

	["$nyarz_chuanwu1"] = "祝融侵库，剑怀远志。",
	["$nyarz_chuanwu2"] = "斩蛇穿屋，其志绥远。",
	["$nyarz_bihun1"] = "辅弼天家，以扶朝纲。",
	["$nyarz_bihun2"] = "为国治政，尽忠匡辅。",
	["$nyarz_jianhe1"] = "身临朝阙，腰悬太阿。",
	["$nyarz_jianhe2"] = "位登三事，当配龙泉。",
	["~nyarz_zhanghua"] = "桑化为柏，此非不祥乎？",
}