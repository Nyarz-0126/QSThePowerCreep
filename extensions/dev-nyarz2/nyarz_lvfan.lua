nyarz_lvfan = sgs.General(extension, "nyarz_lvfan", "wu", 3, true, false, false)

nyarz_diaodu = sgs.CreateTriggerSkill{
	name = "nyarz_diaodu",
	events = {sgs.CardUsed,sgs.CardResponded,sgs.EventPhaseStart},
	frequency = sgs.Skill_NotFrequent,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		if event == sgs.CardUsed or event == sgs.CardResponded then
			local card 
			if event == sgs.CardUsed then
				card = data:toCardUse().card
			else
				local response = data:toCardResponse()
				if response.m_isUse then
					card = response.m_card
				end
			end
			if (not card) or (not card:isKindOf("EquipCard")) then return false end
			for _,p in sgs.qlist(room:findPlayersBySkillName(self:objectName())) do
				if p:isAlive() then
					if room:getTag("nyarz_diaodu") then room:removeTag("nyarz_diaodu") end
					local tag = sgs.QVariant()
					tag:setValue(player)
					room:setTag("nyarz_diaodu", tag)

					if room:askForSkillInvoke(p, self:objectName(), sgs.QVariant("draw:"..player:getGeneralName())) then
						room:broadcastSkillInvoke(self:objectName())
						p:drawCards(1, self:objectName())
						if player:isAlive() then player:drawCards(1, self:objectName()) end
					end
				end
				if player:isDead() then break end
			end
		end
		if event == sgs.EventPhaseStart then
			if (not player:hasSkill(self:objectName())) and player:getMark("tem_nyarz_diaodu") == 0 then return false end
			if player:getPhase() == sgs.Player_Start
			or player:getPhase() == sgs.Player_Finish
			or player:getMark("tem_nyarz_diaodu") > 0 then
				room:setPlayerMark(player, "tem_nyarz_diaodu", 0)
				local targets = sgs.SPlayerList()
				for _,p in sgs.qlist(room:getAlivePlayers()) do
					if (not p:isNude()) then targets:append(p) end
				end
				if targets:isEmpty() then return false end
				local target = room:askForPlayerChosen(player, targets, "nyarz_diaodu_get", "@nyarz_diaodu-get", true, true)
				if target then
					room:broadcastSkillInvoke(self:objectName())
					local card = room:askForCardChosen(player, target, "hej", self:objectName())
					local reason = sgs.CardMoveReason(sgs.CardMoveReason_S_REASON_ROB, player:objectName(), self:objectName(), "")
					room:obtainCard(player, sgs.Sanguosha:getCard(card), reason, false)
					if player:isAlive() then
						local tos = room:getOtherPlayers(target)
						if tos:isEmpty() then return false end
						local prompt = string.format("@nyarz_diaodu-give:%s::%s:", sgs.Sanguosha:getCard(card):objectName(), target:getGeneralName())
						local to = room:askForPlayerChosen(player, tos, "nyarz_diaodu_give", prompt, false, false)
						if to:objectName() ~= player:objectName() then
							local reason = sgs.CardMoveReason(sgs.CardMoveReason_S_REASON_GIVE, player:objectName(), self:objectName(), "")
							room:obtainCard(to, sgs.Sanguosha:getCard(card), reason, false)
						end
						if to:isAlive() and sgs.Sanguosha:getCard(card):isKindOf("EquipCard") 
						and room:getCardOwner(card):objectName() == to:objectName() then
							local prompt2 = string.format("@nyarz_diaodu-use:%s:", sgs.Sanguosha:getCard(card):objectName())
							room:askForUseCard(to, sgs.Sanguosha:getCard(card):toString(), prompt2)
						end
					end
				end
			end
		end
	end,
	can_trigger = function(self, target)
		return target ~= nil
	end,
}

