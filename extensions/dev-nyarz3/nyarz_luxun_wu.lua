nyarz_luxun_wu = sgs.General(extension, "nyarz_luxun_wu", "wu", 3, true, false, false)

nyarz_xiongmu_wu = sgs.CreateTriggerSkill{
	name = "nyarz_xiongmu_wu",
	events = {sgs.DamageInflicted,sgs.StartJudge},
	frequency = sgs.Skill_Compulsory,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		if event == sgs.DamageInflicted then
			local damage = data:toDamage()
			if player:getHandcardNum() > player:getMaxHp() then return false end
			room:sendCompulsoryTriggerLog(player, self:objectName(), true, true)
			local count = 0
			if damage.to:objectName() == player:objectName() then
				for _,id in sgs.qlist(room:getDrawPile()) do
					local card = sgs.Sanguosha:getCard(id)
					if card:getNumber() == 8 then
						count = count + 1
						if count == 1 then
							room:obtainCard(player, card, false)
							local log = CreateDamageLog(damage, damage.damage, self:objectName(), false)
							room:sendLog(log)
						end
					end
				end
			end
			local log = sgs.LogMessage()
			log.type = "$nyarz_xiongmu_wu_last"
			log.arg = math.max(1,count - 1)
			room:sendLog(log, player)
			if count > 0 then return true end
		end

		if event == sgs.StartJudge then
			local judge = data:toJudge()
			if judge.who:objectName() ~= player:objectName() then return false end
			local needmatch 
			if judge.good then needmatch = true
			else needmatch = false end
			local find = false
			local n = 0
			for _,id in sgs.qlist(room:getDrawPile()) do
				local card = sgs.Sanguosha:getCard(id)
				if needmatch and (sgs.Sanguosha:matchExpPattern(judge.pattern, nil, card)) then
					find = true
					break
				elseif (not needmatch) and (not sgs.Sanguosha:matchExpPattern(judge.pattern, nil, card)) then
					find = true
					break
				end
				n = n + 1;
			end
			if find then
				local tem1 = room:getNCards(n, false)
				local tem2 = room:getNCards(1, false)
				room:returnToTopDrawPile(tem1)
				room:returnToTopDrawPile(tem2)
			end
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName())
	end,
}

nyarz_zhangcai_wu = sgs.CreateTriggerSkill{
	name = "nyarz_zhangcai_wu",
	events = {sgs.CardUsed,sgs.CardResponded,sgs.CardFinished,sgs.EventAcquireSkill,sgs.EventLoseSkill,sgs.GameStart},
	frequency = sgs.Skill_NotFrequent,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		if event == sgs.CardFinished then
			if player:isDead() then return false end
			if player:getMark("nyarz_zhangcai_wu-Clear") > 0 then return false end
			local use = data:toCardUse()
			if use.card:isKindOf("SkillCard") then return false end
			if use.from:objectName() == player:objectName()
			and use.card:getNumber() > 0 then
				local num = 0
				local shuffle = sgs.IntList()
				for _,id in sgs.qlist(room:getDiscardPile()) do
					local card = sgs.Sanguosha:getCard(id)
					if card:getNumber() == use.card:getNumber() then
						num = num + 1
						shuffle:append(id)
					end
				end

				local prompt = string.format("shuffle:%s::%s:", use.card:getNumber(), num)
				if room:askForSkillInvoke(player, self:objectName(), sgs.QVariant(prompt)) then
					room:broadcastSkillInvoke(self:objectName())
					room:setPlayerMark(player, "nyarz_zhangcai_wu-Clear", 1)
					room:addPlayerMark(player, "nyarz_zhangcai_wu_num"..use.card:getNumber(), 1)
					if num > 0 then
						local log = sgs.LogMessage()
						log.type = "$ShuffleCard"
						log.from = player
						log.card_str = table.concat(sgs.QList2Table(shuffle), "+")
						room:sendLog(log)

						room:shuffleIntoDrawPile(player, shuffle, self:objectName(), true)
						player:drawCards(num, self:objectName())
					end
				end
			end
		end
		if event == sgs.CardUsed or event == sgs.CardResponded then
			if player:isDead() then return false end
			local card
			if event == sgs.CardUsed then
				card = data:toCardUse().card
			else
				card = data:toCardResponse().m_card
			end
			if (not card) or card:isKindOf("SkillCard") then return false end
			local draw = player:getMark("&nyarz_ruxian_wu") + player:getMark("nyarz_zhangcai_wu_num"..card:getNumber())
			if draw <= 0 then return false end
			local prompt = string.format("draw:%s:", draw)
			if room:askForSkillInvoke(player, self:objectName(), sgs.QVariant(prompt)) then
				room:broadcastSkillInvoke(self:objectName())
				player:drawCards(draw, self:objectName())
			end
		end
		if event == sgs.GameStart then
			room:attachSkillToPlayer(player, "nyarz_zhangcai_wu_show")
		end
		if event == sgs.EventAcquireSkill then
			if data:toString() ~= self:objectName() then return false end
			room:attachSkillToPlayer(player, "nyarz_zhangcai_wu_show")
		end
		if event == sgs.EventLoseSkill then
			if data:toString() ~= self:objectName() then return false end
			room:detachSkillFromPlayer(player, "nyarz_zhangcai_wu_show", false, false, false)
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName())
	end,
}

