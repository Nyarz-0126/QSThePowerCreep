-- 大乔
nyarz_daqiao = sgs.General(extension, "nyarz_daqiao", "wu", 3, false, false, false)

nyarz_guoseVS = sgs.CreateZeroCardViewAsSkill{
	name = "nyarz_guose",
	view_as = function(self)
		return nyarz_guoseCard:clone()
	end,
	enabled_at_play = function(self, player)
		return player:canPindian()
	end
}

nyarz_guoseCard = sgs.CreateSkillCard{
	name = "nyarz_guose",
	filter = function(self, targets, to_select, player)
		return #targets == 0
		and player:canPindian(to_select)
		and to_select:getMark("nyarz_guosefrom"..sgs.Self:objectName().."-PlayClear") == 0
	end,
	on_effect = function(self, effect)
		local success = effect.from:pindian(effect.to, "nyarz_guose", nil)
		if success then
			effect.from:getRoom():setPlayerMark(effect.to, "nyarz_guosefrom"..effect.from:objectName().."-PlayClear", 1)
		end
	end
}

nyarz_guose = sgs.CreateTriggerSkill{
	name = "nyarz_guose",
	events = {sgs.Pindian},
	frequency = sgs.Skill_NotFrequent,
	view_as_skill = nyarz_guoseVS,
	on_trigger = function(self, event, player, data, room)
		if event == sgs.Pindian then
			local pindian = data:toPindian()
			if pindian.reason == "nyarz_guose" and pindian.success then
				pindian.from:obtainCard(pindian.to_card)
				
				local choices = {}
				if pindian.to:getJudgingArea():length() > 0 then
					table.insert(choices, string.format("get=%s", pindian.to:getGeneralName()))
				end
				if pindian.to:hasJudgeArea() and (not pindian.to:containsTrick("indulgence")) then
					table.insert(choices, string.format("give=%s", pindian.to:getGeneralName()))
				end
				if #choices == 0 then return false end

				room:setPlayerFlag(pindian.to, "nyarz_guosetarget")
				local choice = room:askForChoice(pindian.from, "nyarz_guose", table.concat(choices, "+"))
				room:setPlayerFlag(pindian.to, "-nyarz_guosetarget")
				if string.find(choice, "get") then
					local card = room:askForCardChosen(pindian.from, pindian.to, "j", "nyarz_guose")
					room:obtainCard(pindian.from, card, true)
				elseif string.find(choice, "give") then
					local card = pindian.from_card
					room:obtainCard(pindian.from, card, false)

					local id = card:getId()
					local indulgence = sgs.Sanguosha:cloneCard("indulgence", card:getSuit(), card:getNumber())
					indulgence:setSkillName("nyarz_guose")
					local ccc = sgs.Sanguosha:getWrappedCard(card:getId())
					ccc:takeOver(indulgence)
					room:broadcastUpdateCard(room:getAllPlayers(true), id, ccc)

					local reason = sgs.CardMoveReason(sgs.CardMoveReason_S_REASON_PUT, pindian.from:objectName(), "nyarz_guose", "")
					room:moveCardTo(ccc, nil, pindian.to, sgs.Player_PlaceDelayedTrick, reason)
				end
			end
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill("nyarz_guose")
	end,
}

nyarz_guose_noresp = sgs.CreateTriggerSkill{
    name = "#nyarz_guose_noresp",
    events = {sgs.TrickCardCanceling},
    on_trigger = function(self, event, player, data)
        local card = data:toCardEffect().card
        return card and card:isKindOf("Indulgence") and card:getSkillName() == "nyarz_guose"
    end,
	can_trigger = function(self, target)
		return target and target:isAlive() and target:getPhase() == sgs.Player_Judge 
	end,
}

nyarz_liuliVS = sgs.CreateOneCardViewAsSkill{
	name = "nyarz_liuli",
	filter_pattern = ".!",
    response_pattern = "@@nyarz_liuli",
	view_as = function(self,card)
		local c = nyarz_liuliCard:clone()
		c:addSubcard(card)
		return c
	end,
}

nyarz_liuliCard = sgs.CreateSkillCard{
	name = "nyarz_liuli",
	will_throw = true,
	target_fixed = false,
	filter = function(self, targets, to_select, Self)
		local tos = Self:property("nyarz_liuli_targets"):toString():split("+")
		return table.contains(tos, to_select:objectName())
	end,
	feasible = function(self, targets, player)
		return #targets == 1
	end,
}

