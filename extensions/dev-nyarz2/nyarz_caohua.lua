-- 曹华
nyarz_caohua = sgs.General(extension, "nyarz_caohua", "wei", 3, false, false, false)

nyarz_guili = sgs.CreateTriggerSkill{
    name = "nyarz_guili",
    events = {sgs.Damage, sgs.EventPhaseStart, sgs.EventPhaseChanging},
    frequency = sgs.Skill_NotFrequent,
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()
        if event == sgs.Damage then
            room:setPlayerMark(player, "nyarz_guili_damage", 1)
        end
        if event == sgs.EventPhaseChanging then
            local change = data:toPhaseChange()
            if change.from == sgs.Player_NotActive then
                room:setPlayerMark(player, "nyarz_guili_damage", 0)
            end
        end
        if event == sgs.EventPhaseStart then
            if player:getPhase() ~= sgs.Player_NotActive then return false end
            if player:getMark("nyarz_guili_damage") > 0 then
                room:setPlayerMark(player, "nyarz_guili_damage", 0)
                return false
            end
            if player:hasSkill(self:objectName()) and player:getMark("nyarz_guili_other_lun") == 0 then
                local target = room:askForPlayerChosen(player, room:getOtherPlayers(player), self:objectName(), "@nyarz_guili", true, true)
                if target then
                    room:setPlayerMark(player, "nyarz_guili_other_lun", 1)
                    room:broadcastSkillInvoke(self:objectName())

                    local log = sgs.LogMessage()
                    log.type = "$nyarz_guili_extra"
                    log.from = target
                    log.arg = self:objectName()
                    room:sendLog(log)

                    target:gainAnExtraTurn()
                end
            end
            for _,target in sgs.qlist(room:getOtherPlayers(player)) do
                if target:hasSkill(self:objectName()) and target:isAlive() and target:getMark("nyarz_guili_self_lun") == 0 then
                    if room:askForSkillInvoke(target, self:objectName(), sgs.QVariant("turn")) then
                        room:setPlayerMark(target, "nyarz_guili_self_lun", 1)
                        room:broadcastSkillInvoke(self:objectName())

                        local log = sgs.LogMessage()
                        log.type = "$nyarz_guili_extra"
                        log.from = target
                        log.arg = self:objectName()
                        room:sendLog(log)

                        target:gainAnExtraTurn()
                    end
                end
            end
        end
    end,
    can_trigger = function(self, target)
        return target ~= nil
    end,
}

nyarz_caiyiVS = sgs.CreateViewAsSkill{
    name = "nyarz_caiyi",
    n = 99,
    response_pattern = "@@nyarz_caiyi",
    view_filter = function(self, selected, to_select)
        if #selected > 0 then
            for _,card in ipairs(selected) do
                if to_select:getSuit() == card:getSuit() then return false end
            end
        end
        return sgs.Self:getHandcards():contains(to_select)
    end,
    view_as = function(self,cards)
        if #cards > 0 then
            local cc = nyarz_caiyiCard:clone()
            for _,card in ipairs(cards) do
                cc:addSubcard(card)
            end
            return cc
        end
    end,
    enabled_at_play = function(self, player)
        return false
    end
}

nyarz_caiyiCard = sgs.CreateSkillCard{
    name = "nyarz_caiyi",
    target_fixed = true,
    will_throw = true,
    on_use = function(self, room, source, targets)
        local room = source:getRoom()
        if source:isDead() then return false end
        local player = source
        room:setPlayerMark(player, "nyarz_caiyi-Clear", 1)
        local n = self:subcardsLength()
        local double = 2*n
        if player:getHandcardNum() < double then
            player:drawCards(double - player:getHandcardNum(), self:objectName())
        elseif player:getHandcardNum() > double then
            local dis = player:getHandcardNum() - double
            room:askForDiscard(player, self:objectName(), dis, dis, false, false)
            if player:isDead() then return false end

            room:setPlayerMark(player, "nyarz_caiyi_ai-Clear", n)

            local target = room:askForPlayerChosen(player, room:getAlivePlayers(), self:objectName(), "nyarz_caiyi_chosen", false, true)
            local choices = string.format("good=%s=%s+bad=%s=%s", target:getGeneralName(), n, target:getGeneralName(), n)
            local _data = sgs.QVariant()
            _data:setValue(target)
            local choice = room:askForChoice(player, self:objectName(), choices, _data)

            room:setPlayerMark(target, "nyarz_caiyi_ai-Clear", n)

            if string.find(choice, "good") then
                local all = string.format("recover=%s+draw=%s", n, double)
                local result = room:askForChoice(target, self:objectName(), all, sgs.QVariant(n))
                if string.find(result, "recover") and target:isWounded() then
                    local re = math.min(n, target:getLostHp())
                    room:recover(target, sgs.RecoverStruct(self:objectName(), player, re))
                elseif string.find(result, "draw") then
                    target:drawCards(double, self:objectName())
                end
            else
                local all = ""
                if target:getCardCount() >= double then
                    all = string.format("damage=%s+discard=%s", n, double)
                else
                    all = string.format("damage=%s+damage_nochoices", n)
                end
                local result = room:askForChoice(target, self:objectName(), all, sgs.QVariant(n))
                if string.find(result, "damage") then
                    room:damage(sgs.DamageStruct(self:objectName(), nil, target, n, sgs.DamageStruct_Normal))
                else
                    room:askForDiscard(target, self:objectName(), double, double, false, true)
                end
            end
        end
    end
}

