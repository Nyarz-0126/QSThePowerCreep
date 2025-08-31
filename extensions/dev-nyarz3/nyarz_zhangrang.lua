nyarz_zhangrang = sgs.General(extension, "nyarz_zhangrang", "qun", 3, true, true, false)

nyarz_luanzheng = sgs.CreateZeroCardViewAsSkill
{
	name = "nyarz_luanzheng",
	guhuo_type = "lr",
	view_as = function(self)
		local cc = nyarz_luanzhengCard:clone()
		if sgs.Sanguosha:getCurrentCardUseReason() == sgs.CardUseStruct_CARD_USE_REASON_PLAY then
			local card = sgs.Self:getTag("nyarz_luanzheng"):toCard()
			cc:setUserString(card:objectName())
			return cc
		else
			local pattern = sgs.Sanguosha:getCurrentCardUsePattern()
			if pattern == "slash" then pattern = "Slash" end
			cc:setUserString(pattern)
			return cc
		end
	end,
	enabled_at_play = function(self, player)
		return player:getMark("nyarz_luanzheng_failed-Clear") == 0
	end,
	--[[enabled_at_nullification = function(self, player)
		if player:getMark("nyarz_luanzheng_failed-Clear") > 0 then return false end
		if sgs.Sanguosha:getCurrentCardUseReason() == sgs.CardUseStruct_CARD_USE_REASON_RESPONSE then return false end
		return player:getMark("nyarz_luanzheng_guhuo_remove_nullification_lun") == 0
	end,]]
	enabled_at_response = function(self, player, pattern)
		if player:getMark("nyarz_luanzheng_failed-Clear") > 0 then return false end
		if sgs.Sanguosha:getCurrentCardUseReason() == sgs.CardUseStruct_CARD_USE_REASON_RESPONSE then return false end
		local patterns = {"peach","analeptic", "jink", "nullification"}
		for _,item in ipairs(patterns) do
			local mark = string.format("nyarz_luanzheng_guhuo_remove_%s_lun", item)
			if string.find(pattern, item) and player:getMark(mark) == 0 then return true end
		end
		if pattern == "slash" or pattern == "Slash" then
			local slashes = {"slash", "thunder_slash", "fire_slash"}
			for _,item in ipairs(slashes) do
				local mark = string.format("nyarz_luanzheng_guhuo_remove_%s_lun", item)
				if string.find(pattern, item) and player:getMark(mark) == 0 then return true end
			end
		end
		if pattern == "Jink" and player:getMark("nyarz_luanzheng_guhuo_remove_jink_lun") == 0 then return true end
		return false
	end
}

