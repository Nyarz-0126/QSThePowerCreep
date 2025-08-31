-- 凌统
nyarz_lingtong = sgs.General(extension, "nyarz_lingtong", "wu", 4, true, false, false)

local function nyarz_xuanfeng_real(self, event, player, data)
	local room = player:getRoom()
	if player:isDead() then return end
	local targets = sgs.SPlayerList()
	for i = 1, 2, 1 do
		local prompt
		if i == 1 then prompt = "@nyarz_xuanfeng"
		else prompt = "nyarz_xuanfeng_discard" end

		local ctargets = sgs.SPlayerList()
		for _,p in sgs.qlist(room:getOtherPlayers(player)) do
			if (not p:isNude()) then
				ctargets:append(p)
			end
		end

		if ctargets:isEmpty() then break end

		local target = room:askForPlayerChosen(player, ctargets, self:objectName(), prompt, true, true)
		if target then
			if i == 1 then room:broadcastSkillInvoke(self:objectName()) end
			if (not targets:contains(target)) then targets:append(target) end

			local card = room:askForCardChosen(player, target, "he", self:objectName())
			room:throwCard(card, target, player)
		else
			break
		end
		if player:isDead() then return end
	end
	if targets:isEmpty() then return end
	if player:isDead() then return end
	if player:getPhase() ~= sgs.Player_NotActive then
		local ntargets = sgs.SPlayerList()
		for _,target in sgs.qlist(targets) do
			if target:isAlive() then ntargets:append(target) end
		end
		if ntargets:isEmpty() then return end
		local target = room:askForPlayerChosen(player, ntargets, "nyarz_xuanfeng_damageto", "nyarz_xuanfeng_damage", true, true)
		if target then 
			room:broadcastSkillInvoke(self:objectName())
			room:damage(sgs.DamageStruct(self:objectName(), player, target, 1, sgs.DamageStruct_Normal)) 
		end
	end
end

nyarz_xuanfeng = sgs.CreateTriggerSkill{
	name = "nyarz_xuanfeng",
	events = {sgs.CardsMoveOneTime},
	frequency = sgs.Skill_NotFrequent,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		if room:getTag("FirstRound"):toBool() then return false end
		local move = data:toMoveOneTime()
		if move.from and move.from:objectName() == player:objectName()
		and ((move.from_places:contains(sgs.Player_PlaceHand)) or (move.from_places:contains(sgs.Player_PlaceEquip))) then
			if move.card_ids:length() >= 2 then nyarz_xuanfeng_real(self, event, player, data) end
			for i = 0, move.card_ids:length() - 1, 1 do
				if not player:isAlive() then return false end
				if move.from_places:at(i) == sgs.Player_PlaceEquip then
					nyarz_xuanfeng_real(self, event, player, data)
				end
			end
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName())
	end,
}

nyarz_yongjin = sgs.CreateViewAsSkill
{
	name = "nyarz_yongjin",
	n = 99,
	tiansuan_type = "recast,move,all",
	view_filter = function(self, selected,to_select)
		local choice = sgs.Self:getTag("nyarz_yongjin"):toString()
		if string.find(choice, "move") then return false end
		return #selected < 2
	end,
	view_as = function(self, cards)
		local card = nyarz_yongjinCard:clone()
		local choice = sgs.Self:getTag("nyarz_yongjin"):toString()
		card:setUserString(choice)
		if string.find(choice, "move") then
			if #cards == 0 then return card end
		else
			if #cards > 0 then
				for _,cc in ipairs(cards) do
					card:addSubcard(cc)
				end
				return card
			end
		end
	end,
	enabled_at_play = function(self, player)
		return (not player:hasUsed("#nyarz_yongjin"))
	end
}

nyarz_yongjinCard = sgs.CreateSkillCard
{
	name = "nyarz_yongjin",
	target_fixed = true,
	will_throw = false,
	feasible = function(self, targets, player)
		local choice = self:getUserString()
		if string.find(choice, "recast") then return true end
		local room = sgs.Sanguosha:currentRoom()
		return room:canMoveField("ej")
	end,
	on_use = function(self, room, source, targets)
		local choice = self:getUserString() or "recast"
		if string.find(choice, "recast") or string.find(choice,"all")
		and self:subcardsLength() > 0 then
			local log = sgs.LogMessage()
			log.from = source
			log.type = "$RecastCard"
			log.card_str = table.concat(sgs.QList2Table(self:getSubcards()), "+")
			room:sendLog(log)
	
			local reason = sgs.CardMoveReason(sgs.CardMoveReason_S_REASON_RECAST, source:objectName(), self:objectName(), "")
			room:moveCardTo(self, nil, nil, sgs.Player_DiscardPile, reason)
			if source:isDead() then return false end
			source:drawCards(self:subcardsLength(), "recast")
		end

		if source:isDead() then return false end
		if room:canMoveField("ej") 
		and (string.find(choice, "move") or string.find(choice,"all")) then
			room:moveField(source, self:objectName(), true, "ej")
		end

		if source:isDead() then return false end
		if string.find(choice,"all") then
			room:loseHp(source, 1)
			if source:isDead() then return false end
			source:drawCards(1, self:objectName())
		end
	end
}

nyarz_lingtong:addSkill(nyarz_xuanfeng)
nyarz_lingtong:addSkill(nyarz_yongjin)

sgs.LoadTranslationTable{
	["nyarz_lingtong"] = "群阴·凌统",
	["&nyarz_lingtong"] = "凌统",
	["#nyarz_lingtong"] = "乘帆破浪",
	["designer:nyarz_lingtong"] = "Nyarz",

	["nyarz_xuanfeng"] = "旋风",
	[":nyarz_xuanfeng"] = "当你失去装备区的一张牌后，或一次性失去两张牌后，你可以弃置至多两名其他角色的共计至多两张牌。若此时在你的回合内，你可以对其中一名角色造成1点伤害。",
	["@nyarz_xuanfeng"] = "你可以发动“旋风”弃置至多两名其他角色的共计至多两张牌",
	["nyarz_xuanfeng_discard"] = "你可以再弃置一名其他角色的一张牌",
	["nyarz_xuanfeng_damage"] = "你可以对其中一名目标角色造成1点伤害",
	["nyarz_xuanfeng_damageto"] = "旋风",
	["nyarz_yongjin"] = "勇进",
	[":nyarz_yongjin"] = "出牌阶段限一次，你可以选择一项执行：\
	①重铸至多两张牌；\
	②移动场上一张牌；\
	背水：失去一点体力并摸一张牌。",
	["nyarz_yongjin:recast"] = "重铸至多两张牌",
	["nyarz_yongjin:move"] = "移动场上一张牌",
	["nyarz_yongjin:all"] = "背水：失去一点体力并摸一张牌",

	["$nyarz_xuanfeng1"] = "沙场捕虏击旋踵，麾下分炙歌大风。",
	["$nyarz_xuanfeng2"] = "袭如霹雳摧高阙，进如大浪卷狂风。",
	["$nyarz_xuanfeng3"] = "风火急袭荡敌寇，剑阙甲裂惊旋风。",
	["$nyarz_xuanfeng4"] = "龙卷江水浪滔天，且看虎贲击潮头。",
	["$nyarz_yongjin1"] = "此间狭路相逢，安敢逡巡畏战。",
	["$nyarz_yongjin2"] = "寇纵有千万，吾亦进而击之。",
	["~nyarz_lingtong"] = "恨未死沙场，而亡于病榻。",
}