nyarz_liuli = sgs.CreateTriggerSkill{
	name = "nyarz_liuli",
	events = {sgs.TargetConfirming},
	frequency = sgs.Skill_NotFrequent,
	view_as_skill = nyarz_liuliVS,
	on_trigger = function(self, event, player, data, room)
		local use = data:toCardUse()
		if use.card:isKindOf("Slash") or use.card:isKindOf("Duel") then
			if player:getMark("nyarz_liuli1-Clear") == 0 then
				local tran = string.format("tran:%s:", use.card:objectName())
				if room:askForSkillInvoke(player, self:objectName(), sgs.QVariant(tran)) then
					room:broadcastSkillInvoke(self:objectName())
					room:setPlayerMark(player, "nyarz_liuli1-Clear", 1)
					room:setPlayerMark(player, "nyarz_liuli_type", use.card:getTypeId())
					room:setPlayerFlag(player, "nyarz_liuli_target")

					local replace = string.format("replace:%s::%s:", player:getGeneralName(), use.card:objectName())
					for _, p in ipairs(getNextPlayers(room, player)) do
						if use.from:objectName() == p:objectName()
						or use.to:contains(p)
						or room:isProhibited(use.from, p, use.card) then
							continue
						end

						if room:askForSkillInvoke(p, self:objectName(), sgs.QVariant(replace)) then
							local log = sgs.LogMessage()
							log.type = "$nyarz_liulireplace"
							log.arg = p:getGeneralName()
							log.arg2 = player:getGeneralName()
							log.card_str = use.card:toString()
							room:sendLog(log)
							room:setPlayerFlag(player, "-nyarz_liuli_target")

							use.to:removeOne(player)
							use.to:append(p)
							room:sortByActionOrder(use.to)
							data:setValue(use)
							room:drawCards(player, 1, self:objectName())
							room:drawCards(p, 1, self:objectName())
							room:getThread():trigger(sgs.TargetConfirming, room, p, data)
							-- 防止多流离刷牌
							room:setPlayerMark(player, "nyarz_liuli1-Clear", 0)
							break
						end 
					end
					if use.to:contains(player) then
						room:setPlayerFlag(player, "-nyarz_liuli_target")
						room:drawCards(player, 2, self:objectName())
					end
				end
			end

			if use.to:contains(player) and not player:isKongcheng() then
				local targets = {}
				for _, p in sgs.qlist(room:getOtherPlayers(player)) do
					if use.from:objectName() == p:objectName()
					or use.to:contains(p)
					or room:isProhibited(use.from, p, use.card) then
						continue
					end
					if player:inMyAttackRange(p) then
						table.insert(targets, p:objectName())
					end
				end
				if #targets > 0 then
					room:setPlayerProperty(player, "nyarz_liuli_targets", sgs.QVariant(table.concat(targets, "+")))
					local selected = room:askForUseCardStruct(player, "@@nyarz_liuli", "@nyarz_liuli:"..use.card:objectName()..":")
					if selected.to then
						use.to:removeOne(player)
						use.to:append(selected.to:at(0))
						room:sortByActionOrder(use.to)
						data:setValue(use)
						room:getThread():trigger(sgs.TargetConfirming, room, selected.to:at(0), data)
					end
				end
			end

			if player:getMark("nyarz_liuli3-Clear") == 0
			and player:getJudgingArea():length() > 0
			and room:askForSkillInvoke(player, self:objectName(), sgs.QVariant("get")) then
				room:broadcastSkillInvoke(self:objectName())
				room:setPlayerMark(player, "nyarz_liuli3-Clear", 1)
				room:obtainCard(player, room:askForCardChosen(player, player, "j", self:objectName()), true)
			end
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName()) 
	end,
}

nyarz_daqiao:addSkill(nyarz_guose)
nyarz_daqiao:addSkill(nyarz_guose_noresp)
nyarz_daqiao:addSkill(nyarz_liuli)
extension:insertRelatedSkills("nyarz_guose", "#nyarz_guose_noresp")

sgs.LoadTranslationTable{
	["nyarz_daqiao"] = "群阴·大乔",
	["&nyarz_daqiao"] = "大乔",
	["#nyarz_daqiao"] = "清萧清丽",
	["designer:nyarz_daqiao"] = "Nyarz",

	["nyarz_guose"] = "国色",
	[":nyarz_guose"] = "出牌阶段，你可以与一名其他角色拼点，若你赢，你此阶段内不能再对该角色发动【国色】，然后获得对方拼点牌并选择一项：\
	①获得对方判定区的一张牌；\
	②将你的拼点牌当作不可响应的【乐不思蜀】置入对方判定区。",
	["nyarz_guose:get"] = "获得 %src 判定区的一张牌",
	["nyarz_guose:give"] = "将你的拼点牌当作【乐不思蜀】置入 %src 判定区",
	["nyarz_liuli"] = "流离",
	[":nyarz_liuli"] = "当你成为【杀】或【决斗】的目标时，你可以发\
	①令其他角色依次选择是否代替你成为此牌目标并与你各摸一张牌。若无人响应，你摸两张牌然后你本回合不能再发动此效果。\
	②你可以弃置一张牌，选择你攻击范围内的一名角色代替你成为此牌的目标。\
	③每回合限一次，你可以获得你判定区内的一张牌。",
	["nyarz_liuli:tran"] = "你可以发动“流离”令其他角色选择是否代替你成为【%src】的目标",
	["nyarz_liuli:replace"] = "是否代替%src成为【%arg】的目标？",
	["nyarz_liuli:get"] = "你可以发动“流离”获得你判定区的一张牌",
	["@nyarz_liuli"] = "你可以弃置一张牌，选择你攻击范围内的一名角色代替你成为【%src】的目标。",
	["$nyarz_liulireplace"] = "%arg 代替 %arg2 成为了 %card 的目标。",

	["$nyarz_guose1"] = "溪边坐流水，与君共清欢。",
	["$nyarz_guose2"] = "衣带逐水去，绿川盼君留。",
	["$nyarz_liuli1"] = "此生逢伯符，足以慰平生。",
	["$nyarz_liuli2"] = "所幸遇郎君，流离得良人。",
	["~nyarz_daqiao"] = "忆君如流水，日夜无歇时……",
}
-- AI
--国色

