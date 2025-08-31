-- 鲍三娘
nyarz_baosanniang = sgs.General(extension, "nyarz_baosanniang", "shu", 3, false, false, false)

nyarz_wuniangVS = sgs.CreateZeroCardViewAsSkill{
	name = "nyarz_wuniang",
	view_as = function(self)
		return nyarz_wuniangCard:clone()
	end,
	enabled_at_play = function(self, player)
		if not sgs.Slash_IsAvailable(player) then return false end
		if player:getPhase() ~= sgs.Player_NotActive then
			return (player:getJudgingArea():length() + player:getEquips():length()) > 0
		end
		if (player:getJudgingArea():length() + player:getEquips():length()) > 0 then return true end
		local now_player
		for _,other in sgs.qlist(player:getAliveSiblings()) do
			if other:getPhase() ~= sgs.Player_NotActive then
				now_player = other
				break
			end
		end
		if now_player then return (now_player:getJudgingArea():length() + now_player:getEquips():length()) > 0 end
		return false 
	end,
	enabled_at_response = function(self, player, pattern)
		if not string.find(pattern, "slash") then return false end
		if player:getPhase() ~= sgs.Player_NotActive then
			return (player:getJudgingArea():length() + player:getEquips():length()) > 0
		end
		if (player:getJudgingArea():length() + player:getEquips():length()) > 0 then return true end
		local now_player
		for _,other in sgs.qlist(player:getAliveSiblings()) do
			if other:getPhase() ~= sgs.Player_NotActive then
				now_player = other
				break
			end
		end
		if now_player then return (now_player:getJudgingArea():length() + now_player:getEquips():length()) > 0 end
		return false 
	end
}

nyarz_wuniangCard = sgs.CreateSkillCard{
	name = "nyarz_wuniang",
	filter = function(self, targets, to_select, player)
		local qtargets = sgs.PlayerList()
		for _,p in ipairs(targets) do
			qtargets:append(p)
		end
	
		local slash = sgs.Sanguosha:cloneCard("slash", sgs.Card_SuitToBeDecided, -1)
		slash:setSkillName("nyarz_wuniang")
		slash:deleteLater()
		return slash and slash:targetFilter(qtargets, to_select, player) and not player:isProhibited(to_select, slash, qtargets)
	end,
	feasible = function(self, targets, player)
		local qtargets = sgs.PlayerList()
		for _,p in ipairs(targets) do
			qtargets:append(p)
		end

		local slash = sgs.Sanguosha:cloneCard("slash", sgs.Card_SuitToBeDecided, -1)
		slash:setSkillName("nyarz_wuniang")
		slash:deleteLater()
		return slash and slash:targetsFeasible(qtargets, player)
	end,
	on_validate = function(self, cardUse)
		local source = cardUse.from
		local room = source:getRoom()
		local targets = sgs.SPlayerList()
		if source:getCards("ej"):length() > 0 then targets:append(source) end
		if source:getPhase() == sgs.Player_NotActive then
			for _,other in sgs.qlist(room:getOtherPlayers(source)) do
				if other:getPhase() ~= sgs.Player_NotActive then
					if other:getCards("ej"):length() > 0 then targets:append(other) end
					break
				end
			end
		end

		local target = room:askForPlayerChosen(source, targets, self:objectName(), "@nyarz_wuniang", false, true)
		room:throwCard(room:askForCardChosen(source, target, "ej", self:objectName()), self:objectName(), target, source)

		local slash = sgs.Sanguosha:cloneCard("slash", sgs.Card_SuitToBeDecided, -1)
		slash:setSkillName("nyarz_wuniang")
		return slash
	end,
	on_validate_in_response = function(self, source)
		local room = source:getRoom()
		local targets = sgs.SPlayerList()
		if source:getCards("ej"):length() > 0 then targets:append(source) end
		if source:getPhase() == sgs.Player_NotActive then
			for _,other in sgs.qlist(room:getOtherPlayers(source)) do
				if other:getPhase() ~= sgs.Player_NotActive then
					if other:getCards("ej"):length() > 0 then targets:append(other) end
					break
				end
			end
		end

		local target = room:askForPlayerChosen(source, targets, self:objectName(), "@nyarz_wuniang", false, true)
		room:throwCard(room:askForCardChosen(source, target, "ej", self:objectName()), self:objectName(), target, source)

		local slash = sgs.Sanguosha:cloneCard("slash", sgs.Card_SuitToBeDecided, -1)
		slash:setSkillName("nyarz_wuniang")
		return slash
	end
}

