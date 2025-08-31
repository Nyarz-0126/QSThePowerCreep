nyarz_xusheng = sgs.General(extension, "nyarz_xusheng", "wu", 4, true, false, false)

nyarz_pojunVS = sgs.CreateZeroCardViewAsSkill
{
	name = "nyarz_pojun",
	response_pattern = "@@nyarz_pojun",
	view_as = function(self)
		local slash = sgs.Sanguosha:cloneCard("slash", sgs.Card_SuitToBeDecided, -1)
		slash:setSkillName(self:objectName())
		return slash
	end,
	enabled_at_play = function(self, player)
		return false
	end,
}

nyarz_pojun = sgs.CreateTriggerSkill{
	name = "nyarz_pojun",
	events = {sgs.EventPhaseStart, sgs.TargetConfirmed, sgs.DamageCaused},
	frequency = sgs.Skill_NotFrequent,
	view_as_skill = nyarz_pojunVS,
	priority = 1,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		if event == sgs.EventPhaseStart then
			if player:getPhase() ~= sgs.Player_Play then return false end
			room:askForUseCard(player, "@@nyarz_pojun", "@nyarz_pojun", -1, sgs.Card_MethodUse, false, nil, nil, nil)
		end
		if event == sgs.TargetConfirmed then
			local use = data:toCardUse()
			if use.from and use.from:objectName() == player:objectName() and use.card:isKindOf("Slash") then else return false end

			for _,target in sgs.qlist(use.to) do
				if not target:isNude() then
					room:setPlayerFlag(target, "nyarz_pojun_target")
					local max = math.min(target:getMaxHp(), target:getCards("he"):length())
					local prompt = string.format("put:%s::%s:", target:getGeneralName(), max)
					if room:askForSkillInvoke(player, self:objectName(), sgs.QVariant(prompt)) then
						room:broadcastSkillInvoke(self:objectName())
						room:setPlayerFlag(target, "-nyarz_pojun_target")
						
						--[[local choices = {}
						for i = 1, max, 1 do
							table.insert(choices, tostring(i))
						end
						local num = tonumber(room:askForChoice(player, self:objectName(), table.concat(choices, "+")))]]
						local remove = sgs.IntList()

						for i = 1, max do--进行多次执行
							local id = room:askForCardChosen(player, target, "he", self:objectName(),
								false,--选择卡牌时手牌不可见
								sgs.Card_MethodDiscard,--设置为弃置类型
								remove,--将子卡表设置为不可选卡牌id表（保证每张卡只能被选择一次）
								i>1)--只有执行过一次选择才可取消
							if id < 0 then break end--如果卡牌id无效就结束多次执行
							remove:append(id)--将选择的id添加到虚拟卡的子卡表
						end

						local views = sgs.SPlayerList()
						views:append(target)
						target:addToPile("nyarz_pojun", remove, false, views)
					else
						room:setPlayerFlag(target, "-nyarz_pojun_target")
					end
				end
			end
		end
		if event == sgs.DamageCaused then
			local damage = data:toDamage()
			if damage.to:isDead() then return false end
			if damage.to:getPile("nyarz_pojun") and damage.to:getPile("nyarz_pojun"):length() > 0 then
				room:sendCompulsoryTriggerLog(player, self:objectName(), true, false)

				local disnum = math.ceil(damage.to:getPile("nyarz_pojun"):length()/2)
				local dis = sgs.IntList()
				for _,id in sgs.qlist(damage.to:getPile("nyarz_pojun")) do
					dis:append(id)
					disnum = disnum - 1
					if disnum <= 0 then break end
				end

				--[[local log = sgs.LogMessage()
				log.type = "$MoveToDiscardPile"
				log.from = player
				log.card_str = table.concat(sgs.QList2Table(dis), "+")
				room:sendLog(log)

				local reason2 = sgs.CardMoveReason(sgs.CardMoveReason_S_REASON_PUT, player:objectName(), self:objectName(), "")
				local move2 = sgs.CardsMoveStruct(dis, nil, sgs.Player_DiscardPile, reason2)
				room:moveCardsAtomic(move2, true)]]--

				local reason2 = sgs.CardMoveReason(sgs.CardMoveReason_S_REASON_GOTCARD, player:objectName(), "nyarz_pojun", "")
				local move2 = sgs.CardsMoveStruct(dis, player, sgs.Player_PlaceHand, reason2)
				room:moveCardsAtomic(move2, true)
			end
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName())
	end,
}

nyarz_pojun_buff = sgs.CreateTargetModSkill{
	name = "#nyarz_pojun_buff",
	residue_func = function(self, from, card)
		if card:getSkillName() == "nyarz_pojun" then return 1000 end
		return 0
	end,
	distance_limit_func = function(self, from, card)
		if card:getSkillName() == "nyarz_pojun" then return 1000 end
		return 0
	end,
}

nyarz_pojun_return = sgs.CreateTriggerSkill{
	name = "#nyarz_pojun_return",
	events = {sgs.EventPhaseStart},
	frequency = sgs.Skill_NotFrequent,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		if player:getPhase() ~= sgs.Player_NotActive then return false end
		for _,target in sgs.qlist(room:getAlivePlayers()) do
			if target:isAlive() and target:getPile("nyarz_pojun") and target:getPile("nyarz_pojun"):length() > 0 then
				--[[local reason2 = sgs.CardMoveReason(sgs.CardMoveReason_S_REASON_GOTCARD, target:objectName(), "nyarz_pojun", "")
				local move2 = sgs.CardsMoveStruct(target:getPile("nyarz_pojun"), target, sgs.Player_PlaceHand, reason2)
				room:moveCardsAtomic(move2, true)]]--
				local obtain = sgs.Sanguosha:cloneCard("jink", sgs.Card_SuitToBeDecided, -1)
				obtain:addSubcards(target:getPile("nyarz_pojun"))
				room:obtainCard(target, obtain, false)
				obtain:deleteLater()
			end
		end
	end,
	can_trigger = function(self, target)
		return target ~= nil
	end,
}

nyarz_xusheng:addSkill(nyarz_pojun)
nyarz_xusheng:addSkill(nyarz_pojunVS)
nyarz_xusheng:addSkill(nyarz_pojun_buff)
nyarz_xusheng:addSkill(nyarz_pojun_return)
extension:insertRelatedSkills("nyarz_pojun", "#nyarz_pojun_buff")
extension:insertRelatedSkills("nyarz_pojun", "#nyarz_pojun_return")

sgs.LoadTranslationTable{
	["nyarz_xusheng"] = "群阴·徐盛",
	["&nyarz_xusheng"] = "徐盛",
	["#nyarz_xusheng"] = "破军杀将",
	["designer:nyarz_xusheng"] = "Nyarz",

	["nyarz_pojun"] = "破军",
	[":nyarz_pojun"] = "出牌阶段开始时，你可以视为使用了一张无距离限制且不计次数的【杀】。\
	当你使用【杀】指定目标后，你可以将目标至多X张牌移出游戏直到当前回合结束。（X为其体力上限）\
	在你对一名其他角色造成伤害时，若其武将牌上有因此技能移出游戏的牌，你获得其中一半。（向上取整）",
	["@nyarz_pojun"] = "你可以视为使用了一张无距离限制且不计次数的【杀】",
	["nyarz_pojun:put"] = "你可以发动“破军”将 %src 至多 %arg 张牌移出游戏直到当前回合结束",

	["$nyarz_pojun1"] = "战将临阵，斩关刈城！",
	["$nyarz_pojun2"] = "区区数百魏军，看我一击灭之。",
	["~nyarz_xusheng"] = "来世……愿再为我江东之臣！",
}