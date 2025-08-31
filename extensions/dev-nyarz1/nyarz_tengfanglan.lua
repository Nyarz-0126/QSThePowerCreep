-- 滕芳兰
nyarz_tengfanglan = sgs.General(extension, "nyarz_tengfanglan", "wu", 3, false, false, false)

local function nyarz_luochong_discard(player)
	local room = player:getRoom()
	for i = 1, 2, 1 do
		if player:isDead() then return end
		local targets = sgs.SPlayerList()
		for _,target in sgs.qlist(room:getAlivePlayers()) do
			if (not target:isAllNude()) then
				targets:append(target)
			end
		end
		if targets:isEmpty() then return end

		local target = room:askForPlayerChosen(player, targets, "nyarz_luochong", "@nyarz_luochong:"..i, true, true)
		if not target then
			return false
		end
		if i == 1 then room:broadcastSkillInvoke("nyarz_luochong") end
		room:throwCard(room:askForCardChosen(player, target, "hej", "nyarz_luochong"), target, player)
	end
	return true
end

nyarz_luochongVS = sgs.CreateZeroCardViewAsSkill{
	name = "nyarz_luochong",
	view_as = function(self)
		return nyarz_luochongCard:clone()
	end,
	enabled_at_play = function(self, player)
		if player:hasUsed("#nyarz_luochong") then return false end
		for _,p in sgs.qlist(player:getAliveSiblings(true)) do
			if not p:isAllNude() then return true end
		end
		return false
	end
}

nyarz_luochongCard = sgs.CreateSkillCard{
	name = "nyarz_luochong",
	mute = true,
	target_fixed = true,
	on_use = function(self, room, player, targets)
		nyarz_luochong_discard(player)
	end
}

nyarz_luochong = sgs.CreateTriggerSkill{
	name = "nyarz_luochong",
	events = {sgs.RoundStart,sgs.Damaged},
	frequency = sgs.Skill_NotFrequent,
	view_as_skill = nyarz_luochongVS,
	on_trigger = function(self, event, player, data, room)
		if event == sgs.RoundStart then
			nyarz_luochong_discard(player)
		elseif event == sgs.Damaged then
			local damage = data:toDamage()
			for i = 1, damage.damage, 1 do
				if not nyarz_luochong_discard(player) then
					return
				end
			end
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName())
	end,
}

nyarz_aichen = sgs.CreateTriggerSkill{
	name = "nyarz_aichen",
	events = {sgs.CardsMoveOneTime, sgs.EventPhaseChanging},
	frequency = sgs.Skill_NotFrequent,
	on_trigger = function(self, event, player, data, room)
		if event == sgs.CardsMoveOneTime then
			local move = data:toMoveOneTime()
			if move.from
			and move.from:objectName() == player:objectName()
			and player:isAlive()
			and (bit32.band(move.reason.m_reason, sgs.CardMoveReason_S_MASK_BASIC_REASON) == sgs.CardMoveReason_S_REASON_DISCARD) then
				if player:getMark("nyarz_aichen-Clear") > 0 then
					if room:askForSkillInvoke(player, self:objectName(), sgs.QVariant("draw:1:")) then
						room:broadcastSkillInvoke(self:objectName())
						room:drawCards(player, 1, self:objectName())
					end
				else
					if room:askForSkillInvoke(player, self:objectName(), sgs.QVariant("draw:2:")) then
						room:broadcastSkillInvoke(self:objectName())
						room:setPlayerMark(player, "nyarz_aichen-Clear", 1)
						room:drawCards(player, 2, self:objectName())
					end
				end
			end
		end
		if event == sgs.EventPhaseChanging then
			local change = data:toPhaseChange()
			if change.to == sgs.Player_Discard then
				if player:isSkipped(sgs.Player_Discard) then return false end
				if room:askForDiscard(player, self:objectName(), 1, 1, true, true, "@nyarz_aichen", ".", self:objectName()) then
					player:skip(sgs.Player_Discard)
				end
			end
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName())
	end,
}

