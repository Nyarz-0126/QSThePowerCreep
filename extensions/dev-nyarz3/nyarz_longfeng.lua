nyarz_longfeng = sgs.General(extension, "nyarz_longfeng", "shu", 4, true, false, false)

nyarz_youlongVS = sgs.CreateZeroCardViewAsSkill
{
	name = "nyarz_youlong",
	view_as = function(self)
		if sgs.Sanguosha:getCurrentCardUseReason() == sgs.CardUseStruct_CARD_USE_REASON_RESPONSE_USE then
			local pattern = sgs.Sanguosha:getCurrentCardUsePattern()
			if pattern == "@@nyarz_youlong" then
				pattern = sgs.Self:property("nyarz_youlong_card"):toString()
			elseif pattern == "Jink" then
				pattern = "jink"
			end
			if string.find(pattern, "peach") and string.find(pattern, "analeptic") then
				if sgs.Self:getMark("nyarz_youlong_analeptic_lun") == 0 then 
					pattern = "analeptic"
				elseif sgs.Self:getMark("nyarz_youlong_peach_lun") == 0 then 
					pattern = "peach" 
				end
			end
			local card = nyarz_youlongCard:clone()
			card:setUserString(pattern)
			return card
		else
			return nyarz_youlong_selectCard:clone()
		end
	end,
	enabled_at_play = function(self, player)
		return player:hasEquipArea()
	end,
	--[[enabled_at_nullification = function(self, player)
		if not player:hasEquipArea() then return false end
		if sgs.Sanguosha:getCurrentCardUseReason() == sgs.CardUseStruct_CARD_USE_REASON_RESPONSE then return false end
		if player:getChangeSkillState(self:objectName()) <= 1 then return false end
		local mark = string.format("nyarz_youlong_%s_lun", "nullification")
		return player:getMark(mark) == 0
	end,]]
	enabled_at_response = function(self, player, pattern)
		if not player:hasEquipArea() then return false end
		if pattern == "@@nyarz_youlong" then return true end
		if sgs.Sanguosha:getCurrentCardUseReason() == sgs.CardUseStruct_CARD_USE_REASON_RESPONSE then return false end

		if player:getChangeSkillState(self:objectName()) <= 1 then
			if pattern == "Slash" or string.find(pattern, "slash") then
				local all = {"slash", "fire_slash", "thunder_slash"}
				for _,slash in ipairs(all) do
					local mark = string.format("nyarz_youlong_%s_lun", slash)
					if player:getMark(mark) == 0 then
						return true
					end
				end
			elseif pattern == "Jink" or pattern == "jink" then
				local mark = string.format("nyarz_youlong_%s_lun", "jink")
				return player:getMark(mark) == 0
			elseif pattern == "Peach" or pattern == "peach" then
				local mark = string.format("nyarz_youlong_%s_lun", "peach")
				return player:getMark(mark) == 0
			elseif pattern == "Analeptic" or pattern == "analeptic" then
				local mark = string.format("nyarz_youlong_%s_lun", "analeptic")
				return player:getMark(mark) == 0
			end
			if string.find(pattern, "peach") and string.find(pattern, "analeptic") then
				return player:getMark("nyarz_youlong_peach_lun") == 0
				or player:getMark("nyarz_youlong_analeptic_lun") == 0
			end
		else
			if pattern == "nullification" then
				local mark = string.format("nyarz_youlong_%s_lun", "nullification")
				return player:getMark(mark) == 0
			end
		end
		return false 
	end,
}

