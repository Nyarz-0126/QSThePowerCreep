-- 魏武大帝
nyarz_caocao_god = sgs.General(extension, "nyarz_caocao_god", "god", 7, true, false, false, 3)

local nyarz_xionglve_requireds = {
	["nyarz_spxianjin"] = "nyarz_spyuqi",
	["nyarz_spshanshen"] = "nyarz_spyuqi",
	["nyarz_zili"] = "nyarz_quanji",
	["nyarz_jinqu"] = "nyarz_qizhi",
	["nyarz_jici"] = "nyarz_gushe",
}

nyarz_xionglve = sgs.CreateTriggerSkill{
	name = "nyarz_xionglve",
	events = {sgs.RoundStart},
	frequency = sgs.Skill_Compulsory,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		local n = player:getMark("nyarz_xionglve")
		room:sendCompulsoryTriggerLog(player, self:objectName(), true, true)
		if n >= 5 then 
			room:loseMaxHp(player, 1) 
			return false 
		end

		local bans = {}
		local names = {}
		for _, p in sgs.qlist(room:getPlayers()) do
			table.insert(bans, p:getGeneralName())
			if p:getGeneral2() then table.insert(bans, p:getGeneral2Name()) end
		end
		for _, general in ipairs(sgs.Sanguosha:getLimitedGeneralNames("wei")) do
			if table.contains(bans, general) then
				continue
			end

			for _, skill in sgs.qlist(sgs.Sanguosha:getGeneral(general):getVisibleSkillList()) do
				local name = skill:objectName()
				local required = nyarz_xionglve_requireds[name]
				if not player:hasSkill(name)
				and not skill:isLordSkill()
				and not skill:isAttachedLordSkill()
				and (required == nil or player:hasSkill(required)) then
					table.insert(names, name)
				end
			end
		end
		if #names == 0 then return end

		local selectall = player:getState() == "online"
		local prompt = string.format("selectall:%s:", player:objectName())
		for _, p in sgs.qlist(room:getAllPlayers()) do
			if selectall and p:getState() == "online" and not room:askForSkillInvoke(p, self:objectName(), sgs.QVariant(prompt)) then
				selectall = false
			end
		end
		if not selectall then
			while #names+n > 5 do
				names[math.random(1, #names)] = names[#names]
				names[#names] = nil
			end
		end

		local choice = room:askForChoice(player, self:objectName(), table.concat(names, "+"))
		room:addPlayerMark(player, "nyarz_xionglve")
		room:acquireSkill(player, choice)
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName())
	end,
}

nyarz_guixin = sgs.CreateTriggerSkill{
	name = "nyarz_guixin",
	events = {sgs.CardsMoveOneTime},
	frequency = sgs.Skill_Compulsory,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		if room:getTag("FirstRound"):toBool() then return false end
		local move = data:toMoveOneTime()
		if move.card_ids:length() < 2 then return false end
		if move.to
		and move.to:objectName() ~= player:objectName()
		and move.to_place == sgs.Player_PlaceHand
		and move.to:getHandcardNum() > player:getHandcardNum() then
			local card_ids = sgs.IntList()
			for _,id in sgs.qlist(move.card_ids) do
				if room:getCardOwner(id):objectName() == move.to:objectName() then
					card_ids:append(id)
				end
			end
			if card_ids:length() < 2 then return false end
			local owner = room:findPlayerByObjectName(move.to:objectName())
			room:sendCompulsoryTriggerLog(player, self:objectName(), true, true)
			room:fillAG(card_ids, owner)
			local give = room:askForAG(owner, card_ids, false, self:objectName(), "nyarz_guixingive:"..player:getGeneralName())
			room:clearAG(owner)

			room:setPlayerMark(player, "lock_nyarz_guixin", 1)
			room:obtainCard(player, sgs.Sanguosha:getCard(give), false)
			room:setPlayerMark(player, "lock_nyarz_guixin", 0)
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName()) and target:getMark("lock_nyarz_guixin") == 0
	end,
}

nyarz_caocao_god:addSkill(nyarz_xionglve)
nyarz_caocao_god:addSkill(nyarz_guixin)

sgs.LoadTranslationTable{
	["nyarz_caocao_god"] = "群阴·魏武大帝",
	["&nyarz_caocao_god"] = "曹操",
	["#nyarz_caocao_god"] = "魏武大帝",
	["designer:nyarz_caocao_god"] = "Nyarz",

	["nyarz_xionglve"] = "雄略",
	[":nyarz_xionglve"] = "锁定技，每轮开始时，你随机抽取5-X个来自未上场魏势力角色的技能，然后选择一个获得。（X为游戏轮数）若你未因此获得技能，你失去一点体力上限。",
	["nyarz_xionglve:selectall"] = "你是否同意 %src 自选“雄略”技能",
	["nyarz_guixin"] = "归心",
	[":nyarz_guixin"] = "锁定技，<font color=#800><b>锁环技，</b></font>一名其他角色一次性获得至少两张牌时，若手牌数大于你，其须交给你其中一张牌。",
	["nyarz_guixingive"] = "请选择一张交给%src的牌",



	["$nyarz_xionglve1"] = "雄略",
	["$nyarz_xionglve2"] = "雄略",
	["$nyarz_guixin1"] = "归心",
	["$nyarz_guixin2"] = "归心",
	["~nyarz_caocao_god"] = "群阴·魏武大帝",
}