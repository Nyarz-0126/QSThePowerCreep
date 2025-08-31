-- 秦朗
nyarz_qinlang = sgs.General(extension, "nyarz_qinlang", "wei", 4, true, false, false)

nyarz_haochong = sgs.CreateTriggerSkill{
    name = "nyarz_haochong",
    events = {sgs.CardFinished},
    frequency = sgs.Skill_NotFrequent,
    priority = -1,
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()
        local use = data:toCardUse()
        if use.card:isKindOf("SkillCard") then return false end
        if use.from:objectName() == player:objectName() then
            local n = 1
            local throw = sgs.Sanguosha:cloneCard("jink", sgs.Card_SuitToBeDecided, -1)
            if player:getHandcardNum() > 0  then
                for _,card in sgs.qlist(player:getHandcards()) do
                    if player:getPhase() == sgs.Player_Play then
                        if card:isKindOf("Slash") then
                            local times = player:getMark("JuyingUsedSlashTimes-PlayClear")
                            local limit = 1 + sgs.Sanguosha:correctCardTarget(sgs.TargetModSkill_Residue, player, card)
                            if times < limit then
                                throw:deleteLater()
                                return false 
                            end
                        elseif card:isAvailable(player) then 
                            throw:deleteLater()
                            return false 
                        end
                    end
                    throw:addSubcard(card)
                    n = n + 1
                end
            else
                throw:deleteLater()
            end
            local prompt = string.format("disdraw:%s:",n)
            if not room:askForSkillInvoke(player, self:objectName(), sgs.QVariant(prompt)) then 
                throw:deleteLater()
                return false 
            end
            room:broadcastSkillInvoke(self:objectName())
            if player:getHandcardNum() > 0 then
                room:throwCard(throw, player, nil)
                throw:deleteLater()
            end
            player:drawCards(n)
        end
    end,
    can_trigger = function(self, target)
        return target and target:hasSkill(self:objectName())
    end,
}

nyarz_jinjin = sgs.CreateTriggerSkill{
    name = "nyarz_jinjin",
    events = {sgs.Damage,sgs.Damaged},
    frequency = sgs.Skill_NotFrequent,
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()
        if player:getHandcardNum() < player:getMaxCards() then
            local n = player:getMaxCards() - player:getHandcardNum()
            local draw = string.format("draw:%d:",n)
            if not room:askForSkillInvoke(player, self:objectName(), sgs.QVariant(draw)) then return false end
            room:broadcastSkillInvoke(self:objectName())
            room:setPlayerMark(player, "nyarz_jinjin-Clear", 1)
            player:drawCards(n)
        elseif player:getHandcardNum() > player:getMaxCards() then
            local n = player:getHandcardNum() - player:getMaxCards()
            local target = nil
            if event == sgs.Damage then
                target = data:toDamage().to
            elseif event == sgs.Damaged then
                target = data:toDamage().from
            end
            local prompt = nil
            if target and target:isAlive() then
                room:setPlayerFlag(target, "nyarz_jinjintarget")
                prompt = string.format("dis1:%d::%s:", n, target:getGeneralName())
            else
                prompt = string.format("dis2:%d:", n)
            end
            if room:askForSkillInvoke(player, self:objectName(), sgs.QVariant(prompt)) then
                room:broadcastSkillInvoke(self:objectName())
                room:setPlayerMark(player, "nyarz_jinjin-Clear", 1)
                room:askForDiscard(player, self:objectName(), n, n, false, false)
                local choices = {}
                if player:isWounded() then
                    table.insert(choices, "recover")
                end
                if target and target:isAlive() then
                    table.insert(choices, "damage="..target:getGeneralName())
                end
                if #choices > 0 then
                    local choice = room:askForChoice(player, self:objectName(), table.concat(choices, "+"))
                    if choice == "recover" then
                        local recover = sgs.RecoverStruct(player, nil, 1)
                        room:recover(player, recover)
                    elseif choice == "damage="..target:getGeneralName() then
                        local damage = sgs.DamageStruct(nil, player, target, 1, sgs.DamageStruct_Normal)
                        room:damage(damage)
                    end
                end
            end
            for _,p in sgs.qlist(room:getAlivePlayers()) do
                if p:hasFlag("nyarz_jinjintarget") then
                    room:setPlayerFlag(target, "-nyarz_jinjintarget")
                end
            end
        end
    end,
    can_trigger = function(self, target)
        return target and target:hasSkill(self:objectName()) and target:getMark("nyarz_jinjin-Clear") == 0 and target:getHandcardNum() ~= target:getMaxCards()
    end,
}

nyarz_qinlang:addSkill(nyarz_haochong)
nyarz_qinlang:addSkill(nyarz_jinjin)

sgs.LoadTranslationTable{
    ["nyarz_qinlang"] = "群阴·秦朗",
    ["&nyarz_qinlang"] = "秦朗",
    ["#nyarz_qinlang"] = "穆乐拾忆",
    ["designer:nyarz_qinlang"] = "Nyarz",
    
    ["nyarz_haochong"] = "昊宠",
    [":nyarz_haochong"] = "在你使用的牌结算后，若你的手牌中没有可以使用的牌，你可以弃置所有手牌(没有则不弃)并摸X+1张牌。（X为你弃置的牌数）",
    ["nyarz_haochong:disdraw"] = "你可以发动“昊宠”弃置所有手牌并摸%src张牌",
    ["nyarz_jinjin"] = "矜谨",
    [":nyarz_jinjin"] = "每回合限一次，当你造成或受到伤害后，你可以将手牌数调整至手牌上限。若你因此失去牌，你回复1点体力或对伤害目标/来源造成1点伤害。",
    ["nyarz_jinjin:draw"] = "你可以发动“矜谨”摸%src张牌",
    ["nyarz_jinjin:dis1"] = "你可以发动“矜谨”弃%src张牌,然后你回复1点体力或对%arg造成1点伤害",
    ["nyarz_jinjin:dis2"] = "你可以发动“矜谨”弃%src张牌,然后你回复1点体力",
    ["nyarz_jinjin:recover"] = "回复1点体力",
    ["nyarz_jinjin:damage"] = "对%src造成1点伤害",

    ["$nyarz_haochong1"] = "昊宠",
    ["$nyarz_haochong2"] = "昊宠",
    ["$nyarz_jinjin1"] = "矜谨",
    ["$nyarz_jinjin2"] = "矜谨",
    ["~nyarz_qinlang"] = "群阴·秦朗",
}