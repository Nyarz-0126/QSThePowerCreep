-- 神姜维
nyarz_jiangwei_god = sgs.General(extension, "nyarz_jiangwei_god", "god", 4, true, false, false)

nyarz_tianren = sgs.CreateTriggerSkill{
    name = "nyarz_tianren",
    events = {sgs.CardsMoveOneTime},
    frequency = sgs.Skill_Compulsory,
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()
        local move = data:toMoveOneTime()
        if move.to_place ~= sgs.Player_DiscardPile then return false end
        local names = player:getTag("nyarz_tianrencards"):toString():split("+")
        if not names then names = {} end
        local can = false
        for _,id in sgs.qlist(move.card_ids) do
            local card = sgs.Sanguosha:getCard(id)
            if not table.contains(names,card:objectName()) then
                can = true
                table.insert(names,card:objectName())
                local log = sgs.LogMessage()
                log.type = "$nyarz_jiangwei_godrecord"
                log.arg = player:getGeneralName()
                log.arg2 = self:objectName()
                log.arg3 = card:objectName()
                room:sendLog(log)
            end
        end
        if not can then return false end
        --room:sendCompulsoryTriggerLog(player, self:objectName())
        local n = #names
        room:setPlayerMark(player, "&nyarz_tianren", n)
        player:setTag("nyarz_tianrencards", sgs.QVariant(table.concat(names,"+")))

    end,
    can_trigger = function(self, target)
        return target and target:hasSkill(self:objectName()) and target:isAlive()
    end,
}

nyarz_tianrenup = sgs.CreateTriggerSkill{
    name = "#nyarz_tianrenup",
    events = {sgs.EventPhaseChanging},
    frequency = sgs.Skill_Compulsory,
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()
        local change = data:toPhaseChange()
        if change.to ~= sgs.Player_NotActive then return false end
        for _,p in sgs.qlist(room:getAlivePlayers()) do
            if p:hasSkill("nyarz_tianren") then
                local names = p:getTag("nyarz_tianrencards"):toString():split("+")
                if #names >= p:getMaxHp() then
                    names = {}
                    room:setPlayerMark(p, "&nyarz_tianren", 0)
                    room:sendCompulsoryTriggerLog(p, "nyarz_tianren")
                    room:broadcastSkillInvoke("nyarz_tianren")
                    room:gainMaxHp(p,1)
                    room:recover(p, sgs.RecoverStruct(p, nil, 1))
                    p:drawCards(2)
                end
                p:setTag("nyarz_tianrencards", sgs.QVariant(table.concat(names,"+")))
            end
        end
    end,
    can_trigger = function(self, target)
        return target
    end,
}

nyarz_pingxiang = sgs.CreateZeroCardViewAsSkill
{
    name = "nyarz_pingxiang",
    response_pattern = "@@nyarz_pingxiang",
    view_as = function(self,card)
        if sgs.Self:getMark("nyarz_pingxiang") == 0 then
            return nyarz_pingxiangCard:clone()
        else
            return nyarz_pingxiangSlashCard:clone()
        end
    end,
    enabled_at_play = function(self,player)
        if player:getMark("nyarz_pingxiang") == 0 then
            return player:getMaxHp() >= 10
        else
            return player:getMaxHp() > 4 and not player:hasUsed("#nyarz_pingxiangSlash")
        end
    end,
}

nyarz_pingxiangCard = sgs.CreateSkillCard
{
    name = "nyarz_pingxiang",
    target_fixed = true,
    on_use = function(self, room, source, targets)
        local room = source:getRoom()
        room:setPlayerMark(source, "nyarz_pingxiang", 1)
        room:setPlayerProperty(source, "maxhp", sgs.QVariant(1))
        room:setPlayerFlag(source, "nyarz_pingxiang")
        for i = 1, 9, 1 do
            local card = room:askForUseCard(source, "@@nyarz_pingxiang", "@nyarz_pingxiang:"..i)
            if not card then break end
        end
        room:setPlayerFlag(source, "-nyarz_pingxiang")
        room:changeTranslation(source,"nyarz_pingxiang",1)
    end,
}

