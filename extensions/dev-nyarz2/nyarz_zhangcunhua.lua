-- 张春华
nyarz_zhangchunhua = sgs.General(extension, "nyarz_zhangchunhua", "wei", 3, false, false, false)

nyarz_jueqing = sgs.CreateTriggerSkill{
    name = "nyarz_jueqing",
    events = {sgs.Predamage,sgs.TargetConfirmed},
    frequency = sgs.Skill_NotFrequent,
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()
        
        if event == sgs.Predamage then
            room:sendCompulsoryTriggerLog(player, self:objectName())
            room:broadcastSkillInvoke(self:objectName())
            local damage = data:toDamage()
            room:loseHp(damage.to, damage.damage)
		    return true
        end

        if event == sgs.TargetConfirmed then
            local use = data:toCardUse()
            if not getTypeString(use.card) then return false end
            local n = 0
            local from = use.from
            local to = nil
            for _,p in sgs.qlist(use.to) do
                n = n + 1
                to = p
                if n > 1 then return false end
            end
            if from:objectName() == to:objectName() then return false end
            if (not from:hasSkill(self:objectName())) and (not to:hasSkill(self:objectName())) then return false end
            if to:isNude() or from:isNude() then return false end
            local ta = nil
            if player:objectName() == from:objectName() then
                ta = to
            else
                ta = from
            end
            local _data = sgs.QVariant()
            _data:setValue(ta)

            player:setTag("nyarz_jueqingta", _data)

            if not room:askForSkillInvoke(player, self:objectName(), _data) then return false end
            room:broadcastSkillInvoke(self:objectName())
            room:askForDiscard(player, self:objectName(), 1, 1, false, true)
            if ta:isNude() then return false end
            local dis = room:askForCardChosen(player, ta, "he", self:objectName())
            room:throwCard(dis, ta, player)
        end
    end,
    can_trigger = function(self, target)
        return target and target:hasSkill(self:objectName())
    end,
}

nyarz_shangshi = sgs.CreateTriggerSkill{
    name = "nyarz_shangshi",
    events = {sgs.CardsMoveOneTime, sgs.MaxHpChanged, sgs.HpChanged,sgs.EventAcquireSkill},
    frequency = sgs.Skill_Frequent,
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()
        if event == sgs.EventAcquireSkill then
            if data:toString() ~= self:objectName() then return false end
        end
        if not room:askForSkillInvoke(player, self:objectName()) then return false end
        room:broadcastSkillInvoke(self:objectName())
        local lost = player:getLostHp()
        lost = math.max(1,lost)
        local draw = lost - player:getHandcardNum()
        player:drawCards(draw)
    end,
    can_trigger = function(self, player)
        if (not player) or (not player:hasSkill(self:objectName())) then return false end
        local lost = player:getLostHp()
        lost = math.max(1,lost)
        if player:getHandcardNum() < lost then 
            return true
        else
            return false
        end
    end,
}

nyarz_zhangchunhua:addSkill(nyarz_jueqing)
nyarz_zhangchunhua:addSkill(nyarz_shangshi)

sgs.LoadTranslationTable{
    ["nyarz_zhangchunhua"] = "群阴·张春华",
    ["&nyarz_zhangchunhua"] = "张春华",
    ["#nyarz_zhangchunhua"] = "宣穆皇后",
    ["designer:nyarz_zhangchunhua"] = "Nyarz",

    ["nyarz_jueqing"] = "绝情",
    [":nyarz_jueqing"] = "你即将造成的伤害视为失去体力；当你使用牌指定其他角色为唯一目标/成为其他角色使用牌的唯一目标时，你可以弃置你与其各一张牌。",
    ["nyarz_shangshi"] = "伤逝",
    [":nyarz_shangshi"] = "当你的手牌数小于X时，你可以将手牌摸至X张（X为你已损失的体力值且最少为1）。",

    ["$nyarz_jueqing1"] = "无心爱良夜，雪满成白头。",
    ["$nyarz_jueqing2"] = "此生情断绝，勿念糟糠妾。",
    ["$nyarz_shangshi1"] = "人逐年华老，寒随雪意增。",
    ["$nyarz_shangshi2"] = "秋去带黄叶，冬来生白雪。",
    ["~nyarz_zhangchunhua"] = "此恨如残雪，此暖便化无...",
}
-- AI
--绝情

sgs.ai_skill_invoke.nyarz_jueqing = function(self, data)
    local player = self.player
    local target = player:getTag("nyarz_jueqingta"):toPlayer()
    if self:isEnemy(target) then 
        return true
    else
        return false 
    end
end