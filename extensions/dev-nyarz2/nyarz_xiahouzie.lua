-- 夏侯紫萼
nyarz_xiahouzie = sgs.General(extension, "nyarz_xiahouzie", "qun", 4, false, false, false, 3)

nyarz_duoren = sgs.CreateTriggerSkill{
	name = "nyarz_duoren",
	events = {sgs.EnterDying},
	frequency = sgs.Skill_NotFrequent,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		local dying = data:toDying()
		if dying.damage
		and dying.damage.from 
		and dying.damage.from:hasSkill(self:objectName())
		and dying.damage.from:objectName() ~= dying.who:objectName()  then
			local source = dying.damage.from
			local target = dying.who
			local can = false
			for _, skill in sgs.qlist(target:getVisibleSkillList()) do
				if not (source:hasSkill(skill) or skill:isAttachedLordSkill()) then
					can = true
					break
				end
			end

			local prompt = string.format("get:%s:", target:getGeneralName())
			if can and room:askForSkillInvoke(source, self:objectName(), sgs.QVariant(prompt)) then
				room:broadcastSkillInvoke(self:objectName())

				local oldskills = source:getTag("nyarz_duoren_skills"):toString():split("+")
				if oldskills then
					for _,skill in ipairs(oldskills) do
						if source:hasSkill(skill) then
							room:detachSkillFromPlayer(source, skill)
						end
					end
				end

				local skills = {}
				local general = room:askForGeneral(source, target:getGeneralName().."+"..target:getGeneral2Name())
				for _, skill in sgs.qlist(sgs.Sanguosha:getGeneral(general):getVisibleSkillList()) do
					if not (source:hasSkill(skill) or skill:isAttachedLordSkill()) then
						room:acquireSkill(source, skill)
						table.insert(skills, skill:objectName())
					end
				end

				local oldtarget = source:property("nyarz_duoren_target"):toString()
				if oldtarget then room:setPlayerMark(source, "&nyarz_duoren+:+"..oldtarget, 0) end
				room:setPlayerMark(source, "&nyarz_duoren+:+"..target:getGeneralName(), 1)

				source:setTag("nyarz_duoren_skills", sgs.QVariant(table.concat(skills, "+")))
				room:setPlayerProperty(source, "nyarz_duoren_target", sgs.QVariant(target:getGeneralName()))
			end
		end
	end,
	can_trigger = function(self, target)
		return target 
	end,
}

nyarz_xuechang = sgs.CreateZeroCardViewAsSkill{
	name = "nyarz_xuechang",
	view_as = function(self)
		return nyarz_xuechangCard:clone()
	end,
	enabled_at_play = function(self, player)
		return player:getMark("nyarz_xuechangfailed-PlayClear") == 0
	end
}

nyarz_xuechangCard = sgs.CreateSkillCard{
	name = "nyarz_xuechang",
	filter = function(self, targets, to_select, player)
		return #targets == 0
		and player:canPindian(to_select)
		and to_select:getMark("nyarz_xuechangfrom"..player:objectName().."-PlayClear") == 0
	end,
	on_effect = function(self, effect)
		local room = effect.from:getRoom()
		local success = effect.from:pindian(effect.to, "nyarz_xuechang", nil)
		room:setPlayerMark(effect.to, "nyarz_xuechangfrom"..effect.from:objectName().."-PlayClear", 1)
		if success then
			if effect.to:isNude() then
				local log = sgs.LogMessage()
				log.type = "$nyarz_xuechangnotcard"
				log.arg = effect.to:getGeneralName()
				room:sendLog(log)
			else
				local card = room:askForCardChosen(effect.from, effect.to, "he", self:objectName())
				room:obtainCard(effect.from, card, false)
			end

			local slash = sgs.Sanguosha:cloneCard("slash", sgs.Card_SuitToBeDecided, -1)
			slash:setSkillName("_nyarz_xuechang")
			if room:isProhibited(effect.from, effect.to, slash) then
				slash:deleteLater()
				local log = sgs.LogMessage()
				log.type = "$nyarz_xuechangnotslash"
				log.arg = effect.to:getGeneralName()
				room:sendLog(log)
			else
				room:setCardFlag(slash, "RemoveFromHistory")
				room:useCard(sgs.CardUseStruct(slash, effect.from, effect.to))
			end
		else
			room:setPlayerMark(effect.from, "nyarz_xuechangfailed-PlayClear", 1)
			room:addPlayerMark(effect.to, "&nyarz_xuechang", 1)
			room:addPlayerMark(effect.to, "nyarz_xuechangtarget"..effect.from:objectName(), 1)
		end
	end
}