nyarz_caiyi = sgs.CreateTriggerSkill{
    name = "nyarz_caiyi",
    events = {sgs.CardFinished},
    frequency = sgs.Skill_NotFrequent,
    view_as_skill = nyarz_caiyiVS,
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()
        if event == sgs.CardFinished then
            local use = data:toCardUse()
            if use.card:isKindOf("SkillCard") then return false end
            if use.from:objectName() ~= player:objectName() then return false end
            if player:getMark("nyarz_caiyi-Clear") > 0 then return false end
            if player:isKongcheng() then return false end
            room:askForUseCard(player, "@@nyarz_caiyi", "@nyarz_caiyi")
        end
    end,
    can_trigger = function(self, target)
        return target and target:hasSkill(self:objectName())
    end,
}

nyarz_caohua:addSkill(nyarz_guili)
nyarz_caohua:addSkill(nyarz_caiyi)
nyarz_caohua:addSkill(nyarz_caiyiVS)

sgs.LoadTranslationTable{
    ["nyarz_caohua"] = "群阴·曹华",
    ["&nyarz_caohua"] = "曹华",
    ["#nyarz_caohua"] = "彩蝶恋花",
    ["designer:nyarz_caohua"] = "Nyarz",

    ["nyarz_guili"] = "归离",
    [":nyarz_guili"] = "每轮各限一次，\
    ①一名其他角色的回合结束时，若其本回合未造成过伤害，你可以执行一个额外回合。\
    ②你的回合结束时，若你本回合未造成过伤害，你可以令一名其他角色执行一个额外回合。",
    [":nyarz_guili"] = "每轮各限一次，一名角色的回合结束时，若其本回合未造成过伤害：①若为其他角色，你可以执行一个额外回合。②若为你，你可以令一名其他角色执行一个额外回合。",
    ["nyarz_guili:turn"] = "你可以发动“归离”执行一个额外回合",
    ["@nyarz_guili"] = "你可以发动“归离”令一名其他角色执行一个额外回合",
    ["$nyarz_guili_extra"] = "%from 因 %arg 的效果将执行一个额外回合",
    ["nyarz_caiyi"] = "彩翼",
    [":nyarz_caiyi"] = "每回合限一次，在你使用的牌结算后，你可以弃置任意张花色不同的手牌，然后将手牌调整至2X张。\
    若你因此技能调整手牌时失去了牌，你可以选择一名角色，你选择一项令其执行：①摸2X张牌或回复X点体力；②弃置2X张牌或受到X点无来源的伤害。\
    （X为你弃置的牌的花色数）",
    ["@nyarz_caiyi"] = "你可以发动“彩翼”弃置任意张花色不同的手牌",
    ["nyarz_caiyi_chosen"] = "请对一名角色发动“彩翼”",
    ["nyarz_caiyi:good"] = "令%src摸 2* %arg 张牌或回复 %arg 点体力",
    ["nyarz_caiyi:bad"] = "令%src弃置 2* %arg 张牌或受到 %arg 点无来源的伤害",
    ["nyarz_caiyi:recover"] = "回复 %src 点体力",
    ["nyarz_caiyi:draw"] = "摸 %src 张牌",
    ["nyarz_caiyi:damage"] = "受到 %src 点伤害",
    ["nyarz_caiyi:discard"] = "弃置 %src 张牌",
    ["nyarz_caiyi:damage_nochoices"] = "你无路可逃",

    ["$nyarz_guili1"] = "凤非梧桐不栖，小女遍寻城中未见一木。",
    ["$nyarz_guili2"] = "魏王与我相看两厌，不如归离、相忘江湖。",
    ["$nyarz_caiyi1"] = "身有彩鳞双飞翼，落羽紫微帝王家。",
    ["$nyarz_caiyi2"] = "与君有灵犀，一双彩翼，载得许多梦。",
    ["~nyarz_caohua"] = "妾虽生于曹家，然绝无异心！",
}
-- AI
--归离