nyarz_youlong_selectCard = sgs.CreateSkillCard
{
	name = "nyarz_youlong_select",
	will_throw = false,
	target_fixed = true,
	about_to_use = function(self,room,use)
		local player = use.from
		local names = {}
		for _,id in sgs.qlist(sgs.Sanguosha:getRandomCards()) do
			local card = sgs.Sanguosha:getEngineCard(id)
			if player:getChangeSkillState("nyarz_youlong") <= 1 and card:isKindOf("BasicCard") then 
				local name = card:objectName()
				if not table.contains(names, name) then
					table.insert(names, name)
				end
			elseif player:getChangeSkillState("nyarz_youlong") == 2 and card:isNDTrick() then 
				local name = card:objectName()
				if not table.contains(names, name) then
					table.insert(names, name)
				end
			end
		end
		local choices = {}
		local disable = {}
		for _,name in ipairs(names) do
			local card = sgs.Sanguosha:cloneCard(name)
			card:deleteLater()
			local mark = string.format("nyarz_youlong_%s_lun", name)
			if player:getMark(mark) == 0 and card:isAvailable(player) then
				table.insert(choices, name)
			else
				table.insert(disable, name)
			end
		end
		if #choices <= 0 then
			room:askForChoice(player, "nyarz_youlong", "cancel+nocards")
		else
			table.insert(choices, "cancel")
			local pattern = room:askForChoice(player, "nyarz_youlong", table.concat(choices, "+"), sgs.QVariant(), table.concat(disable, "+"))
			if pattern == "cancel" then return false end
			room:setPlayerProperty(player, "nyarz_youlong_card", sgs.QVariant(pattern))
			room:askForUseCard(player, "@@nyarz_youlong", "@nyarz_youlong:"..pattern)
		end
	end,
}

nyarz_youlongCard = sgs.CreateSkillCard
{
	name = "nyarz_youlong",
	will_throw = false,
	filter = function(self, targets, to_select)
		local pattern = self:getUserString()
		if pattern == "Slash" then pattern = "slash" end

		local card = sgs.Sanguosha:cloneCard(pattern, sgs.Card_SuitToBeDecided, -1)
		card:setSkillName("nyarz_youlong")
		card:deleteLater()

		if card and card:targetFixed() then
			return false
		end
		local qtargets = sgs.PlayerList()
		for _, p in ipairs(targets) do
			qtargets:append(p)
		end
		return card and card:targetFilter(qtargets, to_select, sgs.Self) and not sgs.Self:isProhibited(to_select, card, qtargets)
	end,
	feasible = function(self, targets)
		local pattern = self:getUserString()
		if pattern == "Slash" then pattern = "slash" end

		local card = sgs.Sanguosha:cloneCard(pattern, sgs.Card_SuitToBeDecided, -1)
		card:setSkillName("nyarz_youlong")
		card:deleteLater()

		local qtargets = sgs.PlayerList()
		for _, p in ipairs(targets) do
			qtargets:append(p)
		end
		if card and card:canRecast() and #targets == 0 then
			return false
		end
		return card and card:targetsFeasible(qtargets, sgs.Self) --and card:isAvailable(sgs.Self)
	end,
	on_validate = function(self, card_use)
		local player = card_use.from
		local room = player:getRoom()

		local log = sgs.LogMessage()
		log.type = "#InvokeSkill"
		log.from = player
		log.arg =  self:objectName()
		room:sendLog(log)

		if player:getChangeSkillState(self:objectName()) <= 1 then
			room:setChangeSkillState(player, self:objectName(), 2)
		else
			room:setChangeSkillState(player, self:objectName(), 1)
		end

		local equips = {}
		for i = 0, 4, 1 do
			if player:hasEquipArea(i) then
				table.insert(equips, tostring(i))
			end
		end

		local throw = room:askForChoice(player, self:objectName(), table.concat(equips,"+"), sgs.QVariant(2))
		player:throwEquipArea(tonumber(throw))
		player:drawCards(1, self:objectName())

		local pattern = self:getUserString()
		if pattern == "Slash" then 
			local choices = {}
			local all = {"slash", "fire_slash", "thunder_slash"}
			for _,slash in ipairs(all) do
				local mark = string.format("nyarz_youlong_%s_lun", slash)
				if player:getMark(mark) == 0 then
					table.insert(choices, slash)
				end
			end
			pattern = room:askForChoice(player, self:objectName(), table.concat(choices,"+"), sgs.QVariant(3))
		end

		local mark = string.format("nyarz_youlong_%s_lun", pattern)
		room:setPlayerMark(player, mark, 1)

		local card = sgs.Sanguosha:cloneCard(pattern, sgs.Card_SuitToBeDecided, -1)
		card:setSkillName("nyarz_youlong")
		return card
	end,
	on_validate_in_response = function(self, player)
		local room = player:getRoom()

		local log = sgs.LogMessage()
		log.type = "#InvokeSkill"
		log.from = player
		log.arg =  self:objectName()
		room:sendLog(log)

		if player:getChangeSkillState(self:objectName()) <= 1 then
			room:setChangeSkillState(player, self:objectName(), 2)
		else
			room:setChangeSkillState(player, self:objectName(), 1)
		end

		local equips = {}
		for i = 0, 4, 1 do
			if player:hasEquipArea(i) then
				table.insert(equips, tostring(i))
			end
		end

		local throw = room:askForChoice(player, self:objectName(), table.concat(equips,"+"), sgs.QVariant(2))
		player:throwEquipArea(tonumber(throw))
		player:drawCards(1, self:objectName())

		local pattern = self:getUserString()
		if pattern == "Slash" then 
			local choices = {}
			local all = {"slash", "fire_slash", "thunder_slash"}
			for _,slash in ipairs(all) do
				local mark = string.format("nyarz_youlong_%s_lun", slash)
				if player:getMark(mark) == 0 then
					table.insert(choices, slash)
				end
			end
			pattern = room:askForChoice(player, self:objectName(), table.concat(choices,"+"), sgs.QVariant(3))
		end

		local mark = string.format("nyarz_youlong_%s_lun", pattern)
		room:setPlayerMark(player, mark, 1)

		local card = sgs.Sanguosha:cloneCard(pattern, sgs.Card_SuitToBeDecided, -1)
		card:setSkillName("nyarz_youlong")
		return card
	end
}

