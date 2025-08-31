-- 关羽
nyarz_guanyu = sgs.General(extension, "nyarz_guanyu", "shu", 4, true, false, false)

nyarz_wushengVS = sgs.CreateOneCardViewAsSkill{
	name = "nyarz_wusheng",
	filter_pattern = ".!",
	view_as = function(self, card)
		local pattern = "slash"
		if card:isRed() then
			pattern = "fire_slash"
		elseif card:isBlack() then
			pattern = "thunder_slash"
		end
		local c = sgs.Sanguosha:cloneCard(pattern, card:getSuit(), card:getNumber())
		c:addSubcard(card)
		return c
	end,
	enabled_at_play = function(self, player)
		for _,card in sgs.qlist(player:getHandcards()) do
			if card:hasFlag("nyarz_wusheng") then return false end
		end
		return true
	end,
	enabled_at_response = function(self, player, pattern)
		for _,card in sgs.qlist(player:getHandcards()) do
			if card:hasFlag("nyarz_wusheng") then return false end
		end
		return string.find(pattern, "slash") or string.find(pattern, "Slash")
	end
}

nyarz_wusheng = sgs.CreateTriggerSkill{
	name = "nyarz_wusheng",
	events = {sgs.EventPhaseStart,sgs.Damage,sgs.CardUsed},
	frequency = sgs.Skill_NotFrequent,
	view_as_skill = nyarz_wushengVS,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		if event == sgs.EventPhaseStart then
			if player:getPhase() == sgs.Player_Start then
				room:sendCompulsoryTriggerLog(player, self:objectName(), true, true)
				for _,id in sgs.qlist(room:getDrawPile()) do
					local card = sgs.Sanguosha:getCard(id)
					if card:isKindOf("Slash") then
						room:obtainCard(player, card, true)
						if room:getCardOwner(id):objectName() == player:objectName() then
							room:setCardFlag(card, "nyarz_wusheng")
							room:setCardFlag(card, "RemoveFromHistory")
							room:setCardTip(id, "nyarz_wusheng")
						end
						break
					end
				end
			end
		elseif event == sgs.CardUsed then
			local use = data:toCardUse()
			if use.card and use.card:hasFlag("nyarz_wusheng") then
				room:broadcastSkillInvoke(self:objectName())
			end
		elseif event == sgs.Damage then
			for _,card in sgs.qlist(player:getHandcards()) do
				if card:hasFlag("nyarz_wusheng") then return false end
			end
			local damage = data:toDamage()
			if damage.to
			and damage.to:isAlive()
			and damage.to:getHp() ~= 1 
			and damage.to:objectName() ~= player:objectName() then
				room:sendCompulsoryTriggerLog(player, self:objectName(), true, true)
				room:setPlayerProperty(damage.to, "hp", sgs.QVariant(1))
			end
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName())
	end,
}

nyarz_wusheng_buff = sgs.CreateTargetModSkill{
	name = "#nyarz_wusheng_buff",
	residue_func = function(self, from, card)
		if card:hasFlag("nyarz_wusheng") then return nyarz_max_residue end
		return 0
	end,
}

nyarz_yijve = sgs.CreateTriggerSkill{
	name = "nyarz_yijve",
	events = {sgs.EnterDying},
	frequency = sgs.Skill_NotFrequent,
	on_trigger = function(self, event, player, data, room)
		local dying = data:toDying()
		local damage = dying.damage
		if damage and damage.from
		and damage.from:objectName() ~= player:objectName()
		and damage.from:hasSkill(self:objectName()) then
            damage.from:setTag("nyarz_yijve_target", ToData(player))
			if player:getMark("&nyarz_yijve+#"..damage.from:objectName()) == 0 then
				if room:askForSkillInvoke(damage.from, self:objectName(), sgs.QVariant("recover:"..player:objectName())) then
					room:broadcastSkillInvoke(self:objectName())
					local see = sgs.SPlayerList()
					see:append(damage.from)
					room:setPlayerMark(player, "&nyarz_yijve+#"..damage.from:objectName(), 1, see)
					if player:getHp() >= 1 then return false end
					room:recover(player, sgs.RecoverStruct(self:objectName(), damage.from, 1 - player:getHp()))
				end
			else
				if room:askForSkillInvoke(damage.from, self:objectName(), sgs.QVariant("death:"..player:objectName())) then
					room:broadcastSkillInvoke(self:objectName())
					local judge = sgs.JudgeStruct()
					judge.who = player
					judge.reason = self:objectName()
					judge.good = true
					judge.pattern = "Peach,GodSalvation"
					room:judge(judge)
					if (not judge:isGood()) then
						room:killPlayer(player, dying.damage)
					end
				end
			end
		end
	end,
	can_trigger = function(self, target)
		return target ~= nil
	end,
}

nyarz_guanyu:addSkill(nyarz_wusheng)
nyarz_guanyu:addSkill(nyarz_wusheng_buff)
nyarz_guanyu:addSkill(nyarz_yijve)
extension:insertRelatedSkills("nyarz_wusheng", "#nyarz_wusheng_buff")

nyarz_guanyu_win = sgs.CreateTriggerSkill{
	name = "nyarz_guanyu_win",
	events = {sgs.GameOver},
	frequency = sgs.Skill_NotFrequent,
	global = true,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		local winner = data:toString():split("+")
		for audio,target in sgs.qlist(room:getAlivePlayers()) do
			if (table.contains(winner, target:objectName()) or table.contains(winner, target:getRole())) 
			and target:getGeneralName() == "nyarz_guanyu" then
				room:broadcastSkillInvoke(self:objectName())
				room:getThread():delay(500)
			end
		end
	end,
	can_trigger = function(self, target)
		return target 
	end,
}
if not sgs.Sanguosha:getSkill("nyarz_guanyu_win") then skills:append(nyarz_guanyu_win) end

