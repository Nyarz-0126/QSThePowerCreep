-- 万年公主
nyarz_wanniang = sgs.General(extension, "nyarz_wanniang", "qun", 3, false, false, false)

nyarz_zhengeVS = sgs.CreateZeroCardViewAsSkill{
	name = "nyarz_zhenge",
	response_pattern = "@@nyarz_zhenge",
	view_as = function(self)
		local slash = sgs.Sanguosha:cloneCard("slash", sgs.Card_SuitToBeDecided, -1)
		slash:setSkillName("_nyarz_zhenge")
		return slash
	end,
	enabled_at_play = function(self, player)
		return false
	end,
}

nyarz_zhenge = sgs.CreateTriggerSkill{
	name = "nyarz_zhenge",
	events = {sgs.GameStart, sgs.EventPhaseStart},
	frequency = sgs.Skill_NotFrequent,
	view_as_skill = nyarz_zhengeVS,
	on_trigger = function(self, event, player, data, room)
		if event == sgs.EventPhaseStart and player:getPhase() ~= sgs.Player_Start then
			return
		end
		local target = room:askForPlayerChosen(player, room:getAlivePlayers(), self:objectName(), "nyarz_zhenge_chosen", true, true)
		if target then
			room:broadcastSkillInvoke(self:objectName())
			room:setPlayerMark(target, "nyarz_xinghan_from"..player:objectName(), 1)
			room:addPlayerMark(target, "&nyarz_zhenge", 1)
			if target:getMark("&nyarz_zhenge") > 3 then
				room:drawCards(target, 4, self:objectName())
			end
			if target:isAlive() then
				room:askForUseCard(target, "@@nyarz_zhenge", "@nyarz_zhenge")
			end
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName())
	end,
}


nyarz_zhenge_buff_first = sgs.CreateTargetModSkill{
	name = "#nyarz_zhenge_buff_first",
	residue_func = function(self, from, card)
		if from:getMark("&nyarz_zhenge") >= 1 then return 1 end
		return 0
	end,
}

nyarz_zhenge_buff_second = sgs.CreateAttackRangeSkill{
	name = "#nyarz_zhenge_buff_second",
	extra_func = function(self, player, include_weapon)
		if player:getMark("&nyarz_zhenge") >= 2 then return 2 end
		return 0
	end
} 

nyarz_zhenge_buff_third = sgs.CreateMaxCardsSkill{
	name = "#nyarz_zhenge_buff_third",
	extra_func = function(self, target)
		if target:getMark("&nyarz_zhenge") >= 3 then return 2 end
		return 0
	end,
}

nyarz_xinghan = sgs.CreateTriggerSkill{
	name = "nyarz_xinghan",
	events = {sgs.CardFinished, sgs.Damage},
	frequency = sgs.Skill_Frequent,
	on_trigger = function(self, event, player, data, room)
		if event == sgs.CardFinished then
			local use = data:toCardUse()
			if player:isAlive()
			and player:hasSkill(self:objectName())
			and use.card:isKindOf("Slash")
			and use.from:objectName() == player:objectName() 
			and room:askForSkillInvoke(player, self:objectName(), sgs.QVariant("draw")) then
				if not use.card:hasFlag("nyarz_xinghan"..player:objectName()) then
					room:broadcastSkillInvoke(self:objectName())
				end
				room:drawCards(player, 1, self:objectName())
			end
		elseif event == sgs.Damage then
			local damage = data:toDamage()
			if player:getMark("&nyarz_zhenge") > 0 
			and damage.card
			and damage.card:isKindOf("Slash") then
				for _,p in sgs.qlist(room:findPlayersBySkillName(self:objectName())) do
					if p:isAlive() and player:getMark("nyarz_xinghan_from"..p:objectName()) > 0 then
						if room:askForSkillInvoke(p, self:objectName(), sgs.QVariant("draw")) then
							room:drawCards(p, 1, self:objectName())
							room:broadcastSkillInvoke(self:objectName())
							room:setCardFlag(damage.card, "nyarz_xinghan"..p:objectName())
							room:getThread():delay(100)
						end
					end
				end
			end
		end
	end,
	can_trigger = function(self, target)
		return target and (target:hasSkill(self:objectName()) or target:getMark("&nyarz_zhenge") > 0)
	end,
}

