-- 神黄忠
nyarz_huangzhong_god = sgs.General(extension, "nyarz_huangzhong_god", "god", 4, true, true, false)

Gliegong = sgs.CreateTriggerSkill{
    name = "Gliegong",
    events = {sgs.EventPhaseStart},
    frequency = sgs.Skill_NotFrequent,
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()
        if player:getPhase() ~= sgs.Player_Start then return false end
        local target = room:askForPlayerChosen(player, room:getOtherPlayers(player), self:objectName(), "liegongselect", true, true)
        if not target then return false end
        room:broadcastSkillInvoke("liegong")

        local num = target:getMark("liegong"..player:objectName()) + 2
        room:setPlayerMark(target, "liegong"..player:objectName(), target:getMark("liegong"..player:objectName())+1)

        local decision = math.random(1,100)
        if decision < 2^num + 1 then
            local log = sgs.LogMessage()
            log.type = "$liegongkill"
            log.arg = player:getGeneralName()
            log.arg2 = target:getGeneralName()
            room:sendLog(log)

            local damage = sgs.DamageStruct(nil, player, target, 0, sgs.DamageStruct_Normal)
            room:killPlayer(target,damage)
        else
            local log = sgs.LogMessage()
            log.type = "$liegongfalse"
            log.arg = target:getGeneralName()
            room:sendLog(log)

            player:drawCards(target:getMark("liegong"..player:objectName()))
        end

    end,
    can_trigger = function(self, target)
        return target and target:hasSkill(self:objectName())
    end,
}

Gposhi = sgs.CreateTriggerSkill{
    name = "Gposhi",
    events = {sgs.TargetConfirmed},
    frequency = sgs.Skill_NotFrequent,
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()
        local use = data:toCardUse()
        if not use.card:isKindOf("Slash") then return false end
        if not use.from:hasSkill(self:objectName()) then return false end
        for _,p in sgs.qlist(use.to) do
            local _data = sgs.QVariant()
            _data:setValue(p)
            player:setTag("Gposhi", _data)--ai
            if room:askForSkillInvoke(use.from, self:objectName(), _data) then
                room:broadcastSkillInvoke("liegong")
                local jink = sgs.Sanguosha:cloneCard("jink", sgs.Card_SuitToBeDecided, -1)
                local can = false
                if p:getHandcardNum() > 0 then
                    for _,card in sgs.qlist(p:getHandcards()) do
                        if card:objectName() == "jink" then
                            jink:addSubcard(card)
                            can = true
                        end
                    end
                end
                if can then 
                    room:throwCard(jink, p, use.from) 
                else
                    room:setPlayerMark(p, "poshidamage-Clear", 1)
                end
                jink:deleteLater()
                room:setPlayerMark(use.from, "Gposhi-Clear", 1)
                break
            end 
        end         
    end,
    can_trigger = function(self, target)
        return target and target:hasSkill(self:objectName()) and (target:getMark("Gposhi-Clear") == 0)
    end,
}

poshibuff = sgs.CreateTriggerSkill{
    name = "#poshibuff",
    events = {sgs.CardFinished,sgs.DamageCaused},
    frequency = sgs.Skill_Compulsory,
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()
        if event == sgs.CardFinished then
            local use = data:toCardUse()
            if not use.card:isKindOf("Slash") then return false end
            if not use.from:hasSkill("Gposhi") then return false end
            for _,p in sgs.qlist(room:getAlivePlayers()) do 
                room:setPlayerMark(p, "poshidamage-Clear", 0)
            end
        end
        if event == sgs.DamageCaused then
            local da = data:toDamage()
            if da.from:hasSkill("Gposhi") and (da.to:getMark("poshidamage-Clear") > 0) and da.card:isKindOf("Slash") then
                room:setPlayerMark(da.to, "poshidamage-Clear", 0)

                local log = sgs.LogMessage()
                log.type = "$poshida"
                log.arg = da.from:getGeneralName()
                log.arg2 = da.to:getGeneralName()
                log.arg3 = string.format("%d",da.damage)
                log.arg4 = string.format("%d",da.damage + 1)
                room:sendLog(log)

                da.damage = da.damage + 1
                data:setValue(da)
            end
        end
    end,
    can_trigger = function(self, target)
        return target and target:hasSkill(self:objectName())
    end,
}

nyarz_huangzhong_god:addSkill(Gliegong)
nyarz_huangzhong_god:addSkill(Gposhi)
nyarz_huangzhong_god:addSkill(poshibuff)
extension:insertRelatedSkills("Gposhi", "#poshibuff")

sgs.LoadTranslationTable{
    ["nyarz_huangzhong_god"] = "群阴·神黄忠",
    ["&nyarz_huangzhong_god"] = "黄忠",
    ["#nyarz_huangzhong_god"] = "矢贯坚石",
    ["designer:nyarz_huangzhong_god"] = "Nyarz",

    ["Gliegong"] = "烈弓",
    [":Gliegong"] = "准备阶段，你可以尝试击碎一名角色(成功率根据你对其发动此技能的次数决定)，若成功，该角色死亡，否则你摸X张牌（X为你对其发动此技能的次数）。",
    ["liegongselect"] = "你可以尝试击碎一名角色",
    ["$liegongkill"] = "%arg 击碎了 %arg2",
    ["$liegongfalse"] = "%arg 逃过一劫",
    ["Gposhi"] = "破势",
    [":Gposhi"] = "每回合限一次，在你使用【杀】指定目标后，你可以令其弃置手牌中的所有【闪】。若其手牌中没有【闪】，此【杀】对其伤害+1。",
    ["$poshida"] = "由于 %arg2 手牌中没有【闪】，%arg 对 %arg2 使用的【杀】伤害由 %arg3 点增加到 %arg4 点。",

    ["$Gliegong1"] = "烈弓",
    ["$Gliegong2"] = "烈弓",
    ["$Gposhi1"] = "破势",
    ["$Gposhi2"] = "破势",
    ["~nyarz_huangzhong_god"] = "群阴·神黄忠",
}