nyarz_luanzhengCard = sgs.CreateSkillCard
{
	name = "nyarz_luanzheng",
	will_throw = false,
	filter = function(self, targets, to_select)
		local pattern = self:getUserString()
		if pattern == "normal_slash" then pattern = "slash" end
		if pattern == "Slash" then pattern = "slash" end
		if pattern == "Jink" then pattern = "jink" end
		if pattern == "peach+analeptic" then pattern = "peach" end

		local card = sgs.Sanguosha:cloneCard(pattern, sgs.Card_SuitToBeDecided, -1)
		card:setSkillName("nyarz_luanzheng")
		card:deleteLater()

		if card and card:targetFixed() then
			return false
		end
		local qtargets = sgs.PlayerList()
		for _, p in ipairs(targets) do
			qtargets:append(p)
		end
		return card and card:targetFilter(qtargets, to_select, sgs.Self) and not sgs.Self:isProhibited(to_select, card, qtargets)
	end,
	feasible = function(self, targets)
		local pattern = self:getUserString()
		if pattern == "normal_slash" then pattern = "slash" end
		if pattern == "Slash" then pattern = "slash" end
		if pattern == "Jink" then pattern = "jink" end
		if pattern == "peach+analeptic" then pattern = "peach" end

		local card = sgs.Sanguosha:cloneCard(pattern, sgs.Card_SuitToBeDecided, -1)
		card:setSkillName("nyarz_luanzheng")
		card:deleteLater()

		local qtargets = sgs.PlayerList()
		for _, p in ipairs(targets) do
			qtargets:append(p)
		end
		if card and card:canRecast() and #targets == 0 then
			return false
		end

		if sgs.Sanguosha:getCurrentCardUseReason() == sgs.CardUseStruct_CARD_USE_REASON_PLAY
		and (not card:isAvailable(sgs.Self)) then return false end

		return card and card:targetsFeasible(qtargets, sgs.Self) --and card:isAvailable(sgs.Self)
	end,
	on_validate = function(self, card_use)
		local player = card_use.from
		local room = player:getRoom()

		local pattern = self:getUserString()
		if pattern == "normal_slash" then pattern = "slash" end
		local mark = string.format("nyarz_luanzheng_guhuo_remove_%s_lun", pattern)
		room:setPlayerMark(player, mark, 1)
		if pattern == "slash" then
			room:setPlayerMark(player, "nyarz_luanzheng_guhuo_remove_normal_slash_lun", 1)
		end

		local card = sgs.Sanguosha:cloneCard(pattern, sgs.Card_SuitToBeDecided, -1)
		card:setSkillName(self:objectName())

		local put = room:askForExchange(player, "nyarz_luanzheng_put", 1, 1, true, "@nyarz_luanzheng-put", true)
		if put then
			local log = sgs.LogMessage()
			log.type = "$nyarz_luanzheng_put"
			log.from = player
			log.arg = self:objectName()
			log.card_str = table.concat(sgs.QList2Table(put:getSubcards()), "+")
			room:sendLog(log)
			--room:broadcastSkillInvoke(self:objectName())

			local reason = sgs.CardMoveReason(sgs.CardMoveReason_S_REASON_PUT, player:objectName(), self:objectName(), "")
			local move = sgs.CardsMoveStruct(put:getSubcards(), nil, sgs.Player_DrawPile, reason)
			room:moveCardsAtomic(move, true)
			--room:getThread():delay()
		else
			room:setCardFlag(card, "nyarz_luanzheng")
		end

		return card
	end,
	on_validate_in_response = function(self, player)
		local room = player:getRoom()

		local pattern = self:getUserString()
		if pattern == "normal_slash" then pattern = "slash" end
		if pattern == "Slash" then
			local all = {"slash","fire_slash","thunder_slash"} 
			local items = {}
			for _,item in ipairs(all) do
				local mark = string.format("nyarz_luanzheng_guhuo_remove_%s_lun", item)
				if player:getMark(mark) == 0 then
					table.insert(items, item)
				end
			end
			pattern = room:askForChoice(player, "nyarz_luanzheng_Slash", table.concat(items, "+"))
		end
		if pattern == "Jink" then pattern = "jink" end
		if pattern == "peach+analeptic" then 
			local all = {"peach","analeptic"} 
			local items = {}
			for _,item in ipairs(all) do
				local mark = string.format("nyarz_luanzheng_guhuo_remove_%s_lun", item)
				if player:getMark(mark) == 0 then
					table.insert(items, item)
				end
			end
			pattern = room:askForChoice(player, "nyarz_luanzheng_saveself", table.concat(items, "+"))
		end

		local card = sgs.Sanguosha:cloneCard(pattern, sgs.Card_SuitToBeDecided, -1)
		card:setSkillName(self:objectName())

		local mark = string.format("nyarz_luanzheng_guhuo_remove_%s_lun", pattern)
		room:setPlayerMark(player, mark, 1)

		local put = room:askForExchange(player, "nyarz_luanzheng_put", 1, 1, true, "@nyarz_luanzheng-put", true)
		if put then
			local log = sgs.LogMessage()
			log.type = "$nyarz_luanzheng_put"
			log.from = player
			log.arg = self:objectName()
			log.card_str = table.concat(sgs.QList2Table(put:getSubcards()), "+")
			room:sendLog(log)
			--room:broadcastSkillInvoke(self:objectName())

			local reason = sgs.CardMoveReason(sgs.CardMoveReason_S_REASON_PUT, player:objectName(), self:objectName(), "")
			local move = sgs.CardsMoveStruct(put:getSubcards(), nil, sgs.Player_DrawPile, reason)
			room:moveCardsAtomic(move, true)
			--room:getThread():delay()
		else
			room:setCardFlag(card, "nyarz_luanzheng")
		end

		return card
	end
}