nyarz_youlong = sgs.CreateTriggerSkill{
	name = "nyarz_youlong",
	events = {sgs.GameStart},
	frequency = sgs.Skill_NotFrequent,
	view_as_skill = nyarz_youlongVS,
	change_skill = true,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		return false
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName())
	end,
}

nyarz_luanfengVS = sgs.CreateZeroCardViewAsSkill
{
	name = "nyarz_luanfeng",
	view_as = function(self)
		return nyarz_luanfengCard:clone()
	end,
	enabled_at_play = function(self, player)
		return player:getMark("nyarz_luanfeng_used_lun") == 0
	end
}

nyarz_luanfengCard = sgs.CreateSkillCard
{
	name = "nyarz_luanfeng",
	filter = function(self, targets, to_select)
		return #targets < 1
	end,
	on_effect = function(self, effect)
		local room = effect.from:getRoom()
		local player = effect.from
		local target = effect.to

		room:setPlayerMark(player, "nyarz_luanfeng_used_lun", 1)
		local first = player:getMark("&nyarz_luanfeng")
		room:setPlayerMark(player, "&nyarz_luanfeng", 1)

		local hp = 3
		if first > 0 then hp = 1 end
		if target:getHp() < hp and target:isWounded() then
			room:recover(target, sgs.RecoverStruct(self:objectName(), player, hp - target:getHp()))
		end
		if target:isDead() then return false end

		local hand = 6
		if first > 0 then hand = 3 end
		if target:getHandcardNum() < hand then
			target:drawCards(hand-target:getHandcardNum(), self:objectName())
		end
		if target:isDead() then return false end
		
		for i = 0, 4, 1 do
			if not target:hasEquipArea(i) then
				target:obtainEquipArea(i)
			end
			if target:isDead() then return false end
		end
	end
}

