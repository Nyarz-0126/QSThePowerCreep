-- 曹丕
nyarz_caopi = sgs.General(extension, "nyarz_caopi$", "wei", 3, true, false, false)

nyarz_xingshang = sgs.CreateTriggerSkill{
	name = "nyarz_xingshang",
	events = {sgs.Death, sgs.EventPhaseStart},
	frequency = sgs.Skill_Frequent,
	on_trigger = function(self, event, player, data, room)
		if event == sgs.EventPhaseStart then
			if player:getPhase() == sgs.Player_Start then
				local target = room:askForPlayerChosen(player, room:getOtherPlayers(player), self:objectName(), "@nyarz_xingshang", true, true)
				if target then
					room:broadcastSkillInvoke(self:objectName())
					room:setPlayerMark(target, "nyarz_xingshangfrom"..player:objectName(), 1)
					room:loseHp(target, 1)
				end
			end
		elseif event == sgs.Death then
			local death = data:toDeath()
			if death.who:objectName() ~= player:objectName()
			and room:askForSkillInvoke(player, self:objectName(), sgs.QVariant("death")) then
				room:broadcastSkillInvoke(self:objectName())
				if player:isWounded() then
					room:recover(player, sgs.RecoverStruct(self:objectName(), player, 1))
				end
				if player:isAlive() then
					room:drawCards(player, 1, self:objectName())
				end
			end
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName()) and target:isAlive()
	end,
}

nyarz_xingshang_dying = sgs.CreateTriggerSkill{
	name = "#nyarz_xingshang_dying",
	events = {sgs.EnterDying,sgs.QuitDying},
	frequency = sgs.Skill_NotFrequent,
	on_trigger = function(self, event, player, data, room)
		for _,p in sgs.qlist(room:findPlayersBySkillName("nyarz_xingshang")) do
			if player:isDead()
			or p:isDead()
			or player:getMark("nyarz_xingshangfrom"..p:objectName()) == 0 then
				return false
			end

			if event == sgs.EnterDying and (not player:isNude()) then
				local give = sgs.Sanguosha:cloneCard("jink", sgs.Card_SuitToBeDecided, -1)
				give:addSubcards(player:getHandcards())
				give:addSubcards(player:getEquips())
				give:deleteLater()
				room:setPlayerMark(p, "nyarz_xingshang_"..player:objectName().."-Clear", give:subcardsLength())
				room:sendCompulsoryTriggerLog(p, "nyarz_xingshang", true, true)
				room:obtainCard(p, give, self:objectName(), false)
			elseif event == sgs.QuitDying and (not p:isNude()) and p:getMark("nyarz_xingshang_"..player:objectName().."-Clear") > 0 then
				local n = p:getMark("nyarz_xingshang_"..player:objectName().."-Clear")
				room:setPlayerMark(p, "nyarz_xingshang_"..player:objectName().."-Clear", 0)
				room:sendCompulsoryTriggerLog(p, "nyarz_xingshang", true, true)
				local give = room:askForExchange(p, "nyarz_xingshang", n, n, true, "xsreturn:"..player:getGeneralName()..":"..n, false)
				room:giveCard(p, player, give, self:objectName(), false)
			end
		end
	end,
	can_trigger = function(self, target)
		return target 
	end,
}

nyarz_fangzu = sgs.CreateTriggerSkill{
	name = "nyarz_fangzu",
	events = {sgs.Damaged},
	frequency = sgs.Skill_NotFrequent,
	on_trigger = function(self, event, player, data, room)
		local damage = data:toDamage()
		local count = damage.damage
		player:setTag("nyarz_fangzu_from", ToData(damage.from))
		for i = 1, count, 1 do
			if player:isDead() then return false end
        	room:setPlayerMark(player, "nyarz_fangzu_count-Clear", count-i)
			local target = room:askForPlayerChosen(player, room:getOtherPlayers(player), self:objectName(), "@nyarz_fangzu", true, true)
			if not target then return false end

			room:broadcastSkillInvoke(self:objectName())
			local n = player:getLostHp()
			local choice = room:askForChoice(player, self:objectName(), "turn="..n.."+discard="..n, ToData(target))
			if string.find(choice, "turn") then
				room:drawCards(target, n, self:objectName())
				if target:isAlive() then
					target:turnOver()
				end
			elseif string.find(choice, "discard") then
				room:askForDiscard(target, self:objectName(), n, n, false, true)
				if target:isAlive() then
					room:loseHp(target, 1)
				end
			end
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName()) and target:isAlive()
	end,
}

nyarz_songwei = sgs.CreateTriggerSkill{
	name = "nyarz_songwei$",
	events = {sgs.FinishJudge},
	frequency = sgs.Skill_Frequent,
	on_trigger = function(self, event, player, data, room)
		for _,p in sgs.qlist(room:getOtherPlayers(player)) do
			if p:hasLordSkill(self:objectName())
			and p:isAlive()
			and room:askForSkillInvoke(p, self:objectName(), sgs.QVariant("draw")) then
				room:broadcastSkillInvoke(self:objectName())
				room:drawCards(p, 1, self:objectName())
			end
		end
	end,
	can_trigger = function(self, target)
		return target and target:getKingdom() == "wei"
	end,
}