nyarz_pingxiangSlashCard = sgs.CreateSkillCard
{
    name = "nyarz_pingxiangSlash",
    filter = function(self, targets, to_select, player)
        local qtargets = sgs.PlayerList()
        for _,p in ipairs(targets) do
            qtargets:append(p)
        end
    
        local slash = sgs.Sanguosha:cloneCard("fire_slash", sgs.Card_SuitToBeDecided, -1)
        slash:setSkillName("nyarz_pingxiang")

        slash:deleteLater()
        return slash and slash:targetFilter(qtargets, to_select, player) and not player:isProhibited(to_select, slash, qtargets)
    end,
    feasible = function(self, targets, player)
        local slash = sgs.Sanguosha:cloneCard("fire_slash", sgs.Card_SuitToBeDecided, -1)
        slash:setSkillName("nyarz_pingxiang")
        slash:deleteLater()
        local qtargets = sgs.PlayerList()
        for _,p in ipairs(targets) do
            qtargets:append(p)
        end
        return slash and slash:targetsFeasible(qtargets, player)
    end,
    on_validate = function(self, cardUse)
        local source = cardUse.from
        local room = source:getRoom()

        if not source:hasFlag("nyarz_pingxiang") then
            room:setPlayerProperty(source, "maxhp", sgs.QVariant(4))
        end

        local slash = sgs.Sanguosha:cloneCard("fire_slash", sgs.Card_SuitToBeDecided, -1)
        slash:setSkillName("nyarz_pingxiang")
        room:setCardFlag(slash, "RemoveFromHistory")
        return slash
    end,
}

nyarz_pingxiangbf = sgs.CreateTargetModSkill{
    name = "#nyarz_pingxiangbf",
    residue_func = function(self, from, card)
        if card:getSkillName() == "nyarz_pingxiang" then return 1000 end
        return 0
    end,
    distance_limit_func = function(self, from, card)
        if card:getSkillName() == "nyarz_pingxiang" then return 1000 end
        return 0
    end,
}

nyarz_jiufaVS = sgs.CreateViewAsSkill
{
    name = "nyarz_jiufa",
    n = 1,
    expand_pile = "#nyarz_jiufa",
    response_pattern = "@@nyarz_jiufa",
    view_filter = function(self, selected, to_select)
        if not to_select:isAvailable(sgs.Self) then return false end
        return sgs.Self:getPile("#nyarz_jiufa"):contains(to_select:getId()) and #selected < 1
    end,
    enabled_at_play = function(self, player)
        return false
    end,
    view_as = function(self,cards)
        if #cards == 0 then return nil end
        local cc = nyarz_jiufaCard:clone()
        for _,card in ipairs(cards) do
            cc:addSubcard(card)
        end
        return cc
    end,
}

nyarz_jiufaCard = sgs.CreateSkillCard
{
    name = "nyarz_jiufa",
    will_throw = false,
    filter = function(self, targets, to_select, player) 
        local ids = self:getSubcards()
        local card = nil
        for _,id in sgs.qlist(ids) do
            card = sgs.Sanguosha:getCard(id)
        end
        if card and card:targetFixed() then
            return false
        end
        local qtargets = sgs.PlayerList()
        for _, p in ipairs(targets) do
            qtargets:append(p)
        end
        if card and card:targetFilter(qtargets, to_select, sgs.Self) and not sgs.Self:isProhibited(to_select, card, qtargets) then
            return true
        end
        return false 
    end,
    target_fixed = function(self)       
        local ids = self:getSubcards()
        local card = nil
        for _,id in sgs.qlist(ids) do
            card = sgs.Sanguosha:getCard(id)
        end
        if card and card:targetFixed() then
            return true
        end
        return false
    end,
    feasible = function(self, targets)  
        local ids = self:getSubcards()
        local card = nil
        for _,id in sgs.qlist(ids) do
            card = sgs.Sanguosha:getCard(id)
        end
        local qtargets = sgs.PlayerList()
        for _, p in ipairs(targets) do
            qtargets:append(p)
        end
        if card and card:targetsFeasible(qtargets, sgs.Self) then
            return true
        end
        return false
    end,
    on_validate = function(self, cardUse)
        local source = cardUse.from
        local room = source:getRoom()

        local ids = self:getSubcards()
        local card = nil
        for _,id in sgs.qlist(ids) do
            card = sgs.Sanguosha:getCard(id)
        end
        
        local log = sgs.LogMessage()
        log.type = "$nyarz_jiufause"
        log.arg = source:getGeneralName()
        log.arg2 = self:objectName()
        log.card_str = card:toString()
        room:sendLog(log)

        room:broadcastSkillInvoke(self:objectName())
        return card
    end,
}