nyarz_luanzheng_buff = sgs.CreateTriggerSkill{
	name = "#nyarz_luanzheng_buff",
	events = {sgs.CardFinished, sgs.EventAcquireSkill, sgs.GameStart},
	--view_as_skill = nyarz_luanzhengVS,
	frequency = sgs.Skill_NotFrequent,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		if event == sgs.EventAcquireSkill or event == sgs.GameStart then
			if event == sgs.EventAcquireSkill then
				if data:toString() ~= "nyarz_luanzheng" then return false end
			end
			--local tag = room:getTag("nyarz_luanzheng_cards")
			--if tag then return false end
			local items = {}
			for _,id in sgs.qlist(sgs.Sanguosha:getRandomCards()) do
				local card = sgs.Sanguosha:getCard(id)
				if card:isKindOf("BasicCard") or card:isNDTrick() then
					if (not table.contains(items, card:objectName())) then
						table.insert(items, card:objectName())
					end
				end
			end
			room:setTag("nyarz_luanzheng_cards", sgs.QVariant(table.concat(items, "+")))
			return false
		end

		if player:getMark("nyarz_luanzheng_failed-Clear") > 0 then return false end
		local use = data:toCardUse()
		if use.card and use.card:hasFlag("nyarz_luanzheng") then
			local target = room:askForPlayerChosen(player, room:getOtherPlayers(player), "nyarz_luanzheng", "@nyarz_luanzheng", false, true)
			room:setTag("nyarz_luanzheng", data)
			local card = room:askForExchange(target, "nyarz_luanzheng", 1, 1, true, "@nyarz_luanzheng-give:"..player:getGeneralName(), true)
			if card then
				room:obtainCard(player, card, false)
			else
				room:setPlayerMark(player, "nyarz_luanzheng_failed-Clear", 1)
			end
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName()) and target:isAlive()
	end,
}

