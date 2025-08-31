nyarz_dianwei = sgs.General(extension, "nyarz_dianwei", "wei", 4, true, false, false)

nyarz_qiangxi = sgs.CreateZeroCardViewAsSkill{
	name = "nyarz_qiangxi",
	view_as = function(self)
		return nyarz_qiangxiCard:clone()
	end,
	enabled_at_play = function(self, player)
		return true
	end
}

nyarz_qiangxiCard = sgs.CreateSkillCard{
	name = "nyarz_qiangxi",
	filter = function(self, targets, to_select)
		return #targets < 1 and to_select:getMark("nyarz_qiangxi_damaged-PlayClear") == 0
	end,
	on_effect = function(self, effect)
		local room = effect.from:getRoom()
		room:damage(sgs.DamageStruct(self:objectName(), effect.from, effect.to, 1, sgs.DamageStruct_Normal))
		if effect.to:isAlive() then
			room:damage(sgs.DamageStruct(self:objectName(), effect.to, effect.from, 1, sgs.DamageStruct_Normal))
		end
	end
}

nyarz_qiangxi_record = sgs.CreateTriggerSkill{
	name = "#nyarz_qiangxi_record",
	events = {sgs.Damaged},
	frequency = sgs.Skill_NotFrequent,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		room:setPlayerMark(player, "nyarz_qiangxi_damaged-PlayClear", 1)
	end,
	can_trigger = function(self, target)
		return target and target:isAlive()
	end,
}

nyarz_ninge = sgs.CreateTriggerSkill{
	name = "nyarz_ninge",
	events = {sgs.Damage,sgs.Damaged},
	frequency = sgs.Skill_Compulsory,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		local damage = data:toDamage()
		if damage.to:isDead() or player:isDead() then return false end
		local skills = {}
		for _,sk in sgs.list(damage.to:getSkillList())do
			if sk:isAttachedLordSkill() then continue end
			if damage.to:getMark("Qingcheng"..sk:objectName()) == 0 then
				table.insert(skills, sk:objectName())
			end
		end
		if #skills <= 0 then return false end
		room:sendCompulsoryTriggerLog(player, self:objectName(), true, true)
		local skill = room:askForChoice(player, self:objectName(), table.concat(skills, "+"), data)
		room:addPlayerMark(damage.to, "Qingcheng"..skill, 1)
		room:addPlayerMark(damage.to, "nyarz_ninge_"..skill, 1)

		local log1 = sgs.LogMessage()
		log1.type = "$nyarz_ninge_invalid"
		log1.from = damage.to
		log1.arg = skill
		room:sendLog(log1)

		player:drawCards(2, self:objectName())
		local recast = room:askForExchange(player, self:objectName(), player:getLostHp() *2, 0, true, "@nyarz_ninge", true)
		if recast and recast:subcardsLength() > 0 then
			local log = sgs.LogMessage()
			log.from = player
			log.type = "$RecastCard"
			log.card_str = table.concat(sgs.QList2Table(recast:getSubcards()), "+")
			room:sendLog(log)
			
			local reason = sgs.CardMoveReason(sgs.CardMoveReason_S_REASON_RECAST, player:objectName(), self:objectName(), "")
			room:moveCardTo(recast, nil, nil, sgs.Player_DiscardPile, reason)
			if player:isDead() then return false end
			player:drawCards(recast:subcardsLength(), "recast")
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName())
	end,
}

nyarz_ninge_clear = sgs.CreateTriggerSkill{
	name = "#nyarz_ninge_clear",
	events = {sgs.EventPhaseStart},
	frequency = sgs.Skill_NotFrequent,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		if player:getPhase() ~= sgs.Player_NotActive then return false end
		for _,p in sgs.qlist(room:getAlivePlayers()) do
			for _,sk in sgs.list(p:getSkillList())do
				if sk:isAttachedLordSkill() then continue end
				if p:getMark("nyarz_ninge_"..sk:objectName()) > 0 then
					room:removePlayerMark(p, "nyarz_ninge_"..sk:objectName(), 1)
					room:removePlayerMark(p, "Qingcheng"..sk:objectName(), 1)
				end
			end
		end
	end,
	can_trigger = function(self, target)
		return target ~= nil
	end,
}