nyarz_ruxian_wu = sgs.CreateZeroCardViewAsSkill
{
	name = "nyarz_ruxian_wu",
	frequency = sgs.Skill_Limited,
	limit_mark = "@nyarz_ruxian_wu_mark",
	view_as = function(self)
		return nyarz_ruxian_wuCard:clone()
	end,
	enabled_at_play = function(self, player)
		return player:getMark("@nyarz_ruxian_wu_mark") > 0
	end
}

nyarz_ruxian_wuCard = sgs.CreateSkillCard
{
	name = "nyarz_ruxian_wu",
	target_fixed = true,
	on_use = function(self, room, source, targets)
		room:setPlayerMark(source, "@nyarz_ruxian_wu_mark", 0)
		room:setPlayerMark(source, "&nyarz_ruxian_wu", 1)
		room:setPlayerMark(source, "nyarz_ruxian_wu_discard-Clear", 1)
	end
}

nyarz_ruxian_wu_buff = sgs.CreateTriggerSkill{
	name = "#nyarz_ruxian_wu_buff",
	events = {sgs.CardsMoveOneTime,sgs.EventPhaseChanging,sgs.EventPhaseEnd},
	frequency = sgs.Skill_NotFrequent,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		if event == sgs.EventPhaseChanging then
			local change = data:toPhaseChange()
			if change.from == sgs.Player_NotActive then
				room:setPlayerMark(player, "&nyarz_ruxian_wu", 0)
			end
			if change.to == sgs.Player_Discard then
				for _,card in sgs.qlist(player:getHandcards()) do
					if card:hasFlag("nyarz_ruxian_wu") then
						room:ignoreCards(player, card)
					end
				end
			end
		end

		if event == sgs.CardsMoveOneTime then
			if player:getMark("nyarz_ruxian_wu_discard-Clear") == 0
			or player:getPhase() ~= sgs.Player_Discard then return false end
			local move = data:toMoveOneTime()
			if move.from and move.from:objectName() == player:objectName()
			and (bit32.band(move.reason.m_reason, sgs.CardMoveReason_S_MASK_BASIC_REASON) == sgs.CardMoveReason_S_REASON_DISCARD)
			and (move.from_places:contains(sgs.Player_PlaceHand) or move.from_places:contains(sgs.Player_PlaceEquip)) then
				room:addPlayerMark(player, "nyarz_ruxian_wu_get-Clear", move.card_ids:length())
			end
		end

		if event == sgs.EventPhaseEnd then
			if player:isDead() then return false end
			if player:getPhase() ~= sgs.Player_Discard
			or player:getMark("nyarz_ruxian_wu_discard-Clear") == 0
			or player:getMark("nyarz_ruxian_wu_get-Clear") == 0 then return false end
			local n = player:getMark("nyarz_ruxian_wu_get-Clear")
			room:setPlayerMark(player, "nyarz_ruxian_wu_get-Clear", 0)

			local nums = {}
			for _,card in sgs.qlist(player:getHandcards()) do
				if (not table.contains(nums, card:getNumber())) then
					table.insert(nums, card:getNumber())
				end
			end

			local get = sgs.Sanguosha:cloneCard("jink", sgs.Card_SuitToBeDecided, -1)
			for _,id in sgs.qlist(room:getDrawPile()) do
				local card = sgs.Sanguosha:getCard(id)
				if (not table.contains(nums, card:getNumber())) then
					table.insert(nums, card:getNumber())
					get:addSubcard(card)
					n = n - 1
				end
				if n <= 0 then break end
			end
			if get:getSubcards():isEmpty() then
				get:deleteLater()
				return false 
			end
			room:sendCompulsoryTriggerLog(player, "nyarz_ruxian_wu", true, true)
			room:obtainCard(player, get, false)
			for _,id in sgs.qlist(get:getSubcards()) do
				local owner = room:getCardOwner(id)
				if owner and owner:objectName() == player:objectName() then
					room:setCardFlag(sgs.Sanguosha:getCard(id), "nyarz_ruxian_wu")
					room:setCardTip(id, "nyarz_ruxian_wu")
				end
			end
			get:deleteLater()
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName())
	end,
}