nyarz_quanqing = sgs.CreateTriggerSkill{
	name = "nyarz_quanqing",
	events = {sgs.CardsMoveOneTime, sgs.CardUsed, sgs.CardResponded},
	frequency = sgs.Skill_Compulsory,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		if event == sgs.CardsMoveOneTime then
			local move = data:toMoveOneTime()
			if move.from and move.from:objectName() ~= player:objectName()
			and move.to and move.to:objectName() == player:objectName()
			and (move.from_places:contains(sgs.Player_PlaceHand)
			or move.from_places:contains(sgs.Player_PlaceEquip))
			and move.to_place == sgs.Player_PlaceHand then
				if move.from:isDead() then return false end
				local target = room:findPlayerByObjectName(move.from:objectName())
				local _player = sgs.SPlayerList()
				_player:append(player)
				room:setPlayerMark(target, "&nyarz_quanqing_can+#"..player:objectName().."-Clear", 1, _player)
			end
			if move.from and move.from:objectName() == player:objectName()
			and (bit32.band(move.reason.m_reason, sgs.CardMoveReason_S_MASK_BASIC_REASON) ~= sgs.CardMoveReason_S_REASON_USE)
			and (move.from_places:contains(sgs.Player_PlaceHand)
			or move.from_places:contains(sgs.Player_PlaceEquip)) then
				local targets = room:askForPlayersChosen(player, room:getOtherPlayers(player), self:objectName(), 0, 99, "@nyarz_quanqing", true, true)
				if (not targets:isEmpty()) then
					room:broadcastSkillInvoke(self:objectName())
					for _,to in sgs.qlist(targets) do
						if to:isDead() then continue end
						to:drawCards(1, self:objectName())
					end
					for _,to in sgs.qlist(targets) do
						if to:isDead() then continue end
						room:setPlayerMark(to, "&nyarz_quanqing_bad+#"..player:objectName().."-Clear", 1)
					end
				end
			end
		end
		if event == sgs.CardResponded then
			local response = data:toCardResponse()
			if response.m_isUse then
				if response.m_card and (not response.m_card:isKindOf("SkillCard")) then
					local can = sgs.SPlayerList()
					local tos = sgs.SPlayerList()
					for _,p in sgs.qlist(room:getOtherPlayers(player)) do
						if p:getMark("&nyarz_quanqing_can+#"..player:objectName().."-Clear") > 0 then
							room:setPlayerMark(p, "&nyarz_quanqing_can+#"..player:objectName().."-Clear", 0)
							can:append(p)
						else
							tos:append(p)
						end
					end
					if can:isEmpty() then return false end
					local log = sgs.LogMessage()
					log.type = "$nyarz_quanqing_response"
					log.from = player
					log.to = tos
					log.arg = self:objectName()
					log.card_str = response.m_card:toString()
					room:sendLog(log)
					room:broadcastSkillInvoke(self:objectName())
				end
			end
		end
		if event == sgs.CardUsed then
			local use = data:toCardUse()
			if (not use.card) or use.card:isKindOf("SkillCard") then return false end
			local can = sgs.SPlayerList()
			local tos = sgs.SPlayerList()
			local use = data:toCardUse()
			local no_respond_list = use.no_respond_list
			for _,p in sgs.qlist(room:getOtherPlayers(player)) do
				if p:getMark("&nyarz_quanqing_can+#"..player:objectName().."-Clear") > 0 then
					room:setPlayerMark(p, "&nyarz_quanqing_can+#"..player:objectName().."-Clear", 0)
					can:append(p)
				else
					table.insert(no_respond_list, p:objectName())
					tos:append(p)
				end
			end
			if (can:isEmpty() or tos:isEmpty()) then return false end
			local log = sgs.LogMessage()
			log.type = "$nyarz_quanqing_response"
			log.from = player
			log.to = tos
			log.arg = self:objectName()
			log.card_str = use.card:toString()
			room:sendLog(log)
			room:broadcastSkillInvoke(self:objectName())

			use.no_respond_list = no_respond_list
			data:setValue(use)
		end

	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName())
		and target:isAlive()
	end,
}

nyarz_quanqing_buff = sgs.CreateTriggerSkill{
	name = "#nyarz_quanqing_buff",
	--events = {sgs.CardUsed,sgs.CardResponded, sgs.JinkEffect, sgs.NullificationEffect, sgs.CardEffected, sgs.SlashEffected},
	events = {sgs.CardUsed,sgs.CardResponded, sgs.CardEffected},
	frequency = sgs.Skill_Compulsory,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		--[[if (event == sgs.JinkEffect) then
			if player:hasFlag("nyarz_quanqing") then
				room:setPlayerFlag(player, "-nyarz_quanqing")
				return true
			end
		elseif event == sgs.NullificationEffect then
			if player:hasFlag("nyarz_quanqing") then
				room:setPlayerFlag(player, "-nyarz_quanqing")
				return true
			end
		elseif event == sgs.CardEffected then  
			local effect = data:toCardEffect()
			if effect.card:hasFlag("nyarz_quanqing") then
				return true
			end
		elseif event == sgs.SlashEffected then
			local effect = data:toSlashEffect()
			if effect.slash:hasFlag("nyarz_quanqing") then
				return true
			end]]
		if event == sgs.CardEffected then
			local effect = data:toCardEffect()
			if effect.card:hasFlag("nyarz_quanqing") then
				return true
			end
		else
			local card
			if event == sgs.CardUsed then
				card = data:toCardUse().card
			else
				local response = data:toCardResponse()
				if response.m_isUse then
					card = response.m_card
				end
			end
			if (not card) or card:isKindOf("SkillCard") then return false end
			local invalid = false
			for _,other in sgs.qlist(room:getOtherPlayers(player, true)) do
				if player:getMark("&nyarz_quanqing_bad+#"..other:objectName().."-Clear") > 0 then
					room:setPlayerMark(player, "&nyarz_quanqing_bad+#"..other:objectName().."-Clear", 0)
					if card:isKindOf("EquipCard") then continue end
					invalid = true

					local log = sgs.LogMessage()
					log.type = "$nyarz_quanqing_invalid"
					log.from = other
					log.to:append(player)
					log.arg = "nyarz_quanqing"
					log.card_str = card:toString()
					room:sendLog(log)
					if other:isAlive() then other:drawCards(1, "nyarz_quanqing", false) end
				end
			end
			if invalid then
				if (card:isKindOf("Jink") or card:isKindOf("Nullification")) then
					--room:setPlayerFlag(player, "nyarz_quanqing")
					if event == sgs.CardUsed then
						local use = data:toCardUse()
						local nullified_list = use.nullified_list
						table.insert(nullified_list, "_ALL_TARGETS")
						use.nullified_list = nullified_list
						data:setValue(use)
					end
				else
					room:setCardFlag(card, "nyarz_quanqing")
				end
			end
		end
	end,
	can_trigger = function(self, target)
		return target and target:isAlive()
	end,
}