sgs.ai_card_intention.nyarz_guose = function(self, card, from, tos)
    for _,to in ipairs(tos) do
        if to:getJudgingArea():length() == 0 then
		    sgs.updateIntention(from, to, 20)
        end
	end
end

local nyarz_guose_skill = {}
nyarz_guose_skill.name = "nyarz_guose"
table.insert(sgs.ai_skills, nyarz_guose_skill)
nyarz_guose_skill.getTurnUseCard = function(self, inclusive)
    if not self.player:canPindian() then return end
    if self.player:getHandcardNum() < 2 then return end
    if self.player:getHandcardNum() <= self.player:getMaxCards() - 1 then return end
	return sgs.Card_Parse("#nyarz_guose:.:")
end

sgs.ai_skill_use_func["#nyarz_guose"] = function(card, use, self)
    local target = nil
	for _,friend in ipairs(self.friends) do
        if friend:getJudgingArea():length() > 0 and self.player:objectName() ~= friend:objectName() and (not self.player:isPindianProhibited(friend)) and friend:getHandcardNum() > 0 
        and (friend:getMark("nyarz_guosefrom"..self.player:objectName().."-PlayClear") == 0) then
            local min = 14
            for _,mcard in sgs.qlist(friend:getHandcards()) do
                if mcard:getNumber() < min then min = mcard:getNumber() end
            end
            if self:getMaxCard():getNumber() > min then target = friend end
        end
        if target then break end
    end

    if not target then
        self:sort(self.enemies, "handcard")
	    self.enemies = sgs.reverse(self.enemies)
	    for _,p in ipairs(self.enemies) do
		    if p:hasJudgeArea() and (not p:containsTrick("indulgence")) and (not self.player:isPindianProhibited(p)) and p:getHandcardNum() > 0 
            and p:getMark("nyarz_guosefrom"..self.player:objectName().."-PlayClear") == 0 then
                target = p
                break
            end
            if target then break end
	    end
    end
    if not target then return end
    if target then
		local card_str = "#nyarz_guose:.:->"..target:objectName()
		local acard = sgs.Card_Parse(card_str)
		assert(acard)
		use.card = acard
		if use.to then
			use.to:append(target)
		end
	end
end

sgs.ai_skill_pindian.nyarz_guose = function(minusecard, self, requestor)
    local maxcard = self:getMaxCard()
    if self:isFriend(requestor) then 
        return self:getMinCard() 
    else
        if maxcard:getNumber() < 6 then
            return minusecard or self:getMaxCard()
        else
            return self:getMaxCard()
        end
    end
end

sgs.ai_skill_choice["nyarz_guose"] = function(self, choices, data)
    local target = nil
    choices = choices:split("+")
    if #choices == 1 then return choices[1] end
    for _,p in sgs.qlist(self.room:getAlivePlayers()) do
        if p:hasFlag("nyarz_guosetarget") then
            target = p
            break
        end
    end
    if target and self:isFriend(target) then
        for _,choice in ipairs(choices) do
            if string.find(choice, "get") then
                return choice
            end
        end
    elseif target and self:isEnemy(target) then
        for _,choice in ipairs(choices) do
            if string.find(choice, "give") then
                return choice
            end
        end
    end
    return choices[math.random(1, #choices)]
end

sgs.ai_use_priority.nyarz_guose = sgs.ai_use_priority.Slash - 0.1

--流离

sgs.ai_skill_invoke.nyarz_liuli = function(self, data)
    local prompt = data:toString()
    if not prompt:startsWith("replace:") then
        return true
    end

    local target = nil
    for _,p in sgs.qlist(self.room:getAlivePlayers()) do
        if p:hasFlag("nyarz_liuli_target") then
            target = p
            break
        end
    end
    if not self:isFriend(target) then return false end

    if self.player:getHp() > target:getHp() then return true end
    if self.player:getHp() < target:getHp() and target:isWounded() and self.player:getHandcardNum() >= target:getHandcardNum() then
        if target:getMark("nyarz_liuli_type") == 1 and self:getCardsNum("Jink") > 0 then return true end
        if target:getMark("nyarz_liuli_type") == 2 and self:getCardsNum("Slash") > 1 then return true end
    end
    if self.player:getHp() == target:getHp() then
        if target:getMark("nyarz_liuli_type") == 1 and self:getCardsNum("Jink") > 0 then return true end
        if target:getMark("nyarz_liuli_type") == 2 and self:getCardsNum("Slash") > 1 then return true end
    end
    return false
end