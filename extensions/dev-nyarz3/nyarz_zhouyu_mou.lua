nyarz_zhouyu_mou = sgs.General(extension, "nyarz_zhouyu_mou", "wu", 4, true, false, false)

nyarz_ronghuo_mou = sgs.CreateTriggerSkill{
	name = "nyarz_ronghuo_mou",
	events = {sgs.CardUsed,sgs.CardResponded,sgs.DamageCaused},
	frequency = sgs.Skill_Compulsory,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		if event == sgs.CardUsed or event == sgs.CardResponded then
			local card
			if event == sgs.CardUsed then
				card = data:toCardUse().card
			else
				card = data:toCardResponse().m_card
			end
			if (not card) or (card:isKindOf("SkillCard")) then return false end
			if player:getMark("nyarz_ronghuo_mou-Clear") > 0 then return false end
			if card:isKindOf("Slash") then
				room:sendCompulsoryTriggerLog(player, self:objectName(), true, true)
				room:addPlayerMark(player, "nyarz_ronghuo_mou-Clear", 1)
				for _,id in sgs.qlist(room:getDrawPile()) do
					local card = sgs.Sanguosha:getCard(id)
					if card:objectName() == "fire_slash" then
						room:obtainCard(player, card, true)
						if room:getCardOwner(id):objectName() == player:objectName() then
							room:setCardFlag(card, "nyarz_ronghuo_mou")
							room:setCardFlag(card, "RemoveFromHistory")
							room:setCardTip(id, "nyarz_ronghuo_mou")
						end
						return false
					end
				end
				for _,id in sgs.qlist(room:getDiscardPile()) do
					local card = sgs.Sanguosha:getCard(id)
					if card:objectName() == "fire_slash" then
						room:obtainCard(player, card, true)
						if room:getCardOwner(id):objectName() == player:objectName() then
							room:setCardFlag(card, "nyarz_ronghuo_mou")
							room:setCardFlag(card, "RemoveFromHistory")
							room:setCardTip(id, "nyarz_ronghuo_mou")
						end
						return false
					end
				end
			end
		end

		if event == sgs.DamageCaused then
			local damage = data:toDamage()
			if damage.nature == sgs.DamageStruct_Fire and (not damage.chain) then
				room:broadcastSkillInvoke(self:objectName())
				local kingdoms = {}
				for _,p in sgs.qlist(room:getAlivePlayers()) do
					if not table.contains(kingdoms, p:getKingdom()) then
						table.insert(kingdoms, p:getKingdom())
					end
				end
				local n = #kingdoms 

				local log = CreateDamageLog(damage, n, self:objectName(), true)
				room:sendLog(log)

				damage.damage = n + damage.damage
				data:setValue(damage)
			end
		end            
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName())
	end,
}

nyarz_ronghuo_mou_buff = sgs.CreateTargetModSkill{
	name = "#nyarz_ronghuo_mou_buff",
	residue_func = function(self, from, card)
		if card:hasFlag("nyarz_ronghuo_mou") then return 1000 end
		return 0
	end,
}

nyarz_yingmou_mouVS = sgs.CreateViewAsSkill
{
	name = "nyarz_yingmou_mou",
	n = 99,
	expand_pile = "#nyarz_yingmou_mou",
	response_pattern = "@@nyarz_yingmou_mou",
	view_filter = function(self, selected, to_select)
		if not sgs.Self:hasFlag("nyarz_yingmou_mou") then return false end
		return to_select:isAvailable(sgs.Self) and #selected < 1
		and sgs.Self:getPile("#nyarz_yingmou_mou"):contains(to_select:getId())
	end,
	view_as = function(self, cards)
		if not sgs.Self:hasFlag("nyarz_yingmou_mou") then
			local card = sgs.Sanguosha:cloneCard("fire_attack", sgs.Card_SuitToBeDecided, -1)
			card:setSkillName("_nyarz_yingmou_mou")
			return card
		end
		if #cards == 1 then
			local card = nyarz_yingmou_mouCard:clone()
			card:addSubcard(cards[1])
			return card
		end
	end,
	enabled_at_play = function(self, player)
		return false
	end
}

