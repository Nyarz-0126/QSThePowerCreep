-- 唐姬
nyarz_tangji = sgs.General(extension, "nyarz_tangji", "qun", 3, false, false, false)

nyarz_kangge = sgs.CreateTriggerSkill{
	name = "nyarz_kangge",
	events = {sgs.EventPhaseStart, sgs.CardsMoveOneTime},
	frequency = sgs.Skill_NotFrequent,
	on_trigger = function(self, event, player, data, room)
		if event == sgs.EventPhaseStart then
			if player:getPhase() == sgs.Player_Start and player:getMark("nyarz_kanggefirst") == 0 then
				local target = room:askForPlayerChosen(player, room:getOtherPlayers(player), self:objectName(), "@nyarz_kangge", false, true)
				room:broadcastSkillInvoke(self:objectName())
				room:setPlayerMark(player, "nyarz_kanggefirst", 1)
				room:setPlayerMark(target, "&nyarz_kangge", target:getMark("&nyarz_kangge")+1)
				room:setPlayerMark(target, "nyarz_kanggefrom"..player:objectName(), 1)
			end
		elseif event == sgs.CardsMoveOneTime then
			if player:getMark("nyarz_kanggefirst") == 0 then return false end
			if player:getMark("nyarz_kanggerecord-Clear") > 6 then return false end
			if room:getTag("FirstRound"):toBool() then return false end
			local move = data:toMoveOneTime()
			if move.to
			and move.to:getMark("nyarz_kanggefrom"..player:objectName()) > 0 
			and move.to:getPhase() ~= sgs.Player_Draw
			and move.to_place == sgs.Player_PlaceHand then
				room:sendCompulsoryTriggerLog(player, self:objectName(), true, true)
				room:addPlayerMark(player, "nyarz_kanggerecord-Clear")
				room:drawCards(player, 2, self:objectName())
				if player:getMark("nyarz_kanggerecord-Clear") >= 7 then
					room:loseHp(player, 1)
				end
			end
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName())
	end,
}

nyarz_kanggebuff = sgs.CreateTriggerSkill{
	name = "#nyarz_kanggebuff",
	events = {sgs.Dying},
	frequency = sgs.Skill_NotFrequent,
	on_trigger = function(self, event, player, data, room)
		local dying = data:toDying()
		local target = dying.who
		if player:getMark("nyarz_kanggeused"..target:objectName().."_lun") > 0 then return false end
		if player:getMark("nyarz_kanggefrom"..target:objectName()) > 0
		or target:getMark("nyarz_kanggefrom"..player:objectName()) > 0 then
			local prompt = string.format("recover:%s:", target:getGeneralName())
			room:setPlayerFlag(target, "nyarz_kanggetarget")
			if room:askForSkillInvoke(player, "nyarz_kangge", sgs.QVariant(prompt)) then
				room:broadcastSkillInvoke("nyarz_kangge")
				if not player:hasSkill("nyarz_kangge") then
					local log = sgs.LogMessage()
					log.type = "#InvokeOthersSkill"
					log.from = player
					log.to:append(target)
					log.arg = "nyarz_kangge"
					room:sendLog(log)
				end
				room:setPlayerFlag(target, "-nyarz_kanggetarget")
				room:setPlayerMark(player, "nyarz_kanggeused"..target:objectName().."_lun", 1)
				room:recover(target, sgs.RecoverStruct(player, nil, 1-target:getHp()))
			else
				room:setPlayerFlag(target, "-nyarz_kanggetarget")
			end
		end
	end,
	can_trigger = function(self, target)
		return target and (target:hasSkill(self:objectName()) or target:getMark("&nyarz_kangge") > 0)
	end,
}

nyarz_jielie = sgs.CreateTriggerSkill{
	name = "nyarz_jielie",
	events = {sgs.DamageInflicted},
	frequency = sgs.Skill_NotFrequent,
	on_trigger = function(self, event, player, data, room)
		local damage = data:toDamage()
		room:setPlayerFlag(player, "nyarz_jielietarget")
		if player:hasSkill("nyarz_jielie") then
			local prompt = string.format("@nyarz_jielie:%s::%s:", player:getGeneralName(), damage.damage)
			local target = room:askForPlayerChosen(player, room:getAlivePlayers(), self:objectName(), prompt, true, true)
			if target then
				room:setPlayerFlag(player, "-nyarz_jielietarget")
				room:broadcastSkillInvoke(self:objectName())
				room:loseHp(player, 1)
				if target:isAlive() then
					room:drawCards(target, damage.damage, self:objectName())
				end
				return true
			end
		else
			for _,p in sgs.qlist(room:findPlayersBySkillName(self:objectName())) do
				if player:getMark("nyarz_kanggefrom"..p:objectName()) > 0 then
					local target = room:askForPlayerChosen(p, room:getAlivePlayers(), self:objectName(), prompt, true, true)
					if target then
						room:setPlayerFlag(player, "-nyarz_jielietarget")
						room:broadcastSkillInvoke(self:objectName())
						room:loseHp(p, 1)
						if target:isAlive() then
							room:drawCards(target, damage.damage, self:objectName())
						end
						return true
					end
				end
			end
		end
		room:setPlayerFlag(player, "-nyarz_jielietarget")
	end,
	can_trigger = function(self, target)
		return target and (target:hasSkill(self:objectName()) or target:getMark("&nyarz_kangge") > 0)
	end,
}