nyarz_xuechang_damage = sgs.CreateTriggerSkill{
	name = "#nyarz_xuechang_damage",
	events = {sgs.DamageCaused},
	frequency = sgs.Skill_NotFrequent,
	on_trigger = function(self, event, player, data)
		local room = player:getRoom()
		local damage = data:toDamage()
		if damage.to:getMark("nyarz_xuechangtarget"..damage.from:objectName()) > 0 then
			local n = damage.to:getMark("nyarz_xuechangtarget"..damage.from:objectName())
			room:sendCompulsoryTriggerLog(damage.from, "nyarz_xuechang", true, true)
			room:sendLog(CreateDamageLog(damage, n, "nyarz_xuechang", true))
			room:removePlayerMark(damage.to, "&nyarz_xuechang", n)
			room:setPlayerMark(damage.to, "nyarz_xuechangtarget"..damage.from:objectName(), 0)
			damage.damage = damage.damage + n
			data:setValue(damage)
		end
	end,
	can_trigger = function(self, target)
		return target 
	end,
}

nyarz_xiahouzie:addSkill(nyarz_duoren)
nyarz_xiahouzie:addSkill(nyarz_xuechang)
nyarz_xiahouzie:addSkill(nyarz_xuechang_damage)
extension:insertRelatedSkills("nyarz_xuechang", "#nyarz_xuechang_damage")

sgs.LoadTranslationTable{
	["nyarz_xiahouzie"] = "群阴·夏侯紫萼",
	["&nyarz_xiahouzie"] = "夏侯紫萼",
	["#nyarz_xiahouzie"] = "孤草飘零",
	["designer:nyarz_xiahouzie"] = "Nyarz",

	["nyarz_duoren"] = "夺刃",
	[":nyarz_duoren"] = "在你令一名其他角色进入濒死状态后，你失去上次以此法获得的技能，然后获得该角色的一个武将的的所有技能。",
	["nyarz_duoren:get"] = "你可以发动“夺刃”获得%src的一个武将的全部技能",
	-- 双将模式
	["nyarz_xuechang"] = "血偿",
	[":nyarz_xuechang"] = "<font color=#008000><b>出牌阶段每名角色限一次，</b></font>你可以与一名其他角色拼点，若你赢，你获得其一张牌并且视为对其使用了一张【杀】，否则你对其造成的下次伤害+1，然后此技能于本阶段内失效。",
	["$nyarz_xuechangnotcard"] = "没有可以从 %arg 处获得的牌。",
	["$nyarz_xuechangnotslash"] = "不能对 %arg 使用【杀】。",

	["$nyarz_duoren1"] = "便以汝血，封汝之刃！",
	["$nyarz_duoren2"] = "血婆娑之剑，从不会沾无辜之血！",
	["$nyarz_xuechang1"] = "风尘难掩忠魂血，杀尽宦祸不得偿！",
	["$nyarz_xuechang2"] = "霜刃绚练，血舞婆娑。",
	["~nyarz_xiahouzie"] = "祖父，紫萼不能为您昭雪了……",
}
-- AI
--夺刃

sgs.ai_skill_invoke.nyarz_duoren = function(self, data)
    return self.player:getTag("nyarz_duoren_skills"):toString() == ""
end

--血偿

local nyarz_xuechang_skill = {}
nyarz_xuechang_skill.name = "nyarz_xuechang"
table.insert(sgs.ai_skills, nyarz_xuechang_skill)
nyarz_xuechang_skill.getTurnUseCard = function(self, inclusive)
    if not self.player:canPindian() then return end
    if self.player:getMark("nyarz_xuechangfailed-PlayClear") > 0 then return end
    if self.player:getHandcardNum() < 2 then return end
    if self.player:getHandcardNum() <= self.player:getMaxCards() - 1 then return end
	return sgs.Card_Parse("#nyarz_xuechang:.:")
end

sgs.ai_skill_use_func["#nyarz_xuechang"] = function(card, use, self)
    local target = nil
    self:sort(self.enemies, "defense")
	for _,p in ipairs(self.enemies) do
		if self.player:canPindian(p) and p:getMark("nyarz_xuechangfrom"..self.player:objectName().."-PlayClear") == 0 then
            target = p
            break
        end
	end
    if not target then return end
    if target then
		local card_str = "#nyarz_xuechang:.:->"..target:objectName()
		local acard = sgs.Card_Parse(card_str)
		assert(acard)
		use.card = acard
		if use.to then
			use.to:append(target)
		end
	end
end

sgs.ai_use_priority.nyarz_xuechang = sgs.ai_use_priority.Slash + 0.1