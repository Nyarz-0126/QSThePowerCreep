-- 诸葛果
nyarz_zhugeguo = sgs.General(extension, "nyarz_zhugeguo", "shu", 3, false, false, false)

nyarz_qirang = sgs.CreateTriggerSkill{
	name = "nyarz_qirang",
	events = {sgs.CardUsed, sgs.EventPhaseChanging},
	frequency = sgs.Skill_NotFrequent,
	on_trigger = function(self, event, player, data, room)
		if event == sgs.CardUsed then
			local use = data:toCardUse()
			if use.card:isKindOf("EquipCard") then
				if room:askForSkillInvoke(player, self:objectName(), sgs.QVariant("equip")) then
					room:broadcastSkillInvoke(self:objectName())
					for _, id in sgs.qlist(room:getDrawPile()) do
						local card = sgs.Sanguosha:getCard(id)
						if card:isKindOf("TrickCard") then
							room:obtainCard(player, card, true)
							break
						end
					end
				end
			elseif use.card:isKindOf("TrickCard") and player:getMaxCards() > 0 then
				local prompt = string.format("trick:%s::%s:",use.card:objectName(),player:getMaxCards())
				if room:askForSkillInvoke(player, self:objectName(), sgs.QVariant(prompt)) then
					room:broadcastSkillInvoke(self:objectName())
					room:addPlayerMark(player, "nyarz_qirang_max-SelfClear")
					room:drawCards(player, 2, self:objectName())

					local log = sgs.LogMessage()
					log.type = "$nyarz_qirang_norespond"
					log.from = player
					log.arg = self:objectName()
					log.card_str = use.card:toString()
					room:sendLog(log)

					local no_respond_list = use.no_respond_list
					table.insert(no_respond_list, "_ALL_TARGETS")
					use.no_respond_list = no_respond_list
					data:setValue(use)
				end
			end
		elseif event == sgs.EventPhaseChanging then
			local change = data:toPhaseChange()
			if change.to == sgs.Player_NotActive then
				local x = player:getMaxCards() - player:getHp()
				if x == 0 then return false end
				if x < 0 then x = x * -1 end
				room:sendCompulsoryTriggerLog(player, self:objectName(), true, true)
				room:setPlayerMark(player, "&nyarz_qirang", x)

				local log = sgs.LogMessage()
				log.type = "$nyarz_qirang_distance"
				log.from = player
				log.arg = x
				room:sendLog(log)
			elseif change.from == sgs.Player_NotActive then
				room:setPlayerMark(player, "&nyarz_qirang", 0)
			end
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName())
	end,
}

nyarz_qirang_max = sgs.CreateMaxCardsSkill{
	name = "#nyarz_qirang_max",
	extra_func = function(self, target)
		if target:getMark("nyarz_qirang_max-SelfClear") > 0 then
			return (-1)*target:getMark("nyarz_qirang_max-SelfClear")
		end
	end,
}

nyarz_qirang_dist = sgs.CreateDistanceSkill{
	name = "#nyarz_qirang_dist",
	correct_func = function(self, from, to)
		return to:getMark("&nyarz_qirang")
	end,
}

nyarz_dengxian = sgs.CreateTriggerSkill{
	name = "nyarz_dengxian",
	events = {sgs.EventPhaseStart},
	frequency = sgs.Skill_Wake,
	waked_skills = "nyarz_jinghong",
	on_trigger = function(self, event, player, data, room)
		room:sendCompulsoryTriggerLog(player, self:objectName(), true, true)
		room:setPlayerMark(player, self:objectName(), 1)
		room:doSuperLightbox(player:getGeneralName(), self:objectName())
		for _,id in sgs.qlist(room:getDrawPile()) do
			local card = sgs.Sanguosha:getCard(id)
			if card:isKindOf("EquipCard") and player:isAlive() then
				local n = card:getRealCard():toEquipCard():location()
				if not player:getEquip(n) and player:canUse(card, player, true) then
					room:useCard(sgs.CardUseStruct(card, player, player), true)
					if player:getEquips():length() == 5 then
						break
					end
					room:getThread():delay(800)
				end
			end
		end
		room:acquireSkill(player, "nyarz_jinghong")
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName()) and (target:getMaxCards() == 0 or target:canWake(self:objectName()))
		and target:getPhase() == sgs.Player_Finish and target:getMark(self:objectName()) == 0
	end,
}