sgs.ai_skill_invoke.nyarz_guili = true

sgs.ai_skill_playerchosen.nyarz_guili = function(self, targets)
    if #self.friends_noself <= 0 then return nil end
    self:sort(self.friends_noself, "handcard", true)
    for _,friend in ipairs(self.friends_noself) do
        if (not friend:containsTrick("indulgence")) then return friend end
    end
    return self.friends_noself[#self.friends_noself]
end

sgs.ai_playerchosen_intention.nyarz_guili = function(self, from, to)
    sgs.updateIntention(from, to, -100)
end

--彩翼

sgs.ai_skill_use["@@nyarz_caiyi"] = function(self, prompt)
    local suits = {}
    for _,card in sgs.qlist(self.player:getHandcards()) do
        local suit = card:getSuitString()
        if not table.contains(suits, suit) then
            table.insert(suits, suit)
        end
    end
    if #suits <= 0 then return "." end
    local maxvalue = -9999
    local dis = 0
    local special = false
    for i = #suits, 1, -1 do
        local value = 0 - i
        if (self.player:getHandcardNum() - i) < (2 * i) then
            value = (2 * i) - (self.player:getHandcardNum() - i) - i
        elseif  (self.player:getHandcardNum() - i) > (2 * i) then
            value = 0 - (self.player:getHandcardNum() - 2*i) + (2 * i)
            for _,p in sgs.qlist(self.room:getAlivePlayers()) do
                if self:isEnemy(p) and (p:getCardCount() < 2 * i) and (p:getHp() <= i) and (value > -2) then
                    maxvalue = value
                    dis = i
                    special = true
                    break
                end
            end
        end
        if special then break end
        if value > maxvalue then
            dis = i
            maxvalue = value
        end
    end
    if (maxvalue <= 0 and (not special)) or dis <= 0 then return "." end
    suits = {}
    local need = {}
    local cards = sgs.QList2Table(self.player:getHandcards())
    self:sortByKeepValue(cards)
    for _,card in ipairs(cards) do
        local suit = card:getSuitString()
        if not table.contains(suits, suit) then
            table.insert(suits, suit)
            table.insert(need, card:getEffectiveId())
            dis = dis - 1
        end
        if dis <= 0 then break end
    end
    if #need <= 0 then return "." end
    return string.format("#nyarz_caiyi:%s:", table.concat(need, "+"))
end

sgs.ai_skill_playerchosen.nyarz_caiyi = function(self, targets)
    local all = sgs.QList2Table(self.room:getAlivePlayers())
    self:sort(all, "denfense")
    local num = self.player:getMark("nyarz_caiyi_ai-Clear")
    for _,p in ipairs(all) do
        if self:isEnemy(p) and (p:getCardCount() < 2 * num) and (p:getHp() <= 2 * num) then return p end
    end
    for _,p in ipairs(all) do
        if self:isFriend(p) and self:isWeak(p) then return p end
    end
    return all[1]
end

sgs.ai_skill_choice["nyarz_caiyi"] = function(self, choices, data)
    local items = choices:split("+")
    if string.find(choices, "good") then
        local target = data:toPlayer()
        if self:isFriend(target) then
            for _,item in ipairs(items) do
                if string.find(item, "good") then
                    return item
                end
            end
        else
            for _,item in ipairs(items) do
                if string.find(item, "bad") then
                    return item
                end
            end
        end
    elseif string.find(choices, "draw") then
        if not self.player:isWounded() then
            for _,item in ipairs(items) do
                if string.find(item, "draw") then
                    return item
                end
            end
        else
            if self.player:getHp() == 1 then
                for _,item in ipairs(items) do
                    if string.find(item, "recover") then
                        return item
                    end
                end
            end
            local re = math.min(self.player:getLostHp(),self.player:getMark("nyarz_caiyi_ai-Clear"))
            re = re * 2
            if re >= self.player:getMark("nyarz_caiyi_ai-Clear") * 2 then
                for _,item in ipairs(items) do
                    if string.find(item, "recover") then
                        return item
                    end
                end
            else
                for _,item in ipairs(items) do
                    if string.find(item, "recover") then
                        return item
                    end
                end
            end
        end
    elseif string.find(choices, "damage") then
        for _,item in ipairs(items) do
            if string.find(item, "discard") then
                return item
            end
        end
    end
    return items[math.random(1,#items)]
end
