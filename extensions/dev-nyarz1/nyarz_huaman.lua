-- 花鬘
nyarz_huaman = sgs.General(extension, "nyarz_huaman", "shu", 3, false, false, false)

nyarz_mansi = sgs.CreateTriggerSkill{
	name = "nyarz_mansi",
	events = {sgs.EventPhaseStart, sgs.TargetConfirmed, sgs.Damage},
	frequency = sgs.Skill_NotFrequent,
	on_trigger = function(self, event, player, data, room)
		if event == sgs.EventPhaseStart then
			if player:getPhase() ~= sgs.Player_Play then return false end
			local savage_assault = sgs.Sanguosha:cloneCard("savage_assault", sgs.Card_SuitToBeDecided, -1)
			savage_assault:setSkillName("_"..self:objectName())
			if savage_assault:isAvailable(player) and room:askForSkillInvoke(player, self:objectName(), sgs.QVariant("use")) then
				room:broadcastSkillInvoke(self:objectName())
				room:useCard(sgs.CardUseStruct(savage_assault, player, sgs.SPlayerList(), true), true)
				return
			end
			savage_assault:deleteLater()
		elseif event == sgs.TargetConfirmed then
			local use = data:toCardUse()
			if use.card:objectName() == "savage_assault" and use.to:contains(player) then
				local log = sgs.LogMessage()
				log.type = "#WuyanGooD"
				log.from = player
				log.to:append(use.from)
				log.arg = "savage_assault"
				log.arg2 = self:objectName()
				room:sendLog(log)
				room:notifySkillInvoked(player, self:objectName())
				room:broadcastSkillInvoke(self:objectName())

				room:drawCards(player, 1, self:objectName())
				room:drawCards(use.from, 1, self:objectName())

				local nullified_list = use.nullified_list
				table.insert(nullified_list, player:objectName())
				use.nullified_list = nullified_list
				data:setValue(use)
			end
		elseif event == sgs.Damage then
			local damage = data:toDamage()
			if damage.card and damage.card:objectName() == "savage_assault" then
				room:sendCompulsoryTriggerLog(player, self:objectName(), true, true)
				room:drawCards(player, 1, self:objectName())
			end
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName())
	end,
}

nyarz_shouying = sgs.CreateTriggerSkill{
	name = "nyarz_shouying",
	events = {sgs.TargetConfirmed},
	frequency = sgs.Skill_NotFrequent,
	on_trigger = function(self, event, player, data, room)
		local use = data:toCardUse()
		if use.card:isKindOf("SkillCard") or use.card:isKindOf("EquipCard") or use.card:isKindOf("DelayedTrick") then return false end
		if use.from:objectName() == player:objectName() then
			if use.card:isVirtualCard() then return false end
			for _,target in sgs.qlist(use.to) do
				if target:objectName() ~= player:objectName() then
					local prompt = string.format("get:%s:",use.card:objectName())
					if room:askForSkillInvoke(player, self:objectName(), sgs.QVariant(prompt)) then
						room:setPlayerMark(player, "nyarz_shouying-Clear", 1)
						room:broadcastSkillInvoke(self:objectName())
						room:obtainCard(player, use.card, true)
					end
					break
				end
			end
		elseif use.from and use.from:objectName() ~= player:objectName() and use.to:contains(player) then
			local prompt = string.format("nullified:%s::%s:",use.card:objectName(),use.from:getGeneralName())
			room:setPlayerFlag(use.from, "nyarz_shouying")
			if room:askForSkillInvoke(player, self:objectName(), sgs.QVariant(prompt)) then
				room:setPlayerMark(player, "nyarz_shouying-Clear", 1)
				room:setPlayerFlag(use.from, "-nyarz_shouying")
				room:broadcastSkillInvoke(self:objectName())

				if use.from:isAlive() and (not use.from:isNude()) then
					room:throwCard(room:askForCardChosen(player, use.from, "he", self:objectName()), use.from, player)
				end

				local nullified_list = use.nullified_list
				table.insert(nullified_list, player:objectName())
				use.nullified_list = nullified_list
				data:setValue(use)
			else
				room:setPlayerFlag(use.from, "-nyarz_shouying")
			end
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName()) and target:getMark("nyarz_shouying-Clear") == 0
	end,
}