nyarz_zhangrang:addSkill(nyarz_luanzheng)
nyarz_zhangrang:addSkill(nyarz_luanzheng_buff)
nyarz_zhangrang:addSkill(nyarz_quanqing)
nyarz_zhangrang:addSkill(nyarz_quanqing_buff)
extension:insertRelatedSkills("nyarz_luanzheng", "#nyarz_luanzheng_buff")
extension:insertRelatedSkills("nyarz_quanqing", "#nyarz_quanqing_buff")

sgs.LoadTranslationTable{
	["nyarz_zhangrang"] = "群阴·张让",
	["&nyarz_zhangrang"] = "张让",
	["#nyarz_zhangrang"] = "窃政聚敛",
	["designer:nyarz_zhangrang"] = "Nyarz",

	["nyarz_luanzheng"] = "乱政",
	[":nyarz_luanzheng"] = "当你需要使用本轮未以此法使用过的基本牌或普通锦囊牌时，你可以视为使用之。你可以先将一张牌置于牌堆顶，否则此牌结算后，你令一名其他角色选择交给你一张牌或令你此技能失效直到回合结束。",
	["@nyarz_luanzheng-put"] = "请将一张牌置于牌堆顶<br/>或取消并于此牌结算后令其他角色选择是否交给你牌",
	["@nyarz_luanzheng-give"] = "请交给 %src 一张牌<br/>或取消并令 %src “乱政”失效直到当前回合结束",
	["@nyarz_luanzheng"] = "请选择交给你牌的角色",
	["nyarz_luanzheng_saveself"] = "乱政",
	["nyarz_luanzheng_Slash"] = "乱政",
	["$nyarz_luanzheng_put"] = "%from 发动 %arg 将 %card 置于牌堆顶",
	["nyarz_quanqing"] = "权倾",
	[":nyarz_quanqing"] = "锁定技，当你获得其他角色的牌后，你本回合使用的下一张牌仅能被你和该角色响应。你不因使用而失去牌后，可令任意名其他角色摸一张牌，这些角色本回合使用下一张牌时，若为非装备牌则无效并令你从牌堆底摸一张牌。",
	["@nyarz_quanqing"] = "你可令任意名其他角色摸一张牌",
	["$nyarz_quanqing_invalid"] = "%to 使用的 %card 被 %from 的 “%arg” 无效",
	["$nyarz_quanqing_response"] = "%from 使用的 %card 因 %arg 不能被 %to 响应",
	["nyarz_quanqing_can"] = "权倾可响应",
	["nyarz_quanqing_bad"] = "权倾无效",

	["$nyarz_luanzheng1"] = "此鹿为马，戏殿上朱紫成沐冠之猢。",
	["$nyarz_luanzheng2"] = "以利障目，乱满朝文武做蛇鼠一窝。",
	["$nyarz_quanqing1"] = "交通货赂，威形喧赫。",
	["$nyarz_quanqing2"] = "蒙帝宠幸，无所惮畏。",
	["~nyarz_zhangrang"] = "故中常侍所为，于吾何干？",
}