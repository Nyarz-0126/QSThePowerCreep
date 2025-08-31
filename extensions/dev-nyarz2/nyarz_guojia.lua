nyarz_guojia = sgs.General(extension, "nyarz_guojia", "wei", 3, true, false, false)

nyarz_tiandu = sgs.CreateTriggerSkill{
	name = "nyarz_tiandu",
	events = {sgs.FinishJudge,sgs.EventPhaseStart,sgs.DrawNCards,sgs.EventLoseSkill},
	frequency = sgs.Skill_Compulsory,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		if event == sgs.FinishJudge then
			if player:isDead() then return false end
			local judge = data:toJudge()
			if judge.who:objectName() ~= player:objectName() then return false end
			local id = judge.card:getId()
			if not room:getCardOwner(id) then
				room:sendCompulsoryTriggerLog(player, self:objectName(), true, true)
				room:obtainCard(player, judge.card, true)
			end
		end
		if event == sgs.EventPhaseStart then
			if player:getPhase() ~= sgs.Player_Start then return false end
			room:sendCompulsoryTriggerLog(player, self:objectName(), true)
			local judge = sgs.JudgeStruct()
			judge.pattern = ".|heart|."
			judge.good = true
			judge.reason = self:objectName()
			judge.who = player
			room:judge(judge)
			room:getThread():delay()
			if player:isDead() then return false end
			if not judge:isGood() then
				room:damage(sgs.DamageStruct(self:objectName(), nil, player, 1, sgs.DamageStruct_Normal))
			end
			if player:isDead() then return false end
			if player:getMark("&nyarz_tiandu") < 5 then
				room:addPlayerMark(player, "&nyarz_tiandu", 1)
			end
		end
		if event == sgs.DrawNCards then
			if player:getMark("&nyarz_tiandu") > 0 then
				--[[room:sendCompulsoryTriggerLog(player, self:objectName(), true)
				local draw = data:toInt()
				draw = draw + player:getMark("&nyarz_tiandu")
				data:setValue(draw)]]
				local draw = data:toDraw()
				if draw.reason ~= "draw_phase" then return false end
				draw.num = draw.num + player:getMark("&nyarz_tiandu")
				data:setValue(draw)
			end
		end
		if event == sgs.EventLoseSkill then
			if data:toString() == self:objectName() then
				room:setPlayerMark(player, "&nyarz_tiandu", 0)
			end
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName())
	end,
}

nyarz_tiandu_max = sgs.CreateMaxCardsSkill{
	name = "#nyarz_tiandu_max",
	extra_func = function(self, target)
		return target:getMark("&nyarz_tiandu")
	end,
}

nyarz_yijiVS = sgs.CreateViewAsSkill
{
	name = "nyarz_yiji",
	n = 999,
	response_pattern = "@@nyarz_yiji",
	view_filter = function(self, selected, to_select)
		return true
	end,
	view_as = function(self, cards)
		if #cards > 0 then
			local cc = nyarz_yijiCard:clone()
			for _,card in ipairs(cards) do
				cc:addSubcard(card)
			end
			return cc
		end
	end,
	enabled_at_play = function(self, player)
		return false
	end
}

nyarz_yijiCard = sgs.CreateSkillCard
{
	name = "nyarz_yiji",
	will_throw = false,
	filter = function(self, targets, to_select)
		return #targets < 1 and to_select:objectName() ~= sgs.Self:objectName()
	end,
	on_effect = function(self, effect)
		local room = effect.from:getRoom()
        room:giveCard(effect.from, effect.to, self, self:objectName(), false)
		room:obtainCard(effect.to, self, false)
	end
}

nyarz_yiji = sgs.CreateTriggerSkill{
	name = "nyarz_yiji",
	events = {sgs.Damaged,sgs.EnterDying,sgs.Death},
	frequency = sgs.Skill_NotFrequent,
	view_as_skill  = nyarz_yijiVS,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		if event == sgs.Damaged then
			if player:isDead() then return false end
			local damage = data:toDamage()
			for i = 1, damage.damage, 1 do
				if player:isDead() then return false end
				if room:askForSkillInvoke(player, self:objectName(), sgs.QVariant("draw")) then
					room:broadcastSkillInvoke(self:objectName())
					player:drawCards(2, self:objectName())
					room:setPlayerMark(player, "nyarz_yiji_max", player:getHandcardNum() - player:getMaxCards())
					while(player:isAlive() and (not player:isNude())) do
						if (not room:askForUseCard(player, "@@nyarz_yiji", "@nyarz_yiji")) then break end
						room:addPlayerMark(player, "nyarz_yiji_give", 1)
					end
					room:setPlayerMark(player, "nyarz_yiji_give", 0)
				end
			end
		end
		if event == sgs.EnterDying then
			if player:isDead() then return false end
			local dying = data:toDying()
			if dying.who:objectName() ~= player:objectName() then return false end
			if room:askForSkillInvoke(player, self:objectName(), sgs.QVariant("trick")) then
				room:broadcastSkillInvoke(self:objectName())
				for _,id in sgs.qlist(room:getDrawPile()) do
					local card = sgs.Sanguosha:getCard(id)
					local name = card:objectName()
					if name == "nullification"
					or name == "dismantlement"
					or name == "ex_nihilo" then
						room:obtainCard(player, card, true)
						break
					end
				end
			end 
		end
		if event == sgs.Death then
			local death = data:toDeath()
			if death.who:objectName() ~= player:objectName() then return false end
			if player:isAllNude() then return false end
			local targets = room:getOtherPlayers(player)
			local target = room:askForPlayerChosen(player, targets, self:objectName(), "nyarz_yiji_death", true, true)
			if target then
				room:broadcastSkillInvoke(self:objectName())
				local give = sgs.Sanguosha:cloneCard("jink", sgs.Card_SuitToBeDecided, -1)
				give:deleteLater()
				for _,card in sgs.qlist(player:getHandcards()) do
					give:addSubcard(card)
				end
				for _,equip in sgs.qlist(player:getEquips()) do
					give:addSubcard(equip)
				end
				for _,delay in sgs.qlist(player:getJudgingArea()) do
					give:addSubcard(delay)
				end
				room:giveCard(player, target, give, self:objectName(), false)
				-- room:obtainCard(target, give, false)
			end
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName())
	end,
}

