nyarz_zuoci = sgs.General(extension, "nyarz_zuoci", "qun", 3, true, false, false)

local function nyarz_huashen_get(player,num)
	local room = player:getRoom()
	local allnames = sgs.Sanguosha:getLimitedGeneralNames()
	local allplayers = room:getAlivePlayers()
	for _,p in sgs.qlist(allplayers) do
		local name = p:getGeneralName()
		allnames[name] = nil
	end

	local souls = player:getTag("nyarz_souls"):toString():split("+")
	if (not souls) or (#souls <= 0) then souls = {} end
	if (#souls > 0) then
		for _,soul in ipairs(souls) do
			allnames[soul] = nil
		end
	end

	for i=1, num, 1 do
		local index = math.random(1,#allnames)
		local selected = allnames[index]

		local log = sgs.LogMessage()
		log.type = "$nyarz_huashen_new"
		log.from = player
		log.arg = selected
		room:sendLog(log)

		table.insert(souls, selected)
		allnames[selected] = nil
	end
	room:setPlayerMark(player, "&nyarz_souls", #souls)
	player:setTag("nyarz_souls", sgs.QVariant(table.concat(souls, "+")))
end

nyarz_huashen = sgs.CreateTriggerSkill{
	name = "nyarz_huashen",
	events = {sgs.GameStart,sgs.Damaged,sgs.RoundStart},
	frequency = sgs.Skill_NotFrequent,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()

		if event == sgs.GameStart then
			if room:askForSkillInvoke(player, self:objectName(), sgs.QVariant("draw")) then
				room:broadcastSkillInvoke(self:objectName())
				nyarz_huashen_get(player,2)
			end
		end

		--[[if event == sgs.EventPhaseStart then
			if player:getPhase() ~= sgs.Player_Start then return false end
			if room:askForSkillInvoke(player, self:objectName(), sgs.QVariant("draw")) then
				room:broadcastSkillInvoke(self:objectName())
				nyarz_huashen_get(player,2)
			end
		end]]

		if event == sgs.Damaged then
			local damage = data:toDamage()
			for i = 1, damage.damage, 1 do
				if room:askForSkillInvoke(player, self:objectName(), sgs.QVariant("draw")) then
					room:broadcastSkillInvoke(self:objectName())
					nyarz_huashen_get(player,2)
				end
			end
		end

		if event == sgs.RoundStart then
			if room:askForSkillInvoke(player, self:objectName(), sgs.QVariant("draw")) then
				room:broadcastSkillInvoke(self:objectName())
				nyarz_huashen_get(player,2)
			end
			local souls = player:getTag("nyarz_souls"):toString():split("+")
			if (not souls) or (#souls <= 0) then return false end
			if room:askForSkillInvoke(player, self:objectName(), sgs.QVariant("change")) then
				room:broadcastSkillInvoke(self:objectName())
				
				local skill = {}
				local cant = {}
				local get = {}
				local max = math.min(2, #souls)
				for i = 1, max, 1 do
					local general = room:askForGeneral(player, table.concat(souls, "+"))
					local hero = sgs.Sanguosha:getGeneral(general)
					local skills = hero:getVisibleSkillList()
					for _,p in sgs.qlist(skills) do
						if (not player:hasSkill(p:objectName())) and (not table.contains(skill, p:objectName())) then
							table.insert(skill, p:objectName())
						elseif player:hasSkill(p:objectName()) then
							table.insert(cant, p:objectName())
						end
					end

					if i == 2 then table.insert(skill, "giveup") end
					local choice = room:askForChoice(player, self:objectName(), table.concat(skill, "+"), data, table.concat(cant,"+"))
					if i == 2 and choice == "giveup" then break end

					local log = sgs.LogMessage()
					log.type = "$nyarz_huashen_lose"
					log.from = player
					log.arg = general
					room:sendLog(log)

					room:getThread():trigger(sgs.EventForDiy, room, player, sgs.QVariant("losesouls+"..hero:getKingdom()))
					room:acquireSkill(player, choice)
					table.insert(get, choice)
					table.removeOne(skill, choice)
					table.removeOne(souls, general)
				end

				room:setPlayerMark(player, "&nyarz_souls", #souls)
				player:setTag("nyarz_souls", sgs.QVariant(table.concat(souls, "+")))
				player:setTag("nyarz_huashen", sgs.QVariant(table.concat(get, "+")))
			end
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName())
		and target:isAlive()
	end,
}

nyarz_huashen_buff = sgs.CreateTriggerSkill{
	name = "#nyarz_huashen_buff",
	events = {sgs.RoundEnd},
	frequency = sgs.Skill_NotFrequent,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		local skills = player:getTag("nyarz_huashen"):toString():split("+")
		if (not skills) or (#skills <= 0) then return false end
		player:removeTag("nyarz_huashen")

		room:sendCompulsoryTriggerLog(player, "nyarz_huashen", true)
		for _,skill in ipairs(skills) do
			if player:hasSkill(skill) then
				room:detachSkillFromPlayer(player, skill)
			end
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName())
	end,
}

nyarz_xinshengVS = sgs.CreateZeroCardViewAsSkill
{
	name = "nyarz_xinsheng",
	view_as = function(self)
		return nyarz_xinshengCard:clone()
	end,
	enabled_at_play = function(self, player)
		return (not player:hasUsed("#nyarz_xinsheng")) and player:getMark("&nyarz_souls") > 0
	end
}

nyarz_xinshengCard = sgs.CreateSkillCard
{
	name = "nyarz_xinsheng",
	target_fixed = true,
	will_throw = true,
	on_use = function(self, room, source, targets)
		local room = source:getRoom()
		local souls = source:getTag("nyarz_souls"):toString():split("+")
		local general = room:askForGeneral(source, table.concat(souls, "+"))
		local hero = sgs.Sanguosha:getGeneral(general)
		local num = math.ceil(hero:getMaxHp()/2)
		source:drawCards(num, self:objectName())

		local audio = "audio/death/"..general..".ogg"
		sgs.Sanguosha:playAudioEffect(audio)
		room:getThread():delay(500)

		local log = sgs.LogMessage()
		log.type = "$nyarz_huashen_lose"
		log.from = source
		log.arg = general
		room:sendLog(log)

		room:getThread():trigger(sgs.EventForDiy, room, source, sgs.QVariant("losesouls+"..hero:getKingdom()))
		table.removeOne(souls, general)
		room:setPlayerMark(source, "&nyarz_souls", #souls)
		source:setTag("nyarz_souls", sgs.QVariant(table.concat(souls, "+")))
	end
}

nyarz_xinsheng = sgs.CreateTriggerSkill{
	name = "nyarz_xinsheng",
	events = {sgs.Damage,sgs.EventForDiy},
	view_as_skill = nyarz_xinshengVS,
	frequency = sgs.Skill_NotFrequent,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		if event == sgs.Damage then
			local damage = data:toDamage()
			if damage.to:objectName() == player:objectName() then return false end
			local souls = player:getTag("nyarz_souls"):toString():split("+")
			if (not souls) or (#souls <= 0) then souls = {} end
			room:sendCompulsoryTriggerLog(player, self:objectName(), true, true)

			if table.contains(souls, damage.to:getGeneralName()) then 
				nyarz_huashen_get(player,1)
				return false
			end

			local log = sgs.LogMessage()
			log.type = "$nyarz_huashen_new"
			log.from = player
			log.arg = damage.to:getGeneralName()
			room:sendLog(log)

			table.insert(souls, damage.to:getGeneralName())
			player:setTag("nyarz_souls", sgs.QVariant(table.concat(souls, "+")))
			room:setPlayerMark(player, "&nyarz_souls", #souls)
		end
		if event == sgs.EventForDiy then
			local str = data:toString()
			if not string.find(str, "losesouls") then return false end
			local kingdom = str:split("+")[2]
			local targets = sgs.SPlayerList()
			for _,target in sgs.qlist(room:getAlivePlayers()) do
				if target:getKingdom() == kingdom and target:isWounded() then
					targets:append(target)
				end
			end
			if targets:isEmpty() then return false end
			local target = room:askForPlayerChosen(player, targets, self:objectName(), "@nyarz_xinsheng:"..kingdom, true, true)
			if target then
				room:broadcastSkillInvoke(self:objectName())
				room:recover(target, sgs.RecoverStruct(player, nil, 1))
			end
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName())
	end,
}

nyarz_zuoci:addSkill(nyarz_huashen)
nyarz_zuoci:addSkill(nyarz_huashen_buff)
nyarz_zuoci:addSkill(nyarz_xinsheng)
nyarz_zuoci:addSkill(nyarz_xinshengVS)
extension:insertRelatedSkills("nyarz_huashen", "#nyarz_huashen_buff")

sgs.LoadTranslationTable{
	["nyarz_zuoci"] = "群阴·左慈",
	["&nyarz_zuoci"] = "左慈",
	["#nyarz_zuoci"] = "道法显威",
	["designer:nyarz_zuoci"] = "Nyarz",

	["nyarz_huashen"] = "化身",
	[":nyarz_huashen"] = "每轮游戏开始时，你可以移去至多两张“魂”牌，然后从这些“魂”牌的技能中选择至多等量的技能于本轮中获得。\
	游戏开始时，或当你受到1点伤害后，或每轮游戏开始时，你可以获得两张未拥有的武将牌作为“魂”牌。",
	["nyarz_huashen:draw"] = "你可以获得两张未拥有的武将牌作为“魂”牌",
	["nyarz_huashen:change"] = "你可以移去至多两张“魂”牌，然后从这些“魂”牌的技能中选择至多等量的技能于本轮中获得",
	["nyarz_huashen:giveup"] = "放弃获得第二个技能，不失去第二张选择的“魂”牌",
	["$nyarz_huashen_new"] = "%from 将 %arg 加入了“魂”牌",
	["$nyarz_huashen_lose"] = "%from 移去了“魂”牌 %arg",
	["nyarz_xinsheng"] = "新生",
	[":nyarz_xinsheng"] = "出牌阶段限一次，你可以移去一张【魂】牌并摸X张牌。（X为此“魂”牌体力上限的一半向上取整）\
	当你对其他角色造成伤害后，若你没有其武将牌的“魂”牌，获得之，否则你获得一张随机“魂”牌。\
	当你移去“魂”后，可以令一名与“魂”势力相同的角色恢复1点体力。",
	["nyarz_souls"] = "魂",
	["@nyarz_xinsheng"] = "你可以令一名 %src 势力角色恢复1点体力",

	["$nyarz_huashen1"] = "俯观人间百态，化身游雾期间。",
	["$nyarz_huashen2"] = "贫道身化万方，型满亦得其意。",
	["$nyarz_xinsheng1"] = "生为死之初，死为生之始。",
	["$nyarz_xinsheng2"] = "木枯而发枝耳，身死乃见新生。",
	["~nyarz_zuoci"] = "仙迹难觅，道法难参。",
	["$nyarz_zuoci"] = "奸臣起乾坤失序，辅忠良重整阴阳。",
}