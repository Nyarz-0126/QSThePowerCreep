-- 华歆
nyarz_huaxin = sgs.General(extension, "nyarz_huaxin", "wei", 3, true, false, false)

nyarz_xibin = sgs.CreateTriggerSkill{
    name = "nyarz_xibin",
    events = {sgs.TargetConfirmed},
    frequency = sgs.Skill_NotFrequent,
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()
        local use = data:toCardUse()
        local card = use.card
        if use.card:isKindOf("SkillCard") then return false end
        if use.to:length() ~= 1 then return false end
        if not use.card:isBlack() then return false end
        if not (use.card:isKindOf("Slash") or use.card:isNDTrick()) then return false end
        if use.from:objectName() == player:objectName() then return false end
        if use.from:getPhase() ~= sgs.Player_Play then return false end
        local n = use.from:getHandcardNum()
        local hp = use.from:getHp()
        local prompt = nil
        local dis = 0
        local draw = 0
        if n > hp then
            dis = n - hp
            prompt = string.format("dis:%s::%s:",use.from:getGeneralName(),dis)
        elseif n < math.min(hp,5) then
            draw = math.min(hp,5) - n
            prompt = string.format("draw:%s::%s:",use.from:getGeneralName(),draw)
        else
            prompt = string.format("not:%s:",use.from:getGeneralName())
        end

        local _data = sgs.QVariant()
        _data:setValue(use.from)
        player:setTag("nyarz_xibinta", _data) --ai

        if not room:askForSkillInvoke(player, self:objectName(), sgs.QVariant(prompt)) then return false end
        room:setPlayerMark(player, "nyarz_xibin-Clear", 1)
        room:broadcastSkillInvoke(self:objectName())
        if n > hp then
            room:askForDiscard(use.from, self:objectName(), dis, dis, false, false)
        end
        if n < hp then
            use.from:drawCards(draw)
        end

        room:setPlayerCardLimitation(use.from, "use,response", ".|.|.|.", true)
        local log = sgs.LogMessage()
        log.type = "$nyarz_xibin"
        log.arg = use.from:getGeneralName()
        room:sendLog(log)
    end,
    can_trigger = function(self, target)
        return target and target:hasSkill(self:objectName()) and target:getMark("nyarz_xibin-Clear") == 0
    end,
}

nyarz_wanggui = sgs.CreateTriggerSkill{
    name = "nyarz_wanggui",
    events = {sgs.Damage,sgs.Damaged},
    frequency = sgs.Skill_NotFrequent,
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()
        if event == sgs.Damage then
            local tas = sgs.SPlayerList()
            for _,p in sgs.qlist(room:getAlivePlayers()) do
                if p:getMark("nyarz_wanggui"..player:objectName().."-Clear") == 0 then
                    tas:append(p)
                end
            end

            room:setPlayerMark(player, "nyarz_wangguida", 1)--ai

            local ta = room:askForPlayerChosen(player, tas, self:objectName(), "nyarz_wangguida", true, true)

            room:setPlayerMark(player, "nyarz_wangguida", 0)--ai

            if ta then
                room:broadcastSkillInvoke(self:objectName())
                room:setPlayerMark(ta, "nyarz_wanggui"..player:objectName().."-Clear", 1)
                local da = sgs.DamageStruct(nil, player, ta, 1, sgs.DamageStruct_Normal)
                room:damage(da)
            end
        end
        if event == sgs.Damaged then
            local num = data:toDamage().damage
            if player:isDead() then return false end 
            for i = 1, num, 1 do
                local ta = room:askForPlayerChosen(player, room:getAlivePlayers(), self:objectName(), "nyarz_wangguidraw", true, true)
                if not ta then return false end
                room:broadcastSkillInvoke(self:objectName())
                ta:drawCards(1)
                if ta:objectName() ~= player:objectName() then player:drawCards(1) end
            end
        end
    end,
    can_trigger = function(self, target)
        return target and target:hasSkill(self:objectName())
    end,
}

nyarz_huaxin:addSkill(nyarz_xibin)
nyarz_huaxin:addSkill(nyarz_wanggui)

sgs.LoadTranslationTable{
    ["nyarz_huaxin"] = "群阴·华歆",
    ["&nyarz_huaxin"] = "华歆",
    ["#nyarz_huaxin"] = "渊清玉洁",
    ["designer:nyarz_huaxin"] = "Nyarz",

    ["nyarz_xibin"] = "息兵",
    [":nyarz_xibin"] = "每回合限一次，当其他角色于其出牌阶段内使用黑色【杀】或黑色普通锦囊牌指定一名角色为唯一目标后，你可以令该角色将手牌调整至体力值（至多摸至5张），然后其本回合不能再使用或打出牌。",
    ["nyarz_xibin:draw"] = "你可以令 %src 摸 %arg 张牌，然后其本回合不能再使用或打出牌",
    ["nyarz_xibin:dis"] = "你可以令 %src 弃置 %arg 张手牌，然后其本回合不能再使用或打出牌",
    ["nyarz_xibin:not"] = "你可以令 %src 本回合不能再使用或打出牌",
    ["$nyarz_xibin"] = " %arg 本回合不能再使用或打出牌。",
    ["nyarz_wanggui"] = "望归",
    [":nyarz_wanggui"] = "在你受到1点伤害后，你可以令一名角色摸1张牌，若该角色不是你，你也摸1张牌。\
    在你造成伤害后，你可以对一名本回合内未以此法造成过伤害的角色造成1点伤害。",
    ["nyarz_wangguida"] = "你可以对一名本回合内未以此法造成过伤害的角色造成1点伤害",
    ["nyarz_wangguidraw"] = "你可以令一名角色摸1张牌，若该角色不是你，你也摸1张牌。",

    ["$nyarz_xibin1"] = "息兵",
    ["$nyarz_xibin2"] = "息兵",
    ["$nyarz_wanggui1"] = "望归",
    ["$nyarz_wanggui2"] = "望归",
    ["~nyarz_huaxin"] = "群阴·华歆",
}
-- AI
--息兵
sgs.ai_skill_invoke.nyarz_xibin = function(self, data)
    local player = self.player
    local target = player:getTag("nyarz_xibinta"):toPlayer()
    if self:isEnemy(target) then 
        if target:getHandcardNum() >= target:getHp() then
            return true
        elseif target:getHandcardNum() < target:getHp() then
            local draw = target:getHp() - target:getHandcardNum()
            if draw >= 3 then return false end
            return true
        end
    elseif self:isFriend(target) then
        if (target:getHandcardNum() + 2) < target:getHp() then
            for _,card in sgs.qlist(target:getHandcards()) do
                if card:isAvailable(target) then return false end
            end
            return true
        end
    end
    return false
end

-- 望归
sgs.ai_skill_playerchosen.nyarz_wanggui = function(self, targets)
    --伤害
    if self.player:getMark("nyarz_wangguida") > 0 then
        for _,p in sgs.qlist(targets) do
            if self:isEnemy(p) then 
                return p
            end
        end
        return nil
    else
        local p = nil
        local hand = 999
        for _,ta in sgs.qlist(targets) do
            if self:isFriend(ta) and (ta:getHandcardNum() < hand) and (ta:objectName() ~= self.player:objectName()) then
                p = ta
                hand = ta:getHandcardNum()
            end
        end
        if p then 
            return p
        else
            return self.player
        end
    end
end