nyarz_wuniang = sgs.CreateTriggerSkill{
	name = "nyarz_wuniang",
	events = {sgs.CardUsed, sgs.CardResponded},
	view_as_skill = nyarz_wuniangVS,
	on_trigger = function(self, event, player, data, room)
		local card 
		if event == sgs.CardUsed then
			card = data:toCardUse().card
		else
			card = data:toCardResponse().m_card
		end
		if card and card:isKindOf("Slash") then
			local targets = sgs.SPlayerList()
			for _, p in sgs.qlist(room:getOtherPlayers(player)) do
				if not p:isAllNude() then
					targets:append(p)
				end
			end
			if targets:length() == 0 then return false end

			room:setPlayerFlag(player, "nyarz_wuniangget")
			local target = room:askForPlayerChosen(player, targets, "nyarz_wuniang", "nyarz_wuniangget", true, true)
			room:setPlayerFlag(player, "-nyarz_wuniangget")
			if target then
				room:broadcastSkillInvoke("nyarz_wuniang")
				room:obtainCard(player, room:askForCardChosen(player, target, "hej", "nyarz_wuniang"), true)
				room:drawCards(target, 1, self:objectName())
				if player:getMark("nyarz_xushen_used") > 0 and player:getPhase() ~= sgs.Player_NotActive then
					local log = sgs.LogMessage()
					log.type = "$nyarz_wuniang_more"
					log.from = player
					room:sendLog(log)
					room:addSlashCishu(player, 1)
				end
			end
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill("nyarz_wuniang") and target:getMark("@skill_invalidity") == 0
	end,
}

nyarz_xushen = sgs.CreateTriggerSkill{
	name = "nyarz_xushen",
	events = {sgs.Dying},
	frequency = sgs.Skill_Limited,
	limit_mark = "@nyarz_xushen_mark",
	waked_skills = "nyarz_zhennan,tenyearwusheng,tenyearzhiman",
	on_trigger = function(self, event, player, data, room)
		local dying = data:toDying()
		if dying.who:objectName() == player:objectName() then
			if room:askForSkillInvoke(player, self:objectName(), sgs.QVariant("prompt")) then
				room:setPlayerMark(player, "@nyarz_xushen_mark", 0)
				room:setPlayerMark(player, "nyarz_xushen_used", 1)
				room:broadcastSkillInvoke(self:objectName())
				room:doSuperLightbox(player:getGeneralName(), self:objectName())
				room:recover(player, sgs.RecoverStruct(player, nil, 1-player:getHp()))
				room:acquireSkill(player, "nyarz_zhennan")
				room:getThread():delay(800)
				local target = room:askForPlayerChosen(player, room:getOtherPlayers(player), self:objectName(), "@nyarz_xushen", true, true)
				if target then
					room:broadcastSkillInvoke(self:objectName())
					room:acquireSkill(target, "tenyearwusheng")
					room:acquireSkill(target, "tenyearzhiman")
					room:drawCards(target, 3, self:objectName())
				end
			end
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName()) and target:getMark("@nyarz_xushen_mark") == 1
	end,
}

nyarz_zhennan = sgs.CreateTriggerSkill{
	name = "nyarz_zhennan",
	events = {sgs.TargetConfirmed},
	frequency = sgs.Skill_NotFrequent,
	on_trigger = function(self, event, player, data, room)
		if event == sgs.TargetConfirmed then
			local use = data:toCardUse()
			if use.card:isKindOf("SkillCard") then return false end
			if use.to:length() > 1 then
				room:sendCompulsoryTriggerLog(player, self:objectName(), true)
				room:setPlayerMark(player, "&nyarz_zhennan-Clear", player:getMark("&nyarz_zhennan-Clear")+1)
			end
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName())
	end,
}