nyarz_tangji:addSkill(nyarz_kangge)
nyarz_tangji:addSkill(nyarz_kanggebuff)
nyarz_tangji:addSkill(nyarz_jielie)
extension:insertRelatedSkills("nyarz_kangge", "#nyarz_kanggebuff")

sgs.LoadTranslationTable{
	["nyarz_tangji"] = "群阴·唐姬",
	["&nyarz_tangji"] = "唐姬",
	["#nyarz_tangji"] = "水月镜缘",
	["designer:nyarz_tangji"] = "Nyarz",

	["nyarz_kangge"] = "抗歌",
	[":nyarz_kangge"] = "你的第一个准备阶段，你选择一名其他角色作为“抗歌”角色。\
	“抗歌”角色于其摸牌阶段外获得牌时，你摸两张牌。\
	当你因此技能于一回合内摸第7次牌时，你失去1点体力并令此技能于本轮内失效。\
	每轮各限一次，你或抗歌角色处于濒死状态时，另一名角色可以令其将体力值回复至1点。",
	-- Bug导致死循环: 抗歌 归心
	["nyarz_jielie"] = "节烈",
	[":nyarz_jielie"] = "当你或“抗歌”角色受到伤害时，你可以失去1点体力并防止此伤害，然后你选择一名角色摸等于伤害值的牌。",
	["@nyarz_kangge"] = "请选择一名“抗歌”角色",
	["nyarz_kangge:recover"] = "你可以令 %src 将体力值恢复至1点",
	["@nyarz_jielie"] = "你可以失去1点体力，防止%src即将受到的%arg点伤害，然后令一名角色摸%arg张牌",

	["$nyarz_kangge1"] = "歌于斯，哭于斯，猝于斯。",
	["$nyarz_kangge2"] = "间关危难，生死与共，击节歌之。",
	["$nyarz_jielie1"] = "天固不可逃，夫固不可离也。",
	["$nyarz_jielie2"] = "忠臣不事二君，烈女不更二夫。",
	["~nyarz_tangji"] = "奈何茕独兮心中哀。",
}
-- AI
--抗歌

sgs.ai_skill_playerchosen.nyarz_kangge = function(self, targets)
    for _,target in sgs.qlist(targets) do
		if self:isFriend(target) then
			return target
		end
	end
    for _,target in sgs.qlist(targets) do
        if not self:isEnemy(target) then
            return target
        end
    end
    targets = sgs.QList2Table(targets)
    return targets[math.random(1,#targets)]
end

sgs.ai_playerchosen_intention.nyarz_kangge = function(self, from, to)
	sgs.updateIntention(from, to, -80)
end

sgs.ai_skill_invoke.nyarz_kangge = function(self, data)
    local target
    for _,p in sgs.qlist(self.room:getAlivePlayers()) do
        if p:hasFlag("nyarz_kanggetarget") then
            target = p
            break
        end
    end
    return self:isFriend(target)
end

--节烈

sgs.ai_skill_playerchosen.nyarz_jielie = function(self, targets)
    local target
    for _,p in sgs.qlist(self.room:getAlivePlayers()) do
        if p:hasFlag("nyarz_jielietarget") then
            target = p
            break
        end
    end
    if not self:isFriend(target) then return nil end
    if target:objectName() ~= self.player:objectName() and self.player:getHp() == 1 and (self:getCardsNum("Analeptic") + self:getCardsNum("Peach") <= 0) then
        return nil
    end
    for _,p in sgs.qlist(self.room:getAlivePlayers()) do
        if p:getMark("nyarz_kanggefrom"..self.player:objectName()) > 0 and self:isFriend(p) and p:isWounded() then
            return p
        end
    end
    self:sort(self.friends, "defense")
    return self.friends[1]
end

sgs.ai_playerchosen_intention.nyarz_jielie = function(self, from, to)
	sgs.updateIntention(from, to, -40)
end