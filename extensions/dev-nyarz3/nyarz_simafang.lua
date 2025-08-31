
nyarz_simafang = sgs.General(extension, "nyarz_simafang", "wei", 4, true, true, false)

nyarz_suran = sgs.CreateTriggerSkill{
	name = "nyarz_suran",
	events = {sgs.RoundStart},
	frequency = sgs.Skill_NotFrequent,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		local targets = room:askForPlayersChosen(player, room:getAlivePlayers(), self:objectName(), 0, 6, "@nyarz_suran", true, true)
		if targets and targets:length() > 0 then 
			room:broadcastSkillInvoke(self:objectName())
			local lastphases = {"start", "judge", "draw", "play", "discard", "finish"}

			for _,p in sgs.qlist(targets) do
				room:setPlayerFlag(p, "nyarz_suran")
				local choices = {}
				for _,phase in ipairs(lastphases) do
					table.insert(choices, phase.."="..p:getGeneralName())
				end
				local choice = room:askForChoice(player, self:objectName(), table.concat(choices, "+"))
				for _,phase in ipairs(lastphases) do
					if string.find(choice, phase.."="..p:getGeneralName()) then
						local log = sgs.LogMessage()
						log.type = "$nyarz_suranskip"
						log.from = p
						log.arg = self:objectName()
						log.arg2 = phase
						room:sendLog(log)

						room:setPlayerMark(p, "&nyarz_suran+:+"..phase.."_lun", 1)
						table.removeOne(lastphases, phase)
					end
				end
				room:setPlayerFlag(p, "-nyarz_suran")
			end
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName())
	end,
}

nyarz_suranskip = sgs.CreateTriggerSkill{
	name = "#nyarz_suranskip",
	events = {sgs.EventPhaseChanging},
	frequency = sgs.Skill_NotFrequent,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		local change = data:toPhaseChange()
		local phase 
		if change.to == sgs.Player_Start and player:getMark("&nyarz_suran+:+start_lun") > 0 then
			phase = "start"
		elseif change.to == sgs.Player_Judge and player:getMark("&nyarz_suran+:+judge_lun") > 0 then
			phase = "judge"
		elseif change.to == sgs.Player_Draw and player:getMark("&nyarz_suran+:+draw_lun") > 0 then
			phase = "draw"
		elseif change.to == sgs.Player_Play and player:getMark("&nyarz_suran+:+play_lun") > 0 then
			phase = "play"
		elseif change.to == sgs.Player_Discard and player:getMark("&nyarz_suran+:+discard_lun") > 0 then
			phase = "discard"
		elseif change.to == sgs.Player_Finish and player:getMark("&nyarz_suran+:+finish_lun") > 0 then
			phase = "finish"
		else
			return false 
		end
		local log = sgs.LogMessage()
		log.type = "$nyarz_suranskip"
		log.from = player
		log.arg = "nyarz_suran"
		log.arg2 = phase
		room:sendLog(log)
		room:broadcastSkillInvoke("nyarz_suran")
		player:skip(change.to)
	end,
	can_trigger = function(self, target)
		return target 
	end,
}

nyarz_juwei = sgs.CreateTriggerSkill{
	name = "nyarz_juwei",
	events = {sgs.EventPhaseStart, sgs.Death},
	frequency = sgs.Skill_NotFrequent,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		if event == sgs.EventPhaseStart then
			if player:getPhase() ~= sgs.Player_Start then return false end
			local targets = sgs.SPlayerList()
			for _,p in sgs.qlist(room:getOtherPlayers(player)) do
				if p:getMark("nyarz_juweifrom"..player:objectName()) == 0 then
					targets:append(p)
				end
			end
			if targets:length() == 0 then return false end
			local target = room:askForPlayerChosen(player, targets, self:objectName(), "@nyarz_juwei", true, true)
			if not target then return false end
			room:broadcastSkillInvoke(self:objectName())
			room:setPlayerMark(target, "&baxiaowei", target:getMark("&baxiaowei")+1)
			room:setPlayerMark(target, "nyarz_juweifrom"..player:objectName(), 1)
			local log = sgs.LogMessage()
			log.type = "$nyarz_juweibegin"
			log.from = target
			room:sendLog(log)
		end
		if event == sgs.Death then
			if data:toDeath().who:objectName() ~= player:objectName() then return false end
			for _,p in sgs.qlist(room:getAlivePlayers()) do
				if p:getMark("nyarz_juweifrom"..player:objectName()) > 0 then
					room:setPlayerMark(p, "nyarz_juweifrom"..player:objectName(), 0)
					room:setPlayerMark(p, "&baxiaowei", p:getMark("&baxiaowei")-1)
				end
			end
		end
	end,
	can_trigger = function(self, target)
		return target and target:hasSkill(self:objectName())
	end,
}