nyarz_yingmou_mouCard =sgs.CreateSkillCard
{
	name = "nyarz_yingmou_mou",
	will_throw = false,
	filter = function(self, targets, to_select, player) 
		local card = self:getSubcards():first()
		card = sgs.Sanguosha:getCard(card)
		if card and card:targetFixed() then
			return false
		end

		local target = sgs.Self

		local qtargets = sgs.PlayerList()
		for _, p in ipairs(targets) do
			qtargets:append(p)
		end
		if card and card:targetFilter(qtargets, to_select, target) and not target:isProhibited(to_select, card, qtargets) then
			return true
		end
		return false 
	end,
	target_fixed = function(self)		
		local card = self:getSubcards():first()
		card = sgs.Sanguosha:getCard(card)
		if card and card:targetFixed() then
			return true
		end
		return false
	end,
	feasible = function(self, targets)	
		local card = self:getSubcards():first()
		card = sgs.Sanguosha:getCard(card)

		local target = sgs.Self

		local qtargets = sgs.PlayerList()
		for _,p in ipairs(targets) do
			qtargets:append(p)
		end
		if card and card:targetsFeasible(qtargets, target) then
			return true
		end
		return false
	end,
	about_to_use = function(self,room,use)
		room:broadcastSkillInvoke(self:objectName())
		local source = use.from
		local tos = {}
		for _,to in sgs.qlist(use.to) do
			table.insert(tos, to:objectName())
		end
		source:setTag("nyarz_yingmou_mou_to", sgs.QVariant(table.concat(tos, "+")))
	end,
}