nyarz_diancai = sgs.CreateTriggerSkill{
	name = "nyarz_diancai",
	events = {sgs.CardsMoveOneTime,sgs.EventPhaseEnd},
	frequency = sgs.Skill_NotFrequent,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		if event == sgs.CardsMoveOneTime then
			if (not player:hasSkill(self:objectName())) then return false end
			local move = data:toMoveOneTime()
			if move.from and move.from:objectName() == player:objectName()
			and (move.from_places:contains(sgs.Player_PlaceHand) or move.from_places:contains(sgs.Player_PlaceEquip)) then
				room:setPlayerMark(player, "nyarz_diancai", 1)
			end
		end
		if event == sgs.EventPhaseEnd then
			for _,p in sgs.qlist(room:findPlayersBySkillName(self:objectName())) do
				if p:getMark("nyarz_diancai") > 0 and p:isAlive() then
					room:setPlayerMark(p, "tem_nyarz_diaodu", 1)
					if p:getHandcardNum() >= p:getMaxHp() and p:getPhase() ~= sgs.Player_NotActive then continue end
					if room:askForSkillInvoke(p, self:objectName(), sgs.QVariant("draw")) then
						room:broadcastSkillInvoke(self:objectName())
						if p:getHandcardNum() < p:getMaxHp() then
							p:drawCards(p:getMaxHp() - p:getHandcardNum(), self:objectName())
						end
						if p:isAlive() and p:getPhase() == sgs.Player_NotActive then
							local skill = sgs.Sanguosha:getTriggerSkill("nyarz_diaodu")
							skill:trigger(sgs.EventPhaseStart, room, p, data)
						end
					end
				end
			end
			for _,p in sgs.qlist(room:getAlivePlayers()) do
				room:setPlayerMark(p, "tem_nyarz_diaodu", 0)
				room:setPlayerMark(p, "nyarz_diancai", 0)
			end
		end
	end,
	can_trigger = function(self, target)
		return target ~= nil
	end,
}

nyarz_lvfan:addSkill(nyarz_diaodu)
nyarz_lvfan:addSkill(nyarz_diancai)

sgs.LoadTranslationTable{
	["nyarz_lvfan"] = "群阴·吕范",
	["&nyarz_lvfan"] = "吕范",
	["#nyarz_lvfan"] = "金石之策",
	["designer:nyarz_lvfan"] = "Nyarz",

	["nyarz_diaodu"] = "调度",
	[":nyarz_diaodu"] = "①一名角色使用装备牌时，你可以与其各摸一张牌。\
	②准备阶段或结束阶段，你可以获得一名角色区域内的一张牌，然后将此牌交给另一名角色。若为装备牌，该角色可以使用之。",
	["nyarz_diaodu:draw"] = "你可以发动“调度”与 %src 各摸一张牌",
	["nyarz_diaodu_get"] = "调度",
	["nyarz_diaodu_give"] = "调度",
	["@nyarz_diaodu-get"] = "你可以发动“调度”获得一名角色区域内的一张牌",
	["@nyarz_diaodu-give"] = "请将【%src】交给 %arg 以外的一名角色",
	["@nyarz_diaodu-use"] = "你可以使用【%src】",
	["nyarz_diancai"] = "典财",
	[":nyarz_diancai"] = "每名角色的阶段结束时，若你此阶段失去过牌，你可以将手牌摸至体力上限。若此时在你的回合外，你可以发动一次“调度②”。",
	["nyarz_diancai:draw"] = "你可以发动“典财”将手牌摸至体力上限",

	["$nyarz_diaodu1"] = "刃利甲坚，乃胜战之因！",
	["$nyarz_diaodu2"] = "舟车不可不齐整，军器不可不精良！",
	["$nyarz_diancai1"] = "虽为少主，亦当因规用财！",
	["$nyarz_diancai2"] = "资财虽为身外物，然不可乱用奢费！",
	["~nyarz_lvfan"] = "望主公，久踞江东。",
}