nyarz_zhennan_damage = sgs.CreateTriggerSkill{
	name = "#nyarz_zhennan_damage",
	events = {sgs.EventPhaseChanging},
	frequency = sgs.Skill_NotFrequent,
	on_trigger = function(self, event, player, data, room)
		local change = data:toPhaseChange()
		if change.to == sgs.Player_NotActive then
			for _,p in sgs.qlist(room:findPlayersBySkillName("nyarz_zhennan")) do
				if p:isDead() or p:getMark("&nyarz_zhennan-Clear") == 0 then return false end

				local targets = sgs.SPlayerList()
				local seer = sgs.SPlayerList()
				seer:append(p)
				for i = 1, p:getMark("&nyarz_zhennan-Clear"), 1 do
					local target = room:askForPlayerChosen(p, room:getAlivePlayers(), "nyarz_zhennan", "@nyarz_zhennan:"..i, true, false)
					if not target then break end
					if not targets:contains(target) then targets:append(target) end
					room:addPlayerMark(target, "&nyarz_zhennan_damage", 1, seer)
				end
				room:setPlayerMark(p, "&nyarz_zhennan-Clear", 0)

				if targets:length() > 0 then
					room:sendCompulsoryTriggerLog(p, "nyarz_zhennan", true)
					for _, target in sgs.qlist(targets) do
						room:broadcastSkillInvoke("nyarz_zhennan")
						local damage = target:getMark("&nyarz_zhennan_damage")
						local log = sgs.LogMessage()
						log.type = "$nyarz_zhennan_damage_count"
						log.from = p
						log.to:append(target)
						log.arg = damage
						room:sendLog(log)

						room:setPlayerMark(target, "&nyarz_zhennan_damage", 0)
						room:damage(sgs.DamageStruct("nyarz_zhennan", p, target, damage, sgs.DamageStruct_Normal))
						room:getThread():delay(800)
					end
				end
			end
		end
	end,
	can_trigger = function(self, target)
		return target 
	end,
}

nyarz_zhennan_more = sgs.CreateTriggerSkill{
	name = "#nyarz_zhennan_more",
	events = {sgs.PreCardUsed},
	frequency = sgs.Skill_NotFrequent,
	on_trigger = function(self, event, player, data, room)
		local use = data:toCardUse()
		if use.card:isKindOf("SkillCard") then return false end
		if use.card:isKindOf("EquipCard") then return false end
		if use.card:isKindOf("DelayedTrick") then return false end
		if use.card:objectName() == "collateral" then return false end
		if use.to:length() > 1 then return false end
		local targets = room:getCardTargets(player, use.card, use.to)
		if targets:isEmpty() then return false end

		local tag = sgs.QVariant()
		tag:setValue(use.card)
		player:setTag("nyarz_zhennan_card", tag)--ai

		room:setPlayerFlag(player, "nyarz_zhennan_more")
		local target = room:askForPlayerChosen(player, targets, "nyarz_zhennan", "nyarz_zhennan_more:"..use.card:objectName(), true, false)
		room:setPlayerFlag(player, "-nyarz_zhennan_more")

		if target then
			local log = sgs.LogMessage()
			log.type = "$nyarz_zhennan_more_log"
			log.from = player
			log.to:append(target)
			log.arg = "nyarz_zhennan"
			log.card_str = use.card:toString()
			room:sendLog(log)
			room:broadcastSkillInvoke("nyarz_zhennan")

			use.to:append(target)
			room:sortByActionOrder(use.to)
			data:setValue(use)
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill("nyarz_zhennan")
	end,
}

nyarz_baosanniang:addSkill(nyarz_wuniang)
nyarz_baosanniang:addSkill(nyarz_xushen)
extension:insertRelatedSkills("nyarz_zhennan", "#nyarz_zhennan_damage")
extension:insertRelatedSkills("nyarz_zhennan", "#nyarz_zhennan_more")
if not sgs.Sanguosha:getSkill("nyarz_zhennan") then skills:append(nyarz_zhennan) end
if not sgs.Sanguosha:getSkill("#nyarz_zhennan_damage") then skills:append(nyarz_zhennan_damage) end
if not sgs.Sanguosha:getSkill("#nyarz_zhennan_more") then skills:append(nyarz_zhennan_more) end