nyarz_juweibuff = sgs.CreateTriggerSkill{
	name = "#nyarz_juweibuff",
	events = {sgs.Damage},
	frequency = sgs.Skill_NotFrequent,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		local n = data:toDamage().damage
		local targets = room:findPlayersBySkillName("nyarz_juwei")
		for i = 1, n, 1 do
			for _,p in sgs.qlist(targets) do
				if player:getMark("nyarz_juweifrom"..p:objectName()) > 0 and p:isAlive() then
					room:sendCompulsoryTriggerLog(p, "nyarz_juwei", true, true)
					room:getThread():delay(300)
					p:drawCards(1)
					player:drawCards(1)
				end
			end
		end

	end,
	can_trigger = function(self, target)
		return target and target:getMark("&baxiaowei") > 0
	end,
}

nyarz_juweilimit = sgs.CreateProhibitSkill{
	name = "#nyarz_juweilimit",
	is_prohibited = function(self, from, to, card)
		if from:getMark("nyarz_juweifrom"..to:objectName()) > 0 and to:hasSkill("nyarz_juwei") then
			return card:isKindOf("Slash") or card:isKindOf("TrickCard")
		end
		return false
	end,
}

nyarz_simafang:addSkill(nyarz_suran)
nyarz_simafang:addSkill(nyarz_suranskip)
nyarz_simafang:addSkill(nyarz_juwei)
nyarz_simafang:addSkill(nyarz_juweibuff)
nyarz_simafang:addSkill(nyarz_juweilimit)
extension:insertRelatedSkills("nyarz_suran", "#nyarz_suranskip")
extension:insertRelatedSkills("nyarz_juwei", "#nyarz_juweibuff")
extension:insertRelatedSkills("nyarz_juwei", "#nyarz_juweilimit")


sgs.LoadTranslationTable{
	["nyarz_simafang"] = "群阴·蚌司马防",
	["&nyarz_simafang"] = "司马防",
	["#nyarz_simafang"] = "蚌埠住了",
	["designer:nyarz_simafang"] = "Nyarz",

	["nyarz_suran"] = "肃然",
	[":nyarz_suran"] = "每轮游戏开始时，你选择至多6名角色，然后为这些角色依次选择一个互不相同的阶段，本轮游戏内其跳过对应阶段。",
	["@nyarz_suran"] = "你可以令至多6名角色于本轮内各跳过一个互不相同的阶段",
	["$nyarz_suranskip"] = "%from 因 %arg 的效果将跳过 %arg2 阶段。",
	["nyarz_suran:start"] = "令%src 跳过准备阶段",
	["nyarz_suran:judge"] = "令%src 跳过判定阶段",
	["nyarz_suran:draw"] = "令%src 跳过摸牌阶段",
	["nyarz_suran:play"] = "令%src 跳过出牌阶段",
	["nyarz_suran:discard"] = "令%src 跳过弃牌阶段",
	["nyarz_suran:finish"] = "令%src 跳过结束阶段",
	["nyarz_juwei"] = "举尉",
	[":nyarz_juwei"] = "准备阶段，你可以令一名其他角色成为“校尉”。\
	“校尉”使用【杀】和锦囊牌不能指定你为目标，造成1点伤害后与你各摸一张牌。",
	["@nyarz_juwei"] = "你可以举荐一名其他角色成为“校尉”",
	["$nyarz_juweibegin"] = "%from 现在是“校尉”了。",
	["baxiaowei"] = "校尉",
	["#nyarz_juweilimit"] = "举尉",

	["$nyarz_suran1"] = "肃然",
	["$nyarz_suran2"] = "肃然",
	["$nyarz_juwei1"] = "举尉",
	["$nyarz_juwei2"] = "举尉",
	["~nyarz_simafang"] = "群阴·蚌司马防",
}