nyarz_luanfeng = sgs.CreateTriggerSkill{
	name = "nyarz_luanfeng",
	events = {sgs.Dying},
	frequency = sgs.Skill_NotFrequent,
	view_as_skill = nyarz_luanfengVS,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		if player:getMark("nyarz_luanfeng_used_lun") > 0 then return false end
		local dying = data:toDying()
		local target = dying.who
		local _data = sgs.QVariant()
		_data:setValue(target)
		if not room:askForSkillInvoke(player, self:objectName(), _data) then return false end
		room:broadcastSkillInvoke(self:objectName())

		room:setPlayerMark(player, "nyarz_luanfeng_used_lun", 1)
		local first = player:getMark("&nyarz_luanfeng")
		room:setPlayerMark(player, "&nyarz_luanfeng", 1)

		local hp = 3
		if first > 0 then hp = 1 end
		if target:getHp() < hp and target:isWounded() then
			room:recover(target, sgs.RecoverStruct(self:objectName(), player, hp - target:getHp()))
		end
		if target:isDead() then return false end

		local hand = 6
		if first > 0 then hand = 3 end
		if target:getHandcardNum() < hand then
			target:drawCards(hand-target:getHandcardNum(), self:objectName())
		end
		if target:isDead() then return false end
		
		for i = 0, 4, 1 do
			if not target:hasEquipArea(i) then
				target:obtainEquipArea(i)
			end
			if target:isDead() then return false end
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName())
	end,
}

nyarz_longfeng:addSkill(nyarz_youlong)
nyarz_longfeng:addSkill(nyarz_youlongVS)
nyarz_longfeng:addSkill(nyarz_luanfeng)
nyarz_longfeng:addSkill(nyarz_luanfengVS)

sgs.LoadTranslationTable{
	["nyarz_longfeng"] = "群阴·卧龙凤雏",
	["&nyarz_longfeng"] = "卧龙凤雏",
	["#nyarz_longfeng"] = "青羽锦绣",
	["designer:nyarz_longfeng"] = "Nyarz",

	["nyarz_youlong"] = "游龙",
	[":nyarz_youlong"] = "转换技，若你有未废除的装备栏，你可以废除一个装备栏并摸一张牌，视为使用一张本轮未以此法使用过的：阳：基本牌；阴：普通锦囊牌。",
	[":nyarz_youlong1"] = "转换技，若你有未废除的装备栏，你可以废除一个装备栏并摸一张牌，视为使用一张本轮未以此法使用过的：阳：基本牌；<font color=\"#01A5AF\"><s>阴：普通锦囊牌。</s></font>",
	[":nyarz_youlong2"] = "转换技，若你有未废除的装备栏，你可以废除一个装备栏并摸一张牌，视为使用一张本轮未以此法使用过的：<font color=\"#01A5AF\"><s>阳：基本牌；</s></font>阴：普通锦囊牌。",
	["@nyarz_youlong"] = "请使用【%src】",
	["nyarz_youlong:0"] = "武器栏",
	["nyarz_youlong:1"] = "防具栏",
	["nyarz_youlong:2"] = "+1坐骑栏",
	["nyarz_youlong:3"] = "-1坐骑栏",
	["nyarz_youlong:4"] = "宝物栏",
	["nyarz_youlong:nocards"] = "没有可以使用的牌",
	["nyarz_luanfeng"] = "鸾凤",
	[":nyarz_luanfeng"] = "每轮限一次，出牌阶段/一名角色处于濒死状态时，你可以令一名角色/其将体力回复至3点，手牌摸至6张，恢复所有被废除的装备栏。你首次发动“鸾凤”后，令此技能中所有数字减半（向下取整）。",
	[":&nyarz_luanfeng"] = "“鸾凤”改为将体力回复至1点，手牌摸至3张",

	["$nyarz_youlong1"] = "北伐中原，龙游雍凉，声震千里魏土。",
	["$nyarz_youlong2"] = " 南安百黎，虬渡泸水，锦铺万洞蛮邦。",
	["$nyarz_luanfeng1"] = "东庭梧桐，遍着锦绣，引凤凰来栖。",
	["$nyarz_luanfeng2"] = "西蜀漫道，澄空万里，纵神鸟翱翔。",
	["~nyarz_longfeng"] = "白簇没凤躯，龙陨五丈原。",
}