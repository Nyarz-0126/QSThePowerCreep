
nyarz_duyu = sgs.General(extension, "nyarz_duyu", "jin", 4, true, false, false)

nyarz_zhaotao = sgs.CreateTriggerSkill{
	name = "nyarz_zhaotao",
	events = {sgs.CardUsed,sgs.CardResponded,sgs.TargetConfirmed},
	frequency = sgs.Skill_NotFrequent,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		if event == sgs.CardUsed then
			local use = data:toCardUse()
			if use.card and (not use.card:isKindOf("SkillCard")) then
				local views = sgs.SPlayerList()
				views:append(player)
				room:addPlayerMark(player, "&nyarz_zhaotao-Clear", 1, views)
			end
		end
		if event == sgs.CardResponded then 
			local response = data:toCardResponse()
			if response.m_isUse and response.m_card and (not response.m_card:isKindOf("SkillCard")) then
				local views = sgs.SPlayerList()
				views:append(player)
				room:addPlayerMark(player, "&nyarz_zhaotao-Clear", 1, views)
			end
		end
		if event == sgs.TargetConfirmed then
			local use = data:toCardUse()
			if use.from:objectName() == player:objectName()
			and (not use.card:isKindOf("SkillCard")) then
				if player:getHandcardNum() < player:getMark("&nyarz_zhaotao-Clear") then
					if room:askForSkillInvoke(player, self:objectName(), sgs.QVariant("draw")) then
						room:broadcastSkillInvoke(self:objectName(),math.random(1,2))
						room:setPlayerMark(player, "&nyarz_zhaotao-Clear", 0)
						player:drawCards(2, self:objectName())
					end
				end
				if player:getHandcardNum() == player:getMark("&nyarz_zhaotao-Clear") then
					local target = room:askForPlayerChosen(player, use.to, self:objectName(), "@nyarz_zhaotao", true, true)
					if target then
						room:broadcastSkillInvoke(self:objectName(),math.random(3,4))
						room:damage(sgs.DamageStruct(self:objectName(), player, target, 1, sgs.DamageStruct_Normal))
					end
				end
			end
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName())
	end,
}

nyarz_sanchen = sgs.CreateTriggerSkill{
	name = "nyarz_sanchen",
	events = {sgs.CardFinished,sgs.EventPhaseStart},
	frequency = sgs.Skill_NotFrequent,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		if event == sgs.EventPhaseStart then
			if player:getPhase() ~= sgs.Player_Finish then return false end
			for _,p in sgs.qlist(room:getAlivePlayers()) do
				if (not p:hasSkill(self:objectName())) then continue end

				if p:getPile("nyarz_sanchen"):length() >= 3 then
					local target = room:askForPlayerChosen(p, room:getAlivePlayers(), self:objectName(), "@nyarz_sanchen", true, true)
					if target then
						room:broadcastSkillInvoke(self:objectName())
						local obtain = sgs.Sanguosha:cloneCard("jink", sgs.Card_SuitToBeDecided, -1)
						obtain:addSubcards(p:getPile("nyarz_sanchen"))
						room:obtainCard(target, obtain, false)
						obtain:deleteLater()
						if p:isAlive() and target:objectName() ~= p:objectName() then 
							p:drawCards(1, self:objectName()) 
						end
					end
				end
			end
			return false
		end

		if (not player:hasSkill(self:objectName())) then return false end

		local use = data:toCardUse()
		if (not use.card) or use.card:isKindOf("SkillCard") then return false end
		if use.card:subcardsLength() <= 0 then return false end

		if use.card:isKindOf("DelayedTrick") then return false end
		if (room:getCardPlace(use.card:getEffectiveId()) == sgs.Player_PlaceHand) then return false end

		if player:getPile("nyarz_sanchen"):length() >= 3 then return false end
		for _,id in sgs.qlist(player:getPile("nyarz_sanchen")) do
			if sgs.Sanguosha:getCard(id):objectName() == use.card:objectName() then return false end
		end

		room:setPlayerMark(player, "nyarz_sanchen_quip", 0)
		if use.card:isKindOf("EquipCard") then room:setPlayerMark(player, "nyarz_sanchen_quip", 1) end
		if room:askForSkillInvoke(player, self:objectName(), sgs.QVariant("put:"..use.card:objectName())) then
			room:broadcastSkillInvoke(self:objectName())
			player:addToPile("nyarz_sanchen", use.card:getSubcards())
			if player:isDead() then return false end
			player:drawCards(1, self:objectName())
		end
	end,
	can_trigger = function(self, target)
		return target and target:isAlive()
	end,
}

nyarz_duyu:addSkill(nyarz_zhaotao)
nyarz_duyu:addSkill(nyarz_sanchen)

sgs.LoadTranslationTable{
	["nyarz_duyu"] = "群阴·杜预",
	["&nyarz_duyu"] = "杜预",
	["#nyarz_duyu"] = "威兵袭吴",
	["designer:nyarz_duyu"] = "杜预",

	["nyarz_zhaotao"] = "诏讨",
	[":nyarz_zhaotao"] = "你使用牌指定目标后，若你的手牌数：小于X，你可以摸两张牌并重置X；等于X，你可以对其中一名目标造成1点伤害。（X为你本回合使用的牌数）",
	["@nyarz_zhaotao"] = "你可以对其中一名目标造成1点伤害",
	["nyarz_zhaotao:draw"] = "你可以发动“诏讨”摸两张牌",
	["nyarz_sanchen"] = "三陈",
	[":nyarz_sanchen"] = "你使用的牌结算后，若你的“三陈”牌少于三张且没有与此牌相同牌名的牌，你可以将此牌置于你的武将牌上并摸一张牌。每名角色的结束阶段，若你拥有至少三张“三陈”牌，你可以将这些牌交给一名角色。若不为你，你摸一张牌。",
	["@nyarz_sanchen"] = "你可以将“三陈”牌交给一名角色",
	["nyarz_sanchen:put"] = "你可以发动“三陈”将【%src】置于你的武将牌上",

	["$nyarz_zhaotao1"] = "闻江南繁花绵千里，今可采之献于阙前。",
	["$nyarz_zhaotao2"] = "诸将砺兵日久，今诏来，六合终归一统！",
	["$nyarz_zhaotao3"] = "吞吴之志铸昆吾，剑出可破金石，平江海。",
	["$nyarz_zhaotao4"] = "奋精锐之师，乘争流之艟，渡弱水之江。",
	["$nyarz_sanchen1"] = "虎贲秣马，吴鹿待射，邀君览天下一统。",
	["$nyarz_sanchen2"] = "北卒为毫，南江为墨，丹青绘江南形胜。",
	["~nyarz_duyu"] = "吾恨长江，犹魏武之于赤壁，昭烈之于夷陵。",
}