nyarz_caopi:addSkill(nyarz_xingshang)
nyarz_caopi:addSkill(nyarz_xingshang_dying)
nyarz_caopi:addSkill(nyarz_fangzu)
nyarz_caopi:addSkill(nyarz_songwei)
extension:insertRelatedSkills("nyarz_xingshang", "#nyarz_xingshang_dying")

sgs.LoadTranslationTable{
	["nyarz_caopi"] = "群阴·曹丕",
	["&nyarz_caopi"] = "曹丕",
	["#nyarz_caopi"] = "帝王山河",
	["designer:nyarz_caopi"] = "Nyarz",

	["nyarz_xingshang"] = "行殇",
	[":nyarz_xingshang"] = "准备阶段，你可以令一名其他角色失去1点体力，该角色于本局游戏内进入濒死状态时，你获得其所有牌，当其脱离濒死状态时，你交给其等量的牌。\
	一名其他角色死亡后，你回复1点体力并摸1张牌。",
	["nyarz_xingshang:death"] = "你可以回复1点体力并摸1张牌",
	["@nyarz_xingshang"] = "你可以令一名其他角色失去1点体力",
	["xsreturn"] = "请选择要交还 %src 的 %arg 张牌",
	["nyarz_fangzu"] = "放逐",
	[":nyarz_fangzu"] = "在你受到1点伤害后，你可以选择一项令一名其他角色执行：①其摸X张牌并翻面；②其弃置X张牌并失去1点体力。（X为你已损失的体力值）",
	["@nyarz_fangzu"] = "你可以放逐一名其他角色",
	["nyarz_fangzu:turn"] = "令其摸%src张牌并翻面",
	["nyarz_fangzu:discard"] = "令其弃置%src张牌并失去1点体力",
	["nyarz_songwei"] = "颂威",
	[":nyarz_songwei"] = "主公技，其他魏势力角色的判定牌生效后，你可以摸一张牌。",
	["nyarz_songwei:draw"] = "你可以摸一张牌",

	["$nyarz_xingshang1"] = "群燕辞归鹄南翔，念君客游思断肠。",
	["$nyarz_xingshang2"] = "霜露纷兮交下，木叶落兮凄凄。",
	["$nyarz_fangzu1"] = "花开叶落，叶落花开，生世永不见。",
	["$nyarz_fangzu2"] = "感心动耳，荡气回肠，莫再回望。",
	["$nyarz_songwei1"] = "锦绣河山，尽归朕有。",
	["$nyarz_songwei2"] = "四海内外，皆在我的手中。",
	["~nyarz_caopi"] = "朕的兄弟们，在哪里。",
}
-- AI
--行殇

sgs.ai_skill_invoke.nyarz_xingshang = true

sgs.ai_skill_playerchosen.nyarz_xingshang = function(self, targets)
    self:sort(self.enemies, "hp")
    for _,enemy in ipairs(self.enemies) do
        if enemy:getHp() == 1 then return enemy end
    end
    for _,enemy in ipairs(self.enemies) do
        if enemy:getMark("nyarz_xingshangfrom"..self.player:objectName()) == 0 then return enemy end
    end
    if #self.enemies > 0 then return self.enemies[1] end
    return nil
end

sgs.ai_playerchosen_intention.nyarz_xingshang = function(self, from, to)
    sgs.updateIntention(from, to, 80)
end

--放逐

sgs.ai_skill_playerchosen.nyarz_fangzu = function(self, targets)
	self:sort(self.friends_noself,"handcard")
	for _,friend in ipairs(self.friends_noself)do
		if not friend:faceUp() then
			return friend
		end
	end

	local n = self.player:getLostHp()
	if n > 2 and self.player:getMark("nyarz_fangzu_count-Clear") > 0 then
		for _,friend in ipairs(self.friends_noself) do
			return friend
		end
	end

	self:sort(self.enemies)
	for _,enemy in ipairs(self.enemies)do
		if self:toTurnOver(enemy,n,"fangzhu") then
			return enemy
		end
	end

	return self.player:getTag("nyarz_fangzu_from"):toPlayer()
end

sgs.ai_skill_choice["nyarz_fangzu"] = function(self, choices, data)
	local target = data:toPlayer()
    choices = choices:split("+")
    if self:isFriend(target) 
    or (target:faceUp() and target:getHp() > 1 and target:getHandcardNum() >= self.player:getLostHp())then
        for _,p in ipairs(choices) do
            if string.find(p, "turn") then return p end
        end
    end
    for _,p in ipairs(choices) do
        if string.find(p, "discard") then return p end
    end
end

sgs.ai_playerchosen_intention.nyarz_fangzu = function(self,from,to)
	return sgs.ai_playerchosen_intention.fangzhu(self,from,to)
end

sgs.ai_need_damaged.nyarz_fangzu = function (self,attacker,player)
	if not player:hasSkill("nyarz_fangzu") then return false end
	local enemies = self:getEnemies(player)
	if #enemies<1 then return false end
	self:sort(enemies,"defense")
	for _,enemy in ipairs(enemies)do
		if player:getLostHp()<1 and self:toTurnOver(enemy,player:getLostHp()+1) then
			return true
		end
	end
	local friends = self:getFriends(player, true)
	self:sort(friends,"defense")
	for _,friend in ipairs(friends)do
		if not self:toTurnOver(friend,player:getLostHp()+1) then return true end
	end
	return false
end

--颂威

sgs.ai_skill_invoke.nyarz_songwei = true