nyarz_dianwei:addSkill(nyarz_qiangxi)
nyarz_dianwei:addSkill(nyarz_qiangxi_record)
nyarz_dianwei:addSkill(nyarz_ninge)
nyarz_dianwei:addSkill(nyarz_ninge_clear)
extension:insertRelatedSkills("nyarz_qiangxi", "#nyarz_qiangxi_record")
extension:insertRelatedSkills("nyarz_ninge", "#nyarz_ninge_clear")

sgs.LoadTranslationTable{
	["nyarz_dianwei"] = "群阴·典韦",
	["&nyarz_dianwei"] = "典韦",
	["#nyarz_dianwei"] = "蹈锋睥世",
	["designer:nyarz_dianwei"] = "Nyarz",

	["nyarz_qiangxi"] = "强袭",
	[":nyarz_qiangxi"] = "出牌阶段，你可以对一名此阶段未受到过伤害的角色造成1点伤害，然后其对你造成1点伤害。",
	["nyarz_ninge"] = "狞恶",
	[":nyarz_ninge"] = "锁定技，你造成或受到伤害后，令受伤角色的一个技能失效直到当前回合结束，然后你摸两张牌并重铸2X张牌。（X为你已损失的体力值）",
	["@nyarz_ninge"] = "你可以重铸任意张牌",
	["$nyarz_ninge_invalid"] = "%from 的 %arg 被无效",

	["$nyarz_qiangxi1"] = "手持青罡戟，斥啸锟铻兵，竖子安敢放肆。",
	["$nyarz_qiangxi2"] = "横眉对宵小，俯首卫明公，且来与我一战。",
	["$nyarz_ninge1"] = "顽敌在野，神兵明箧，跋扈由性，虎目何容人。",
	["$nyarz_ninge2"] = "怀凶神以慑罗刹，我本桀骜，匹夫以何驯我？",
	["~nyarz_dianwei"] = "典韦在此，速来决死！",
}
-- AI
--强袭

local nyarz_qiangxi_skill = {}
nyarz_qiangxi_skill.name = "nyarz_qiangxi"
table.insert(sgs.ai_skills, nyarz_qiangxi_skill)
nyarz_qiangxi_skill.getTurnUseCard = function(self, inclusive)
    if self:isWeak() then return end
    if self.player:getHp() <= 2 then return end
    if #self.enemies <= 0 then return end
    return sgs.Card_Parse("#nyarz_qiangxi:.:")
end

sgs.ai_skill_use_func["#nyarz_qiangxi"] = function(card, use, self)
	--local target
    self:sort(self.enemies, "hp")
    for _,enemy in ipairs(self.enemies) do
        if enemy:getMark("nyarz_qiangxi_damaged-PlayClear") == 0 then
            use.card = card
            if use.to then use.to:append(enemy) end
            return
        end
    end
end

sgs.ai_use_priority.nyarz_qiangxi = 7.8

--狞恶
sgs.ai_skill_discard.nyarz_ninge = function(self, max, min)
    local discards = {}
    local cards = sgs.QList2Table(self.player:getHandcards())
    self:sortByUseValue(cards, true)
    local need = {["jink"] = 0, ["nullification"] = 0, ["peach"] = 0}
    local slash = false
    for _,card in ipairs(cards) do
        if need[card:objectName()] and need[card:objectName()] == 0 then
            if card:isKindOf("Peach") and (not self.player:isWounded()) then
                table.insert(discards, card:getEffectiveId())
            else
                need[card:objectName()] = 1
            end
        elseif card:isAvailable(self.player) then
            local usec = {isDummy=true,to=sgs.SPlayerList()}
            self:useCardByClassName(card, usec)
            if (not usec.card) then
                table.insert(discards, card:getEffectiveId())
            end
            if (not slash) and card:isKindOf("Slash") and (not table.contains(discards, card:getEffectiveId())) then
                table.insert(discards, card:getEffectiveId()) 
            end
            if card:isKindOf("Slash") then slash = true end
        else
            table.insert(discards, card:getEffectiveId())
        end

        if discards >= max then
        	break
        end
    end
    return discards
end

sgs.ai_skill_choice.nyarz_ninge = function(self, choices, data)
    local damage = data:toDamage()
    if damage.to:objectName() == self.player:objectName() then
        if string.find(choices, "nyarz_qiangxi") then return "nyarz_qiangxi" end
        if string.find(choices, "nyarz_ninge") then return "nyarz_ninge" end
    end
    local items = choices:split("+")
    return items[math.random(1, #items)]
end