nyarz_zhanyuan = sgs.CreateTriggerSkill{
	name = "nyarz_zhanyuan",
	events = {sgs.EventPhaseStart},
	frequency = sgs.Skill_Limited,
	waked_skills = "nyarz_xili",
	on_trigger = function(self, event, player, data, room)
		local target = room:askForPlayerChosen(player, room:getOtherPlayers(player), self:objectName(), "@nyarz_zhanyuan", true, true)
		if target then
			room:broadcastSkillInvoke(self:objectName())
			room:setPlayerMark(player, self:objectName(), 1)
			room:doSuperLightbox(player:getGeneralName(), self:objectName())
			local duel = sgs.Sanguosha:cloneCard("duel", sgs.Card_SuitToBeDecided, -1)
			duel:setSkillName("_"..self:objectName())
			if player:isProhibited(target, duel) then
				duel:deleteLater()
			else
				room:useCard(sgs.CardUseStruct(duel, player, target, false), true)
			end

			if player:isAlive() then 
				room:gainMaxHp(player, 1, self:objectName())
				room:drawCards(player, 2, self:objectName())
				room:acquireSkill(player, "nyarz_xili") 
			end
			if target:isAlive() then room:acquireSkill(target, "nyarz_xili") end
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName()) 
		and target:getPhase() == sgs.Player_Start and target:getMark(self:objectName()) == 0
	end,
}

nyarz_xili = sgs.CreateTriggerSkill{
	name = "nyarz_xili",
	events = {sgs.CardFinished},
	frequency = sgs.Skill_NotFrequent,
	on_trigger = function(self, event, player, data, room)
		local use = data:toCardUse()
		if use.card:getSkillName() == self:objectName() then return false end
		if use.card:isKindOf("BasicCard") or use.card:isNDTrick() then else return false end
		if not use.from:objectName() == player:objectName() then return false end
		if use.to:length() ~= 1 then return false end
		local target = use.to:first()
		room:setPlayerFlag(player, "nyarz_xili")
		for _,other in sgs.qlist(room:getOtherPlayers(player)) do
			if target:isDead() then 
				room:setPlayerFlag(player, "-nyarz_xili") 
				return false 
			end
			if other:hasSkill(self:objectName()) and other:getMark("nyarz_xili-Clear") == 0 then
				local card = sgs.Sanguosha:cloneCard(use.card:objectName(), sgs.Card_SuitToBeDecided, -1)
				card:setSkillName("_"..self:objectName())
				local prompt = string.format("use:%s::%s:", target:getGeneralName(), card:objectName())
				if (not other:isProhibited(target, card)) and other:canUse(card, target, true) then
					if room:askForSkillInvoke(other, self:objectName(), sgs.QVariant(prompt)) then
						room:setPlayerMark(other, "nyarz_xili-Clear", 1)
						room:useCard(sgs.CardUseStruct(card, other, target, true), false)
					else
						card:deleteLater()
					end
				else
					card:deleteLater()
				end
			end
		end
		room:setPlayerFlag(player, "-nyarz_xili") 
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName()) 
	end,
}

nyarz_xili_buff = sgs.CreateTargetModSkill{
	name = "#nyarz_xili_buff",
	pattern = ".",
	residue_func = function(self, from, card)
		if card:getSkillName() == "nyarz_xili" or card:getSkillName() == "_nyarz_xili" then return 1000 end
		return 0
	end,
	distance_limit_func = function(self, from, card)
		if card:getSkillName() == "nyarz_xili" or card:getSkillName() == "_nyarz_xili" then return 1000 end
		return 0
	end,
}

nyarz_huaman:addSkill(nyarz_mansi)
nyarz_huaman:addSkill(nyarz_shouying)
nyarz_huaman:addSkill(nyarz_zhanyuan)
extension:insertRelatedSkills("nyarz_xili", "#nyarz_xili_buff")
if not sgs.Sanguosha:getSkill("nyarz_xili") then skills:append(nyarz_xili) end
if not sgs.Sanguosha:getSkill("#nyarz_xili_buff") then skills:append(nyarz_xili_buff) end