nyarz_zhangcai_wu_show = sgs.CreateZeroCardViewAsSkill{
	name = "nyarz_zhangcai_wu_show&",
	view_as = function(self)
		return nyarz_zhangcai_wu_showCard:clone()
	end,
	enabled_at_play = function(self, player)
		return player:hasSkill("nyarz_zhangcai_wu")
	end
}

nyarz_zhangcai_wu_showCard = sgs.CreateSkillCard{
	name = "nyarz_zhangcai_wu_show",
	target_fixed = true,
	about_to_use = function(self,room,use)
		local source = use.from
		local choices = {}
		for i = 1, 13, 1 do
			local num = string.format("show=%s=%s",i,source:getMark("nyarz_zhangcai_wu_num"..i))
			table.insert(choices, num)
		end
		local choice = room:askForChoice(source, "nyarz_zhangcai_wu", table.concat(choices, "+"))
	end,
	--[[on_use = function(self, room, source, targets)
		local choices = {}
		for i = 1, 13, 1 do
			local num = string.format("show=%s=%s",i,source:getMark("nyarz_zhangcai_wu_num"..i))
			table.insert(choices, num)
		end
		local choice = room:askForChoice(source, "nyarz_zhangcai_wu", table.concat(choices, "+"))
	end]]
}

nyarz_luxun_wu:addSkill(nyarz_xiongmu_wu)
nyarz_luxun_wu:addSkill(nyarz_zhangcai_wu)
--nyarz_luxun_wu:addSkill(nyarz_zhangcai_wu_show)
nyarz_luxun_wu:addSkill(nyarz_ruxian_wu)
nyarz_luxun_wu:addSkill(nyarz_ruxian_wu_buff)
--extension:insertRelatedSkills("nyarz_zhangcai_wu", "nyarz_zhangcai_wu_show&")
extension:insertRelatedSkills("nyarz_ruxian_wu", "#nyarz_ruxian_wu_buff")
if not sgs.Sanguosha:getSkill("nyarz_zhangcai_wu_show") then skills:append(nyarz_zhangcai_wu_show) end

sgs.LoadTranslationTable{
	["nyarz_luxun_wu"] = "群阴·武陆逊",
	["&nyarz_luxun_wu"] = "武陆逊",
	["#nyarz_luxun_wu"] = "释武怀儒",
	["designer:nyarz_luxun_wu"] = "Nyarz",

	["nyarz_xiongmu_wu"] = "雄幕",
	[":nyarz_xiongmu_wu"] = "锁定技，当你即将受到伤害时，若你的手牌数不大于体力上限，你从牌堆中获得一张点数为8的牌。若你以此法获得了牌，防止此伤害。",
	["$nyarz_xiongmu_wu_last"] = "牌堆中剩余点数为8的牌的数量为 %arg ",
	["nyarz_zhangcai_wu"] = "彰才",
	[":nyarz_zhangcai_wu"] = "每回合限一次，当你使用的牌结算后，你可以将弃牌堆中所有与此牌点数相同的牌洗入牌堆，然后摸等量的牌。\
	若如此做，本局游戏内你使用或打出与此牌点数相同的牌时可以摸X张牌。（X为该点数的牌被此技能洗入牌堆的次数）",
	["nyarz_zhangcai_wu:shuffle"] = "你可以发动“彰才”将弃牌堆中所有点数为%src的牌洗入牌堆并摸%arg张牌",
	["nyarz_zhangcai_wu:draw"] = "你可以发动“彰才”摸%src张牌",
	["nyarz_zhangcai_wu_show"] = "彰才",
	[":nyarz_zhangcai_wu_show"] = "出牌阶段，你可以查看每种点数的牌已发动“彰才”的次数",
	["nyarz_zhangcai_wu:show"] = "点数为 %src 的牌已发动过 %arg 次“彰才”",
	["nyarz_ruxian_wu"] = "儒贤",
	[":nyarz_ruxian_wu"] = "限定技，出牌阶段，你可以令“彰才”中X的基础值+1直到你的下个回合开始，然后本回合弃牌阶段结束时，你获得手牌中缺少的点数的牌各一张（总数至多为你的弃牌数），这些牌不计入你的手牌上限。",

	["$nyarz_xiongmu_wu1"] = "步步为营者，定无后顾之虞。",
	["$nyarz_xiongmu_wu2"] = "明公彀中藏龙卧虎，放之海内皆可称贤。",
	["$nyarz_zhangcai_wu1"] = "今提墨笔绘乾坤，湖海添色山永春。",
	["$nyarz_zhangcai_wu2"] = "手提玉剑斥千军，昔日锦鲤化金龙。",
	["$nyarz_ruxian_wu1"] = "儒道尚仁而有礼，贤者知名而独悟。",
	["$nyarz_ruxian_wu2"] = "儒门有言，仁为己任，此生不负孔孟之礼。",
	["~nyarz_luxun_wu"] = "此生清白，不为浊泥所染。",
}