sgs.LoadTranslationTable{
	["nyarz_baosanniang"] = "群阴·鲍三娘",
	["&nyarz_baosanniang"] = "鲍三娘",
	["#nyarz_baosanniang"] = "鹊澜情夕",
	["designer:nyarz_baosanniang"] = "Nyarz",

	["nyarz_wuniang"] = "武娘",
	[":nyarz_wuniang"] = "你可以弃置你或当前回合角色场上的一张牌，视为你使用或打出了一张【杀】。\
	当你使用或打出一张【杀】时，你可以获得一名其他角色区域内的一张牌并令该角色摸一张牌，若此时在你的回合内且“许身”已发动，你本回合可以多使用一张【杀】。",
	["@nyarz_wuniang"] = "请弃置你或当前回合角色场上的一张牌",
	["nyarz_wuniangget"] = "你可以获得一名其他角色区域内的一张牌并令该角色摸一张牌",
	["$nyarz_wuniang_more"] = "%from 本回合可以多使用一张【杀】",
	["nyarz_xushen"] = "许身",
	[":nyarz_xushen"] = "限定技，当你处于濒死状态时，你可以将体力值回复到1点并获得“镇南”，然后你可以令一名其他角色获得“武圣”和“制蛮”并摸三张牌。",
	["@nyarz_xushen"] = "你可以令一名其他角色获得“武圣”和“制蛮”并摸三张牌",
	["nyarz_xushen:prompt"] = "你可以将体力值回复到1点并获得“镇南”",
	["nyarz_zhennan"] = "镇南",
	[":nyarz_zhennan"] = "每个回合结束时，你可以将至多X点伤害分配给场上的角色。（X为本回合内被使用过的目标数大于一的牌的数量）\
	你使用基本牌或普通锦囊牌仅指定一个目标时，你可以为此牌增加一个目标。",
	["@nyarz_zhennan"] = "请分配第%src点伤害",
	["nyarz_zhennan_more"] = "你可以为【%src】增加一个目标",
	["nyarz_zhennan_damage"] = "镇南伤害",
	["$nyarz_zhennan_damage_count"] = "%from 将 %arg 点伤害分配给了 %to ",
	["$nyarz_zhennan_more_log"] = "%from 发动 %arg 为 %card 增加了额外目标 %to",


	["$nyarz_wuniang1"] = "郎乘竹马绕青梅，青鹊弄鸳鸯，谁家小娘着红装？",
	["$nyarz_wuniang2"] = "妾坐南窗点花黄，红鸾拨彩云，此吻可比雪上霜。",
	["$nyarz_xushen1"] = "比翼并蒂，花开连理，此身许君，虽死不悔！",
	["$nyarz_xushen2"] = "此生许君，来生许君，生生世世皆许君。",
	["$nyarz_zhennan1"] = "爆竹惊年兽，南关尽红装，此岁伴君，岁岁皆伴君。",
	["$nyarz_zhennan2"] = "腊雪浓、北风瑟，然有君相伴、处处皆是春。",
	["~nyarz_baosanniang"] = "忘川桥头待君往，三生石上镌三生。",
}
-- AI
--武娘

local nyarz_wuniang_skill = {}
nyarz_wuniang_skill.name = "nyarz_wuniang"
table.insert(sgs.ai_skills, nyarz_wuniang_skill)
nyarz_wuniang_skill.getTurnUseCard = function(self, inclusive)
    if self.player:getPhase() ~= sgs.Player_NotActive then
        if self:getCardsNum("Slash") > 0 then
            if self.player:getJudgingArea():length() == 0 then return end
        end
    end
    local card = sgs.Sanguosha:cloneCard("slash", sgs.Card_SuitToBeDecided, -1)
    card:setSkillName("nyarz_wuniang")
    card:deleteLater()
    local d = self:aiUseCard(card)
    self.nyarz_wuniang_to = d.to
	if d.card and d.to
	and card:isAvailable(self.player) 
	then return sgs.Card_Parse("#nyarz_wuniang:.:") end
end

sgs.ai_skill_use_func["#nyarz_wuniang"] = function(card,use,self)
	if self.nyarz_wuniang_to then
		use.card = card
		if use.to then use.to = self.nyarz_wuniang_to end
	end
end