nyarz_tengfanglan:addSkill(nyarz_luochong)
nyarz_tengfanglan:addSkill(nyarz_aichen)

sgs.LoadTranslationTable{
	["nyarz_tengfanglan"] = "群阴·滕芳兰",
	["&nyarz_tengfanglan"] = "滕芳兰",
	["#nyarz_tengfanglan"] = "皓露沁兰",
	["designer:nyarz_tengfanglan"] = "Nyarz",

	["nyarz_luochong"] = "落宠",
	[":nyarz_luochong"] = "①每轮开始时；②出牌阶段限一次；③受到1点伤害后；你可以弃置任意角色的至多两张牌。",
	["@nyarz_luochong"] = "你可以弃置一名角色区域内的一张牌（第%src张）",
	["nyarz_aichen"] = "哀尘",
	[":nyarz_aichen"] = "当你因弃置而失去区域内的牌时，你可以摸1张牌，若为本回合首次发动，改为摸2张。弃牌阶段开始时，你可以弃置一张牌并跳过弃牌阶段。",
	["nyarz_aichen:draw"] = "你可以发动“哀尘”摸%src张牌",
	["@nyarz_aichen"] = "你可以发动“哀尘”弃置一张牌并跳过弃牌阶段",

	["$nyarz_luochong1"] = "彼采萧兮，一日不见，如三秋兮。",
	["$nyarz_luochong2"] = "君投我以木桃，妾当报之以琼瑶。",
	["$nyarz_aichen1"] = "葛生蒙楚，蔹蔓于野。予美亡此，谁与独处。",
	["$nyarz_aichen2"] = "山有乔松，隰有游龙。不见子充，乃见狡童。",
	["~nyarz_tengfanglan"] = "今生缘定，来生如是，生生亦如是。",
}
-- AI
--哀尘

sgs.ai_skill_invoke.nyarz_aichen = true

sgs.ai_skill_discard.nyarz_aichen = function(self,max,min)
    if (self.player:getMark("nyarz_aichen-Clear") == 0) or (self.player:getHandcardNum() > self.player:getMaxCards()) then
        local cards = sgs.QList2Table(self.player:getHandcards())
        if #cards > 0 then
            self:sortByKeepValue(cards)
            return {cards[1]:getEffectiveId()}
        end
    end
    return {}
end

--落宠

local nyarz_luochong_skill = {}
nyarz_luochong_skill.name = "nyarz_luochong"
table.insert(sgs.ai_skills, nyarz_luochong_skill)
nyarz_luochong_skill.getTurnUseCard = function(self, inclusive)
    if self.player:hasUsed("#nyarz_luochong") then return end
    for _,p in sgs.qlist(self.player:getAliveSiblings(true)) do
        if not p:isAllNude() then
            return sgs.Card_Parse("#nyarz_luochong:.:")
        end
    end
end

sgs.ai_skill_use_func["#nyarz_luochong"] = function(card,use,self)
	use.card = card
end

sgs.ai_use_priority.nyarz_luochong = 6

sgs.ai_skill_playerchosen.nyarz_luochong = function(self, targets)
    if #self.friends > 0 then
        self:sort(self.friends, "defense")
        for _,friend in ipairs (self.friends) do
            if (not friend:getJudgingArea():isEmpty()) then return friend end
        end
    end

    local now = self.room:getCurrent()
    if self:isEnemy(now) and (not now:isNude()) and (math.random(1,2) == 1) then return now end

    local enemys = {}
    for _,target in sgs.qlist(targets) do
        if not self:isFriend(target) then
            table.insert(enemys, target)
        end
    end
    if #enemys > 0 then
        self:sort(enemys, "defense")
        for _,enemy in ipairs(enemys) do
            if not enemy:isNude() then return enemy end
        end
    end

    if self.player:hasSkill("nyarz_aichen") and self.player:getMark("nyarz_aichen-Clear") == 0
    and (not self.player:isAllNude()) then return self.player end
    
    return nil
end