nyarz_wanniang:addSkill(nyarz_zhenge)
nyarz_wanniang:addSkill(nyarz_zhengeVS)
nyarz_wanniang:addSkill(nyarz_zhenge_buff_first)
nyarz_wanniang:addSkill(nyarz_zhenge_buff_second)
nyarz_wanniang:addSkill(nyarz_zhenge_buff_third)
nyarz_wanniang:addSkill(nyarz_xinghan)
extension:insertRelatedSkills("nyarz_zhenge", "#nyarz_zhenge_buff_first")
extension:insertRelatedSkills("nyarz_zhenge", "#nyarz_zhenge_buff_second")
extension:insertRelatedSkills("nyarz_zhenge", "#nyarz_zhenge_buff_third")


sgs.LoadTranslationTable{
	["nyarz_wanniang"] = "群阴·万年公主",
	["&nyarz_wanniang"] = "万年公主",
	["#nyarz_wanniang"] = "剑心汉胆",
	["designer:nyarz_wanniang"] = "Nyarz",

	["nyarz_zhenge"] = "枕戈",
	[":nyarz_zhenge"] = "<font color=#008000><b>游戏开始或准备阶段，</b></font>你可以令一名角色获得“枕戈”效果，然后角色可以视为使用了一张【杀】。\
	根据其成为“枕戈”的次数，获得以下效果：1.出牌阶段使用【杀】次数+1；2.攻击范围+2；3.手牌上限+2；4.摸4张牌。",
	["@nyarz_zhenge"] = "你可以视为使用了一张【杀】",
	["nyarz_zhenge_chosen"] = "你可以对一名角色发动“枕戈”",
	["nyarz_xinghan"] = "兴汉",
	[":nyarz_xinghan"] = "你使用的【杀】结算后，或“枕戈”角色使用【杀】造成伤害后，你可以摸1张牌。",
	["nyarz_xinghan:draw"] = "你可以发动“兴汉”摸1张牌",

	["$nyarz_zhenge1"] = "红颜坠红尘，半丈孤剑、多少断肠人。",
	["$nyarz_zhenge2"] = "青霜扰清梦，一枕离绪、万千不眠夜。",
	["$nyarz_xinghan1"] = "红袖葬黄花，心中炎汉逐却心上人。",
	["$nyarz_xinghan2"] = "青丝映霜鬓，眸外故园催下眸中泪。",
	["~nyarz_wanniang"] = "今生已许汉，来世再许卿。",
}
-- AI
--兴汉

sgs.ai_skill_invoke.nyarz_xinghan = true

--枕戈

sgs.ai_skill_playerchosen.nyarz_zhenge = function(self, targets)
    local min = 999
    local target 
    for _,p in sgs.qlist(targets) do
        if self:isFriend(p) and p:getMark("&nyarz_zhenge") < min then
            min = p:getMark("&nyarz_zhenge")
            target = p
        end
    end
    if min >= 3 then
        self:sort(self.friends, "handcard")
        return self.friends[1]
    else
        return target
    end
end

sgs.ai_playerchosen_intention.nyarz_zhenge = function(self, from, to)
	sgs.updateIntention(from, to, -100)
end


sgs.ai_skill_use["@@nyarz_zhenge"] = function(self, prompt)
    local slash = sgs.Sanguosha:cloneCard("slash", sgs.Card_SuitToBeDecided, -1)
    slash:setSkillName("_nyarz_zhenge")
    slash:deleteLater()

    local usec = {isDummy=true,to=sgs.SPlayerList()}
    self:useCardByClassName(slash, usec)
    if usec.card then
        local tos = {}
        for _,to in sgs.qlist(usec.to) do
            table.insert(tos, to:objectName())
        end
        return slash:toString().."->"..table.concat(tos, "+")
    end
    return "."
end