sgs.LoadTranslationTable{
	["nyarz_huaman"] = "群阴·花鬘",
	["&nyarz_huaman"] = "花鬘",
	["#nyarz_huaman"] = "锋丽鬘影",
	["designer:nyarz_huaman"] = "Nyarz",

	["nyarz_mansi"] = "蛮嗣",
	[":nyarz_mansi"] = "出牌阶段开始时，你可以视为使用一张【南蛮入侵】。\
	你使用【南蛮入侵】造成伤害时，摸1张牌。\
	当你成为【南蛮入侵】的目标时，令此牌对你无效，你与此牌使用者各摸1张牌。",
	["nyarz_mansi:use"] = "你可以视为使用一张【南蛮入侵】",
	["nyarz_shouying"] = "薮影",
	[":nyarz_shouying"] = "每回合限一次，①当你使用基本牌或普通锦囊牌指定其他角色为目标后，你可以获得此牌。\
	②当你成为其他角色使用基本牌或普通锦囊牌的目标后，你可以令此牌对你无效并弃置其一张牌。",
	["nyarz_shouying:get"] = "你可以获得你使用的 【%src】",
	["nyarz_shouying:nullified"] = "你可以令【%src】对你无效并弃置 %arg 一张牌",
	["nyarz_zhanyuan"] = "战缘",
	[":nyarz_zhanyuan"] = "限定技，准备阶段，你可以选择一名其他角色，视为对其使用了一张【决斗】。此牌结算后，你加一点体力上限并摸两张牌，你与该角色获得【系力】。",
	["@nyarz_zhanyuan"] = "你可以选择一名其他角色，视为对其使用了一张【决斗】。此牌结算后，你加一点体力上限并摸两张牌，你与该角色获得【系力】",
	["nyarz_xili"] = "系力",
	[":nyarz_xili"] = "每回合限一次，当其他拥有“系力”的角色使用的仅指定唯一目标的基本牌或普通锦囊牌结算后，你可以视为对相同目标使用了一张相同牌名的牌。",
	["nyarz_xili:use"] = "你可以视为对%src使用了一张【%arg】",

	["$nyarz_mansi1"] = "昔吾祖舞干戈以战炎黄，今其子亦如是。",
	["$nyarz_mansi2"] = "笑饮蛟蟒血，豪驱巨象兵，谁问谁堪敌手？",
	["$nyarz_shouying1"] = "林麓藏躯，倩影难寻。",
	["$nyarz_shouying2"] = "薮泽匿痕，芳踪无径。",
	["$nyarz_zhanyuan1"] = "寒光结妙缘，金戈留英姿。",
	["$nyarz_zhanyuan2"] = "沙场幸结缘，征战共郎君。",
	["$nyarz_xili1"] = "齐心并进，可拔坚城，可略千里。",
	["$nyarz_xili2"] = "协力共济，可摧锋镝，可破万军。",
	["~nyarz_huaman"] = "草木已折，蛮人失所。",
}
-- AI
--蛮嗣

sgs.ai_skill_invoke.nyarz_mansi = function(self, data)
    local savage_assault = sgs.Sanguosha:cloneCard("savage_assault", sgs.Card_SuitToBeDecided, -1)
    savage_assault:setSkillName("_nyarz_mansi")
    savage_assault:deleteLater()

    return self:getAoeValue(savage_assault) > 0
end

--薮影

sgs.ai_skill_invoke.nyarz_shouying = function(self, data)
    local prompt = data:toString()
    if string.find(prompt, "get") then return true end
    local neednts = {"savage_assault","god_salvation","amazing_grace","peach","ex_nihilo"}
    for _,neednt in ipairs(neednts) do
        if string.find(prompt, neednt) then return false end
    end
    if string.find(prompt, "iron_chain") and self.player:isChained() then return false end
    if string.find(prompt, "nullified") then
        for _,p in sgs.qlist(self.room:getAlivePlayers()) do
            if p:hasFlag("nyarz_shouying") then
                return self:isEnemy(p)
            end
        end
    end
    return false 
end

--战缘

sgs.ai_skill_playerchosen.nyarz_zhanyuan = function(self, targets)
    if self.player:getHp() == 1 or self.player:getHandcardNum() > 4 then return nil end
    for _,target in sgs.qlist(targets) do
		if self:isFriend(target) and target:getHp() > 2 then
			return target
		end
	end
    return nil
end

sgs.ai_playerchosen_intention.nyarz_zhanyuan = function(self, from, to)
	sgs.updateIntention(from, to, -200)
end

--系力

sgs.ai_skill_invoke.nyarz_xili = function(self, data)
    for _,p in sgs.qlist(self.room:getAlivePlayers()) do
        if p:hasFlag("nyarz_xili") then
            return self:isFriend(p)
        end
    end
end