nyarz_jinghong = sgs.CreateTriggerSkill{
	name = "nyarz_jinghong",
	events = {sgs.EventPhaseStart},
	frequency = sgs.Skill_Compulsory,
	on_trigger = function(self, event, player, data, room)
		local phase = player:getPhase()
		if phase == sgs.Player_Judge or phase == sgs.Player_Discard then
			room:sendCompulsoryTriggerLog(player, self:objectName(), true, true)
			local new_phase
			local prompt
			if phase == sgs.Player_Judge then
				prompt = "nyarz_jinghong_judge"
			else
				prompt = "nyarz_jinghong_discard"
			end
			local choices = "draw+play"
			local choice = room:askForChoice(player, self:objectName(), choices, sgs.QVariant(), nil, prompt)
			if choice == "draw" then
				new_phase = sgs.Player_Draw
			else
				new_phase = sgs.Player_Play
			end

			local log = sgs.LogMessage()
			log.type = "$nyarz_jinghong_change"
			log.from = player
			log.arg = self:objectName()
			log.arg2 = player:getPhaseString()
			log.arg3 = choice
			room:sendLog(log)

			local thread = room:getThread()
			local old_phase = player:getPhase()
			player:setPhase(new_phase)
			room:broadcastProperty(player, "phase")
			if not thread:trigger(sgs.EventPhaseStart, room, player) then
				thread:trigger(sgs.EventPhaseProceeding, room, player)
			end
			thread:trigger(sgs.EventPhaseEnd, room, player)
			player:setPhase(old_phase)
			room:broadcastProperty(player, "phase")
			return true
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName())
	end,
}

nyarz_zhugeguo:addSkill(nyarz_qirang)
nyarz_zhugeguo:addSkill(nyarz_qirang_max)
nyarz_zhugeguo:addSkill(nyarz_qirang_dist)
nyarz_zhugeguo:addSkill(nyarz_dengxian)
extension:insertRelatedSkills("nyarz_qirang", "#nyarz_qirang_max")
extension:insertRelatedSkills("nyarz_qirang", "#nyarz_qirang_dist")
if not sgs.Sanguosha:getSkill("nyarz_jinghong") then skills:append(nyarz_jinghong) end

sgs.LoadTranslationTable{
	["nyarz_zhugeguo"] = "群阴·诸葛果",
	["&nyarz_zhugeguo"] = "诸葛果",
	["#nyarz_zhugeguo"] = "凤阁乘烟",
	["designer:nyarz_zhugeguo"] = "Nyarz",

	["nyarz_qirang"] = "祈禳",
	[":nyarz_qirang"] = "在你使用装备牌时，你可以从牌堆中获得一张锦囊牌。\
	当你使用锦囊牌时，若你的手牌上限大于0，你可以令你的手牌上限-1直到你的下一次回合结束，然后此牌不可被响应，你摸两张牌。\
	回合结束时，你令其他角色与你计算距离时+X直到你的下个回合开始。（X为你的手牌上限与体力值的差值）",
	["nyarz_qirang:equip"] = "你可以从牌堆中获得一张锦囊牌",
	["nyarz_qirang:trick"] = "你可以令你的手牌上限-1直到你的下一次回合结束，然后【%src】不可被响应，你摸两张牌<br/>当前手牌上限为 %arg",
	["$nyarz_qirang_norespond"] = "%from 使用的 %card 因 %arg 的效果不可被响应。",
	["$nyarz_qirang_distance"] = "其他角色与 %from 计算距离时须 +%arg 。",
	["nyarz_dengxian"] = "登仙",
	[":nyarz_dengxian"] = "觉醒技，结束阶段，若你的手牌上限为0，你从牌堆中为你每个空置装备栏使用一张对应装备，然后获得“惊鸿”。",
	["nyarz_jinghong"] = "惊鸿",
	[":nyarz_jinghong"] = "锁定技，你的判定阶段和弃牌阶段开始时，你选择将此阶段改为摸牌阶段或出牌阶段。",
	["nyarz_jinghong_judge"] = "你要将判定阶段修改为的阶段",
	["nyarz_jinghong_discard"] = "你要将弃牌阶段修改为的阶段",
	["nyarz_jinghong:draw"] = "摸牌阶段",
	["nyarz_jinghong:play"] = "出牌阶段",
	["$nyarz_jinghong_change"] = "%from 发动 %arg 将 %arg2 阶段改为了 %arg3 阶段。",

	["$nyarz_qirang1"] = "问天祈月禳丰岁，福国安家佑庶民。",
	["$nyarz_qirang2"] = "天明月朗混星斗，人顺家宁是中秋。",
	["$nyarz_dengxian1"] = "龙鹤天仙迎，乘烟入玉京。",
	["$nyarz_dengxian2"] = "承云御鹤，举形升虚。",
	["$nyarz_jinghong1"] = "乘风归仙阙，踏月至蟾宫。",
	["$nyarz_jinghong2"] = "蓬莱阙下霓裳舞，广寒宫里落玉声。",
	["~nyarz_zhugeguo"] = "化羽难成，仙境已逝。",
}
-- AI
--祈禳

sgs.ai_skill_invoke.nyarz_qirang = true

--惊鸿

sgs.ai_skill_choice["nyarz_jinghong"] = function(self, choices, data)
    if self.player:getHandcardNum() <= 4 then return "draw" end
    if self:getCardsNum("Slash") == 0 then return "draw" end
    local use = 0
    for _,card in sgs.qlist(self.player:getHandcards()) do
        if card:isAvailable(self.player) then
            local will = self:aiUseCard(card)
            if will.to then use = use + 1 end
            if use >= 4 then return "play" end
        end
    end
    return "draw"
end