sgs.LoadTranslationTable{
	["nyarz_guanyu"] = "群阴·关羽",
	["&nyarz_guanyu"] = "关羽",
	["#nyarz_guanyu"] = "义薄云天",
	["designer:nyarz_guanyu"] = "Nyarz",

	["nyarz_wusheng"] = "武圣",
	[":nyarz_wusheng"] = "准备阶段，你获得一张【杀】，使用此【杀】不计入次数限制。若你的手牌中没有以此法获得的【杀】：①你可以将一张牌当作【杀】使用或打出；②你对一名其他角色造成伤害后，令其将体力值调整为1点。",
	["nyarz_yijve"] = "义绝",
	[":nyarz_yijve"] = "每名角色限一次，一名其他角色因你进入濒死状态时，你可以令其回复至1点体力。此后，该角色因你进入濒死状态时，你可以令其进行一次判定，若不为【桃】或【桃园结义】，该角色死亡。",
	["nyarz_yijve:recover"] = "你可以令 %src 回复至1点体力",
	["nyarz_yijve:death"] = "你可以令 %src 进行一次“义绝”判定",

	["$nyarz_wusheng1"] = "尔辈奸邪祸国，岂知人神共忿！",
	["$nyarz_wusheng2"] = "刀斩逆臣贼子，身越地棘天荆！",
	["$nyarz_wusheng3"] = "佐汉杀贼沥肝胆，赤心换得日月明！",
	["$nyarz_wusheng4"] = "逆流由吾灭尽，孰谓苍天无眼！",
	["$nyarz_wusheng5"] = "尽诛恶孽之贼，以还天地之清！",
	["$nyarz_yijve1"] = "今释君权报厚遇，此一别复无旧恩！",
	["$nyarz_yijve2"] = "放公归去已全义，再擒尽忠不容情！",
	["$nyarz_yijve3"] = "今以旧情相释，吾等一并两清！",
	["~nyarz_guanyu"] = "大丈夫宁奋节显义，无屈降苟生！",
}
-- AI

--武圣

sgs.ai_cardsview_valuable.nyarz_wusheng = function(self, class_name, player)
	if self.player:isNude() then return end
    for _,card in sgs.qlist(self.player:getHandcards()) do
        if card:hasFlag("nyarz_wusheng") then return end
    end
	local classname2objectname = {
		["Slash"] = "slash", ["IceSlash"] = "ice_slash",
		["FireSlash"] = "fire_slash", ["ThunderSlash"] = "thunder_slash",
	}
	local name = classname2objectname[class_name]
	if not name then return end
    local cards = sgs.QList2Table(self.player:getCards("he"))
    self:sortByKeepValue(cards)
    return string.format("#nyarz_wusheng:"..cards[1]:getEffectiveId()..":"..name)
end

local nyarz_wusheng_skill={}
nyarz_wusheng_skill.name="nyarz_wusheng"
table.insert(sgs.ai_skills,nyarz_wusheng_skill)
nyarz_wusheng_skill.getTurnUseCard=function(self,inclusive)
    if self.player:isKongcheng() then return end
    for _,card in sgs.qlist(self.player:getHandcards()) do
        if card:hasFlag("nyarz_wusheng") then return end
    end
    local cards = sgs.QList2Table(self.player:getCards("he"))
    self:sortByKeepValue(cards)

    local canuse = {"fire_slash", "thunder_slash", "slash"}
    for _,pattern in ipairs(canuse) do
        local card = sgs.Sanguosha:cloneCard(pattern, sgs.Card_SuitToBeDecided, -1)
        card:addSubcard(cards[1])
        card:deleteLater()
        sgs.ai_use_priority.nyarz_wusheng = sgs.ai_use_priority[card:getClassName()]
        if (not card:isAvailable(self.player)) then continue end

        local use = {isDummy=true,to=sgs.SPlayerList()}
        --self:useCardByClassName(card, use)
        self["useBasicCard"](self,card,use)
        if use.card then
            self.nyarz_wusheng_to = use.to
            return sgs.Card_Parse("#nyarz_wusheng:"..cards[1]:getEffectiveId()..":"..pattern)
        end
    end
end

sgs.ai_skill_use_func["#nyarz_wusheng"] = function(card, use, self)
    use.card = card
    if use.to then use.to = self.nyarz_wusheng_to end
end

sgs.ai_use_priority.nyarz_wusheng = sgs.ai_use_priority.Slash

sgs.ai_card_priority.nyarz_wusheng = function(self,card)
    if card:hasFlag("nyarz_wusheng") then
        if self.useValue
        then return 1 end
        return 0.08
    end
end

--义绝

sgs.ai_skill_invoke.nyarz_yijve = function(self, data)
  	local target = self.player:getTag("nyarz_yijve_target"):toPlayer()
    if self:isFriend(target) then
    	return target:getMark("&nyarz_yijve+#"..self.player:objectName()) == 0
    end
    if self:isEnemy(target) then
    	return target:getMark("&nyarz_yijve+#"..self.player:objectName()) > 0 or target:getHandcardNum() > 2
    end
    return false
end