nyarz_jiufa = sgs.CreateTriggerSkill{
    name = "nyarz_jiufa",
    events = {sgs.CardUsed,sgs.CardResponded,sgs.EventPhaseStart},
    frequency = sgs.Skill_NotFrequent,
    view_as_skill = nyarz_jiufaVS,
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()
        if event == sgs.CardUsed or event == sgs.CardResponded then
            if player:hasFlag("nyarz_jiufa") then return false end
            local names = player:getTag("nyarz_jiufacards"):toString():split("+")
            if not names then names = {} end
            local can = false
            local card = nil
            if event == sgs.CardUsed then
                card = data:toCardUse().card
            else
                card = data:toCardResponse().m_card
            end
            if card:isKindOf("SkillCard") then return false end
            if table.contains(names,card:objectName()) then return false end
            table.insert(names,card:objectName())
            
            room:sendCompulsoryTriggerLog(player, "nyarz_jiufa")
            local log = sgs.LogMessage()
            log.type = "$nyarz_jiangwei_godrecord"
            log.arg = player:getGeneralName()
            log.arg2 = self:objectName()
            log.arg3 = card:objectName()
            room:sendLog(log)


            player:setTag("nyarz_jiufacards", sgs.QVariant(table.concat(names,"+")))
            room:setPlayerMark(player, "&nyarz_jiufa", #names)
        end
        if event == sgs.EventPhaseStart then
            if player:getPhase() ~= sgs.Player_Start then return false end
            local names = player:getTag("nyarz_jiufacards"):toString():split("+")
            if not names then return false end
            if #names < 9 then return false end
            if not room:askForSkillInvoke(player, self:objectName(), sgs.QVariant("nyarz_jiufa")) then return false end
            names = {}
            room:broadcastSkillInvoke("nyarz_jiufa")
            player:setTag("nyarz_jiufacards", sgs.QVariant(table.concat(names,"+")))
            room:setPlayerMark(player, "&nyarz_jiufa", 0)
            local n = 9
            local card_ids = sgs.IntList()
            for _,id in sgs.qlist(room:getDrawPile()) do
                local card = sgs.Sanguosha:getCard(id)
                if not table.contains(names,card:objectName()) then
                    table.insert(names,card:objectName())
                    card_ids:append(id)
                    n = n - 1
                end
                if n <= 0 then break end
            end
            --room:showCard(player, card_ids)
            local reason = sgs.CardMoveReason(sgs.CardMoveReason_S_REASON_TURNOVER, player:objectName(), self:objectName(),"")
            local move = sgs.CardsMoveStruct(card_ids, nil, nil, sgs.Player_DrawPile, sgs.Player_PlaceTable, reason)
            room:moveCardsAtomic(move,true)

            for _,id in sgs.qlist(card_ids) do
                local card = sgs.Sanguosha:getCard(id)
                room:setCardFlag(card, "nyarz_jiufa_card")
            end
            room:setPlayerFlag(player, "nyarz_jiufa")
            while(true) do
                local tag = sgs.QVariant()
                tag:setValue(card_ids)
                player:setTag("nyarz_jiufalist", tag)


                room:notifyMoveToPile(player, card_ids, "nyarz_jiufa", sgs.Player_PlaceTable, true)
                local card = room:askForUseCard(player, "@@nyarz_jiufa", "@nyarz_jiufa")
                room:notifyMoveToPile(player, card_ids, "nyarz_jiufa", sgs.Player_PlaceTable, false)
                for _,id in sgs.qlist(card_ids) do
                    if room:getCardPlace(id) ~= sgs.Player_PlaceTable then
                        card_ids:removeOne(id)
                    end
                end
                if card_ids:length() <= 0 then break end
                if not card then break end
                if player:isDead() then break end
            end
            room:setPlayerFlag(player, "-nyarz_jiufa")
            if card_ids:length() > 0 then
                local log = sgs.LogMessage()
                log.type = "$nyarz_jiufadis"
                log.arg = player:getGeneralName()
                log.arg2 = card_ids:length()
                local cardnames = {}
                for _,id in sgs.qlist(card_ids) do
                    table.insert(cardnames,id)
                end
                log.card_str = table.concat(cardnames, "+")
                room:sendLog(log)

                local reason1 = sgs.CardMoveReason(sgs.CardMoveReason_S_REASON_PUT, player:objectName(), self:objectName(),"")
                local move1 = sgs.CardsMoveStruct(card_ids, nil, nil, sgs.Player_PlaceTable, sgs.Player_DiscardPile, reason1)
                room:moveCardsAtomic(move1,true)
            end
        end
    end,
    can_trigger = function(self, target)
        return target and target:hasSkill(self:objectName())
    end,
}

nyarz_jiangwei_god:addSkill(nyarz_tianren)
nyarz_jiangwei_god:addSkill(nyarz_tianrenup)
nyarz_jiangwei_god:addSkill(nyarz_pingxiang)
nyarz_jiangwei_god:addSkill(nyarz_pingxiangbf)
nyarz_jiangwei_god:addSkill(nyarz_jiufa)
nyarz_jiangwei_god:addSkill(nyarz_jiufaVS)
extension:insertRelatedSkills("nyarz_tianren","#nyarz_tianrenup")
extension:insertRelatedSkills("nyarz_pingxiang","#nyarz_pingxiangbf")

sgs.LoadTranslationTable{
    ["nyarz_jiangwei_god"] = "群阴·神姜维",
    ["&nyarz_jiangwei_god"] = "姜维",
    ["#nyarz_jiangwei_god"] = "敕剑伏波",
    ["designer:nyarz_jiangwei_god"] = "Nyarz",

    ["nyarz_tianren"] = "天任",
    [":nyarz_tianren"] = "锁定技，每个回合结束时，若本局游戏进入弃牌堆的牌名数不小于你的体力上限，你加一点体力上限并回复一点体力，然后摸两张牌。最后，清除此技能记录的牌名。",
    ["nyarz_pingxiang"] = "平襄",
    [":nyarz_pingxiang"] = "限定技，出牌阶段，若你的体力上限不小于10，你可以将体力上限调整至1，然后视为你依次使用了至多9张无距离和次数限制的【火杀】。最后，你修改“平襄”。",
    ["@nyarz_pingxiang"] = "请使用第%src张【火杀】",
    [":nyarz_pingxiang1"] = "出牌阶段限一次，若你的体力上限大于4，你可以将体力上限调整至4，然后视为你使用了一张无距离和次数限制的【火杀】。",
    ["nyarz_jiufa"] = "九伐",
    [":nyarz_jiufa"] = "准备阶段，若你使用或打出过至少九种不同牌名的牌，你可以展示牌堆中的九张不同牌名的牌并使用其中任意张可以使用的牌，其余牌置入弃牌堆。此技能结算后，重置牌名记录。",
    ["nyarz_jiufa:nyarz_jiufa"] = " 你可以发动“九伐”展示牌堆中的九张不同牌名的牌",
    ["#nyarz_jiufa"] = "九伐",
    ["@nyarz_jiufa"] = "你可以使用其中一张牌",
    ["$nyarz_jiufadis"] = "%arg 将 %arg2 张牌置于弃牌堆：%card。",
    ["$nyarz_jiangwei_godrecord"] = "%arg 发动 %arg2 记录了 %arg3。",
    ["$nyarz_jiufause"] = "%arg 发动 %arg2 使用了 %card。",

    ["$nyarz_tianren1"] = "残兵盘据雄关险，独梁力支大厦倾！",
    ["$nyarz_tianren2"] = "雄关高岭壮英姿，一腔热血谱汉风。",
    ["$nyarz_pingxiang1"] = "此身独继隆中志，功成再拜五丈原！",
    ["$nyarz_pingxiang2"] = "平北襄乱之心，纵身加斧钺亦不改半分！",
    ["$nyarz_jiufa1"] = "担北伐重托，当兴复汉室，还于旧都。",
    ["$nyarz_jiufa2"] = "任将军之职，应厉兵秣马，军出陇右。",
    ["~nyarz_jiangwei_god"] = "残阳晦月映秋霜，天命不再计成空。",
}