nyarz_yingmou_mou = sgs.CreateTriggerSkill{
	name = "nyarz_yingmou_mou",
	events = {sgs.CardFinished,sgs.Death,sgs.CardUsed},
	frequency = sgs.Skill_NotFrequent,
	view_as_skill = nyarz_yingmou_mouVS,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		if event == sgs.Death then
			if player:isDead() then return false end
			local death = data:toDeath()
			if death.damage and death.damage.from
			and death.damage.from:objectName() == player:objectName() 
			and player:getMark("nyarz_yingmou_mou_update") == 0 then
				room:setPlayerMark(player, "nyarz_yingmou_mou_update", 1)
				room:setPlayerMark(player, "nyarz_yingmou_mou-Clear", 0)
			end
		end
		if event == sgs.CardUsed then
			local use = data:toCardUse()
			if use.card:getSkillName() == self:objectName() then
				local no_respond_list = use.no_respond_list
				table.insert(no_respond_list, "_ALL_TARGETS")
				use.no_respond_list = no_respond_list
				data:setValue(use)
			end
		end
		if event == sgs.CardFinished then
			if player:isDead() then return false end
			if player:getMark("nyarz_yingmou_mou-Clear") > 0 then return false end
			if player:getMark("nyarz_yingmou_mou_draw-Clear") > 0
			and player:getMark("nyarz_yingmou_mou_show-Clear") > 0 then return false end
			local choices = {}
			local cant = {}
			local use = data:toCardUse()

			if player:getMark("nyarz_yingmou_mou_draw-Clear") == 0 then
				local can = false
				for _,p in sgs.qlist(use.to) do
					if p:isAlive() then 
						can = true 
						break
					end
				end
				if can then table.insert(choices, "draw")
				else table.insert(cant, "draw") end
			else table.insert(cant, "draw") end

			if player:getMark("nyarz_yingmou_mou_show-Clear") == 0 then
				local can = false
				for _,p in sgs.qlist(room:getAlivePlayers()) do
					if p:isAlive() and (not p:isKongcheng()) and (not use.to:contains(p)) then 
						can = true 
						break
					end
				end
				if can then table.insert(choices, "show")
				else table.insert(cant, "show") end
			else table.insert(cant, "show") end
			
			if #choices == 0 then return false
			else table.insert(choices, "cancel") end

			if room:askForSkillInvoke(player, self:objectName(), data, false) then else return false end
			local choice = room:askForChoice(player, self:objectName(), table.concat(choices, "+"), data, table.concat(cant, "+"))
			if choice == "cancel" then return false end

			--[[local invoke_log = sgs.LogMessage()
			invoke_log.type = "#InvokeSkill"
			invoke_log.from = player
			invoke_log.arg = self:objectName()
			room:sendLog(invoke_log)
			room:broadcastSkillInvoke(self:objectName())]]--

			if choice == "draw" then
				local targets = sgs.SPlayerList()
				for _,target in sgs.qlist(use.to) do
					if target:isAlive() then targets:append(target) end
				end
				room:setPlayerFlag(player, "nyarz_yingmou_mou_draw")
				local target = room:askForPlayerChosen(player, targets, self:objectName(), "nyarz_yingmou_mou_draw_chosen", true, true)
				room:setPlayerFlag(player, "-nyarz_yingmou_mou_draw")
				if not target then return false end
				local log = sgs.LogMessage()
				log.type = "$nyarz_yingmou_mou_chosen"
				log.from = player
				log.arg = self:objectName()..":draw"
				room:sendLog(log)
				room:broadcastSkillInvoke(self:objectName())

				if player:getMark("nyarz_yingmou_mou_update") == 0 then room:setPlayerMark(player, "nyarz_yingmou_mou-Clear", 1) end
				room:setPlayerMark(player, "nyarz_yingmou_mou_draw-Clear", 1)
				if target:getHandcardNum() > player:getHandcardNum() then
					player:drawCards(target:getHandcardNum() - player:getHandcardNum(), self:objectName())
				end
				if target:isAlive() then
					room:askForUseCard(player, "@@nyarz_yingmou_mou", "@nyarz_yingmou_mou:fire_attack:")
				end
			end

			if choice == "show" then
				local targets = sgs.SPlayerList()
				for _,p in sgs.qlist(room:getAlivePlayers()) do
					if p:isAlive() and (not p:isKongcheng()) and (not use.to:contains(p)) then 
						targets:append(p)
					end
				end
				local target = room:askForPlayerChosen(player, targets, self:objectName(), "nyarz_yingmou_mou_show_chosen", true, true)
				if not target then return false end
				local log = sgs.LogMessage()
				log.type = "$nyarz_yingmou_mou_chosen"
				log.from = player
				log.arg = self:objectName()..":show"
				room:sendLog(log)
				room:broadcastSkillInvoke(self:objectName())

				if player:getMark("nyarz_yingmou_mou_update") == 0 then room:setPlayerMark(player, "nyarz_yingmou_mou-Clear", 1) end
				room:setPlayerMark(player, "nyarz_yingmou_mou_show-Clear", 1)

				local all = sgs.IntList()
				for _,card in sgs.qlist(target:getHandcards()) do
					if card:isDamageCard() then all:append(card:getId()) end
				end
				local decision
				if not all:isEmpty() then
					local decisions = string.format("discard=%s+use=%s+cancel",target:getGeneralName(),target:getGeneralName())
					room:showCard(target, all)

					local _data = sgs.QVariant()
					_data:setValue(target)
					decision = room:askForChoice(player, self:objectName(), decisions, _data)
				else
					local decisions = string.format("discard=%s+cancel",target:getGeneralName())

					local _data = sgs.QVariant()
					_data:setValue(target)
					decision = room:askForChoice(player, self:objectName(), decisions, _data, "use="..target:getGeneralName())
				end
				if decision == "cancel" then return false end
				if string.find(decision, "discard") and target:getHandcardNum() > player:getHandcardNum() then
					local n = target:getHandcardNum() - player:getHandcardNum()
					room:askForDiscard(target, self:objectName(), n, n, false, false)
				end
				if string.find(decision, "use") then
					while(true) do
						local card_ids = sgs.QVariant()
						card_ids:setValue(all)
						player:setTag("nyarz_yingmou_mou_card_ids", card_ids)
						
						room:setPlayerFlag(player, "nyarz_yingmou_mou")
						room:notifyMoveToPile(player, all, "nyarz_yingmou_mou", sgs.Player_PlaceHand, true)
						local use_card = room:askForUseCard(player, "@@nyarz_yingmou_mou", "@nyarz_yingmou_mou:nyarz_yingmou_mou_damagecard")
						room:notifyMoveToPile(player, all, "nyarz_yingmou_mou", sgs.Player_PlaceHand, false)
						room:setPlayerFlag(player, "-nyarz_yingmou_mou")
						if not use_card then return false end

						local real_card = sgs.Sanguosha:getCard(use_card:getSubcards():at(0))
						local to = sgs.SPlayerList()
						local tos = player:getTag("nyarz_yingmou_mou_to"):toString():split("+")
						for _,p in ipairs(tos) do
							local tt = room:findPlayerByObjectName(p)
							to:append(tt)
						end
						room:useCard(sgs.CardUseStruct(real_card, player, to))

						if player:isDead() or target:isDead() then return false end
						local new = sgs.IntList()
						for _,id in sgs.qlist(all) do
							if room:getCardOwner(id) and room:getCardOwner(id):objectName() == target:objectName() then
								new:append(id)
							end
						end
						all = new
						if all:isEmpty() then return false end
					end
				end
			end
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName())
	end,
}