sgs.ai_skill_playerchosen.nyarz_wuniang = function(self, targets)
    targets = sgs.QList2Table(targets)
    self:sort(targets, "defense")
    local get = false
    if self.player:hasFlag("nyarz_wuniangget") then get = true end
    if not get then
        if self.player:getJudgingArea():length() > 0 and table.contains(targets, self.player) then return self.player end
        for _,target in ipairs(targets) do
            if self:isEnemy(target) then return target end
        end
        return targets[math.random(1, #targets)]
    end
    for _,target in ipairs(targets) do
        if self:isFriend(target) and target:getJudgingArea():length() > 0 then return target end
    end
    for _,target in ipairs(targets) do
        if self:isEnemy(target) and target:getEquips():length() > 0  then return target end
    end
    for _,target in ipairs(targets) do
        if self:isEnemy(target) and (not target:isKongcheng()) then return target end
    end
    for _,target in ipairs(targets) do
        if not self:isFriend(target) and (target:getEquips():length() > 0 or (not target:isKongcheng())) then return target end
    end
    return targets[math.random(1, #targets)]
end

sgs.ai_playerchosen_intention.nyarz_wuniang = function(self, from, to)
    if from:hasFlag("nyarz_wuniangget") then
	    sgs.updateIntention(from, to, 0)
    else
        sgs.updateIntention(from, to, 60)
    end
end

sgs.ai_guhuo_card.nyarz_wuniang = function(self,toname,class_name)
	local player = self.player
	if class_name ~= "Slash" then return end
	local can = false
    if self.player:getCards("ej"):length() > 0 then can = true end
    if self.player:getPhase() == sgs.Player_NotActive then
        for _,p in sgs.qlist(self.room:getAlivePlayers()) do
            if p:getPhase() ~= sgs.Player_NotActive then
                if p:getCards("ej"):length() > 0 then can = true end
            end
        end
    end
    if can then
        return "#nyarz_wuniang:.:"
    end
end
 
sgs.ai_use_priority.nyarz_wuniang = sgs.ai_use_priority.Slash + 0.1

--许身

sgs.ai_skill_invoke.nyarz_xushen = true

sgs.ai_skill_playerchosen.nyarz_xushen = function(self, targets)
    targets = sgs.QList2Table(targets)
    self:sort(targets, "defense")
    for _,target in ipairs(targets) do
        if self:isFriend(target) then return target end
    end
    return nil
end

sgs.ai_playerchosen_intention.nyarz_xushen = function(self, from, to)
    sgs.updateIntention(from, to, -300)
end

--镇南

sgs.ai_skill_playerchosen.nyarz_zhennan = function(self, targets)
    targets = sgs.QList2Table(targets)
    if not self.player:hasFlag("nyarz_zhennan_more") then
        self:sort(targets, "hp")
        for _,target in ipairs(targets) do
            if self:isEnemy(target) and target:getMark("&nyarz_zhennan_damage") < target:getHp() and target:objectName() ~= self.player:objectName() then
                return target
            end
        end
        local last = {}
        for _,target in ipairs(targets) do
            if self:isEnemy(target) and target:objectName() ~= self.player:objectName() then
                table.insert(last, target)
            end
        end
        if #last > 0 then return last[math.random(1, #last)] end
        return nil
    else
        local card = self.player:getTag("nyarz_zhennan_card"):toCard()
        if card:isDamageCard() then
            self:sort(targets, "defense")
            for _,target in ipairs(targets) do
                if self:isEnemy(target) then
                    return target
                end
            end
            return nil
        elseif card:objectName() == "peach" or card:objectName() == "ex_nihilo" or card:objectName() == "analeptic" then
            if card:objectName() == "peach" then
                self:sort(targets, "hp")
            else
                self:sort(targets, "defense")
            end
            for _,target in ipairs(targets) do
                if self:isFriend(target) then
                    return target
                end
            end
            return nil
        elseif card:objectName() == "snatch" or card:objectName() =="dismantlement" then
            self:sort(targets, "defense")
            for _,target in ipairs(targets) do
                if self:isFriend(target) and target:getJudgingArea():length() > 0 then
                    return target
                end
            end
            for _,target in ipairs(targets) do
                if self:isEnemy(target) then
                    return target
                end
            end
        end
        local last = {}
        for _,target in ipairs(targets) do
            if self:isEnemy(target) then
                table.insert(last, target)
            end
        end
        if #last > 0 then return last[math.random(1, #last)] end
        return nil
    end
end

sgs.ai_playerchosen_intention.nyarz_zhennan = function(self, from, to)
    if not from:hasFlag("nyarz_zhennan_more") then
        sgs.updateIntention(from, to, 60)
    else
        sgs.updateIntention(from, to, 0)
    end
end