nyarz_guojia:addSkill(nyarz_tiandu)
nyarz_guojia:addSkill(nyarz_tiandu_max)
nyarz_guojia:addSkill(nyarz_yiji)
nyarz_guojia:addSkill(nyarz_yijiVS)
extension:insertRelatedSkills("nyarz_tiandu", "#nyarz_tiandu_max")

sgs.LoadTranslationTable{
	["nyarz_guojia"] = "群阴·郭嘉",
	["&nyarz_guojia"] = "郭嘉",
	["#nyarz_guojia"] = "一世风华",
	["designer:nyarz_guojia"] = "Nyarz",

	["nyarz_tiandu"] = "天妒",
	[":nyarz_tiandu"] = "锁定技，你的判定牌生效后，获得之。准备阶段，你进行判定并令你本局游戏摸牌阶段摸牌数和手牌上限+1(至多+5)，若不为♥，你受到1点无来源的伤害。",
	[":&nyarz_tiandu"] = "你的摸牌数和手牌上限+%src",
	["nyarz_yiji"] = "遗计",
	[":nyarz_yiji"] = "当你受到1点伤害后，你可以摸2张牌，然后可以将任意张牌分配给任意名其他角色。你进入濒死时，可以从牌堆获得一张智囊牌。你死亡时，可以将区域内的全部牌交给一名其他角色。",
	["nyarz_yiji_death"] = "你可以将区域内的全部牌交给一名其他角色",
	["nyarz_yiji:draw"] = "你可以发动“遗计”摸2张牌",
	["nyarz_yiji:trick"] = "你可以发动“遗计”从牌堆获得一张智囊牌",
	["@nyarz_yiji"] = "你可以将任意张牌分配给一名其他角色",

	["$nyarz_tiandu1"] = "如你所愿。",
	["$nyarz_tiandu2"] = "这种感觉是...",
	["$nyarz_yiji1"] = "策谋本天成，妙手偶得之。",
	["$nyarz_yiji2"] = "此有锦囊若干，公可依计行事。",
	["~nyarz_guojia"] = "死亡并不是结束。",
}
-- AI
-- 遗计

sgs.ai_skill_playerchosen.nyarz_yiji = function(self, targets)
    local friends = {}
    for _,target in sgs.qlist(targets) do
        if self:isFriend(target) then
            table.insert(friends, target)
        end
    end
    if #friends <= 0 then return nil end
    self:sort(friends, "defense")
    return friends[1]
end

sgs.ai_skill_invoke.nyarz_yiji = true

sgs.ai_skill_use["@@nyarz_yiji"] = function(self,prompt)
    local cards = sgs.QList2Table(self.player:getCards("he"))
    --self:sortByCardNeed(cards)
    self:sortByUseValue(cards)
    local max = self.player:getMark("nyarz_yiji_max")
    max = math.max(2, max)
    if self.player:getMark("nyarz_yiji_give") >= max then return "." end
    
    for _,card in ipairs(cards) do
        local card_ids = {}
        table.insert(card_ids, card:getEffectiveId())
        local target, id = sgs.ai_skill_askforyiji.nosyiji(self,card_ids)
        if target and (id > 0) then
            return string.format("#nyarz_yiji:%s:->%s", id, target:objectName())
        end
    end
    return "."
end

sgs.ai_need_damaged.nyarz_yiji = function (self,attacker,player)
    if not self.player:hasSkill("nyarz_yiji") then return end
    
	local friends = {}
	for _,ap in sgs.list(self.room:getAlivePlayers())do
		if self:isFriend(ap,player) then
			table.insert(friends,ap)
		end
	end
	self:sort(friends,"hp")

	if #friends>0 and friends[1]:objectName()==player:objectName() and self:isWeak(player) and getCardsNum("Peach",player,(attacker or self.player))==0 then return false end

	return player:getHp()>2 and sgs.turncount>2 and #friends>1 and not self:isWeak(player) and player:getHandcardNum()>=2
end
