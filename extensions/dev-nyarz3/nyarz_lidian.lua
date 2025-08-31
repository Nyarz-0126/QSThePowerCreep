nyarz_lidian = sgs.General(extension, "nyarz_lidian", "wei", 3, true, true, false)

nyarz_wangxi = sgs.CreateTriggerSkill{
	name = "nyarz_wangxi",
	events = {sgs.Damage,sgs.Damaged},
	frequency = sgs.Skill_NotFrequent,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		local target
		local damage = data:toDamage()
		if event == sgs.Damage then
			if damage.to and damage.to:isAlive() then
				target = damage.to
			end
		end
		if event == sgs.Damaged then
			if damage.from and damage.from:isAlive() then
				target = damage.from
			end
		end
		if target and target:objectName() == player:objectName() then target = nil end
		local prompt
		for i = 1, damage.damage, 1 do
			if target and target:isAlive() then
				room:setPlayerFlag(target, "nyarz_wangxi_target")
				prompt = string.format("give:%s:", target:getGeneralName())
			else
				prompt = "draw"
			end
			if room:askForSkillInvoke(player, self:objectName(), sgs.QVariant(prompt)) then
				room:broadcastSkillInvoke(self:objectName())
				if target and target:isAlive() then
					room:setPlayerFlag(target, "-nyarz_wangxi_target")
				end

				player:drawCards(2, self:objectName())
				if target and target:isAlive() and player:isAlive() then
					local give = room:askForExchange(player, self:objectName(), 1, 1, true, "@@nyarz_wangxi:"..target:getGeneralName(), false)
					if give then room:giveCard(player, target, give, self:objectName(), false) end
				end
				if player:isDead() then
					return false
				end
			else
				return false
			end
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName())
		and target:isAlive()
	end,
}

nyarz_xunxun = sgs.CreateTriggerSkill{
	name = "nyarz_xunxun",
	events = {sgs.CardsMoveOneTime},
	frequency = sgs.Skill_NotFrequent,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		if room:getTag("FirstRound"):toBool() then return false end
		local move = data:toMoveOneTime()
		if move.to and move.to:objectName() == player:objectName() and move.to_place == sgs.Player_PlaceHand then else return false end
		if move.reason.m_skillName == self:objectName() then return false end
		local n = 0
		if player:getMark("&nyarz_xunxun") <= 1 then
			n = 1
			room:setPlayerMark(player, "&nyarz_xunxun", 2)
		else
			n = 2
			room:setPlayerMark(player, "&nyarz_xunxun", 1)
		end
		if room:askForSkillInvoke(player, self:objectName(), sgs.QVariant("draw:"..n)) then
			room:broadcastSkillInvoke(self:objectName())
			player:drawCards(n, self:objectName())
			local down = room:askForExchange(player, self:objectName(), 1, 1, true, "@@nyarz_xunxun", false)
			if down then
				room:moveCardsToEndOfDrawpile(player, down:getSubcards(), self:objectName())
			end
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName())
	end,
}

nyarz_lidian:addSkill(nyarz_wangxi)
nyarz_lidian:addSkill(nyarz_xunxun)

sgs.LoadTranslationTable{
	["nyarz_lidian"] = "群阴·李典",
	["&nyarz_lidian"] = "李典",
	["#nyarz_lidian"] = "儒雅之士",
	["designer:nyarz_lidian"] = "Nyarz",

	["nyarz_wangxi"] = "忘隙",
	[":nyarz_wangxi"] = "当你造成/受到1点伤害后，你可以摸两张牌。然后若受伤角色/伤害来源存在且不为你，你交给其一张牌。",
	["nyarz_wangxi:draw"] = "你可以发动“忘隙”摸两张牌",
	["nyarz_wangxi:give"] = "你可以发动“忘隙”摸两张牌并交给 %src 一张牌",
	["@@nyarz_wangxi"] = "请交给 %src 一张牌",
	["nyarz_xunxun"] = "恂恂",
	[":nyarz_xunxun"] = "当你不因此技能获得牌时，你可以摸X张牌，然后将一张牌置于牌堆底。（X为1  2的循环）",
	["nyarz_xunxun:draw"] = "你可以发动“恂恂”摸%src张牌并将一张牌置于牌堆底",
	["@@nyarz_xunxun"] = "请将一张牌置于牌堆底",

	["$nyarz_wangxi1"] = "小隙沉舟，同心方可戮力。",
	["$nyarz_wangxi2"] = "为天下苍生，自当化解私怨。",
	["$nyarz_xunxun1"] = "吾乃儒雅之士，不须与诸将争功。",
	["$nyarz_xunxun2"] = "读诗书，尚礼仪，守纲常。",
	["~nyarz_lidian"] = "恩遇及此，惶恐至极。",
}