nyarz_yingmou_mou_buff = sgs.CreateTargetModSkill{
	name = "#nyarz_yingmou_mou_buff",
	pattern = ".",
	residue_func = function(self, from, card)
		if from and from:hasFlag("nyarz_yingmou_mou") then return 1000 end
		return 0
	end,
}

nyarz_zhouyu_mou:addSkill(nyarz_ronghuo_mou)
nyarz_zhouyu_mou:addSkill(nyarz_ronghuo_mou_buff)
nyarz_zhouyu_mou:addSkill(nyarz_yingmou_mou)
nyarz_zhouyu_mou:addSkill(nyarz_yingmou_mouVS)
nyarz_zhouyu_mou:addSkill(nyarz_yingmou_mou_buff)
extension:insertRelatedSkills("nyarz_ronghuo_mou","#nyarz_ronghuo_mou_buff")
extension:insertRelatedSkills("nyarz_yingmou_mou","#nyarz_yingmou_mou_buff")

sgs.LoadTranslationTable{
	["nyarz_zhouyu_mou"] = "群阴·谋周瑜",
	["&nyarz_zhouyu_mou"] = "谋周瑜",
	["#nyarz_zhouyu_mou"] = "炽谋英隽",
	["designer:nyarz_zhouyu_mou"] = "Nyarz",

	["nyarz_ronghuo_mou"] = "融火",
	[":nyarz_ronghuo_mou"] = "锁定技，你造成的火焰伤害基数+X（X为存活势力数）。你每回合首次使用或打出【杀】时，获得一张不计入次数限制的【火杀】。",
	["nyarz_yingmou_mou"] = "英谋",
	["#nyarz_yingmou_mou"] = "英谋",
	[":nyarz_yingmou_mou"] = "每回合限一次，你使用的牌结算后，你可以执行一项：\
	①将手牌摸至与其中一名目标相同，然后视为使用了一张不能被抵消的【火攻】；\
	②展示一名不是此牌目标的角色手牌中的所有伤害类牌，然后可以使用之或令其将手牌弃至与你相同。\
	若你杀死过角色，改为每回合各限一次。",
	["$nyarz_yingmou_mou_chosen"] = "%from 选择了 %arg",
	["nyarz_yingmou_mou:draw"] = "将手牌摸至与其中一名目标相同，然后视为使用了一张不能被抵消的【火攻】",
	["nyarz_yingmou_mou:show"] = "展示一名不是此牌目标的角色手牌中的所有伤害类牌，然后可以使用之或令其将手牌弃至与你相同",
	["nyarz_yingmou_mou:discard"] = "令%src将手牌弃至与你相同",
	["nyarz_yingmou_mou:use"] = "使用%src手牌中的伤害类牌",
	["@nyarz_yingmou_mou"] = "请使用 %src",
	["nyarz_yingmou_mou_damagecard"] = "其中一张伤害类牌",
	["nyarz_yingmou_mou_draw_chosen"] = "请选择一名目标，将手牌摸至与其相同，然后视为使用了一张不能被抵消的【火攻】",
	["nyarz_yingmou_mou_show_chosen"] = "请选择一名目标，展示其手牌中的所有伤害类牌，然后可以使用之或令其将手牌弃至与你相同",

	["$nyarz_ronghuo_mou1"] = "火莲绽江矶，炎映三千弱水。",
	["$nyarz_ronghuo_mou2"] = "奇志吞樯橹，潮平百万寇贼。",
	["$nyarz_yingmou_mou1"] = "行计以险，纵略以奇，敌虽百万亦戏之如犬豕。",
	["$nyarz_yingmou_mou2"] = "若生铸剑为犁之心，须有纵钺止戈之力。",
	["~nyarz_zhouyu_mou"] = "人生之艰难，犹如不息之长河。",
}