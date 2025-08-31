-- 神吕蒙
nyarz_lvmeng_god = sgs.General(extension, "nyarz_lvmeng_god", "god", 3, true, false, false)

nyarz_shelie = sgs.CreateTriggerSkill{
    name = "nyarz_shelie",
    events = {sgs.EventPhaseEnd},
    frequency = sgs.Skill_NotFrequent,
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()
        if player:getPhase() ~= sgs.Player_Draw then return false end
        if not room:askForSkillInvoke(player, self:objectName(), data) then return false end
        room:broadcastSkillInvoke("nyarz_shelie")
        room:askForDiscard(player, "nyarz_shelie", 2, 2, false, true)
        local suits = {}
        local dummy = sgs.Sanguosha:cloneCard("slash", sgs.Card_SuitToBeDecided, -1)
        for _,id in sgs.qlist(room:getDrawPile()) do
            local card = sgs.Sanguosha:getCard(id)
            local suit = card:getSuitString()
            if not table.contains(suits,suit) then
                table.insert(suits,suit)
                dummy:addSubcard(card)
            end
        end
        room:obtainCard(player, dummy, true)
        dummy:deleteLater()
    end,
    can_trigger = function(self, target)
        return target and target:hasSkill(self:objectName())
    end,
}

nyarz_shelieextra = sgs.CreateTriggerSkill{
    name = "#nyarz_shelieextra",
    events = {sgs.CardUsed,sgs.CardResponded,sgs.EventPhaseStart},
    frequency = sgs.Skill_NotFrequent,
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()
        if event ~= sgs.EventPhaseStart then
            local card = nil
            if event == sgs.CardUsed then
                card = data:toCardUse().card
            elseif event == sgs.CardResponded then
                local response = data:toCardResponse()
                if response.m_isUse then
                    card = response.m_card
                end
            end
            if card:isKindOf("SkillCard") then return false end
            if not card then return false end
            local names = player:getMarkNames()
            local mark = nil
            for _,p in ipairs(names) do
                if (string.find(p,"&nyarz_shelie")) and (player:getMark(p) > 0) then
                    mark = p
                    break
                end
            end
            local suit = card:getSuitString()
            if mark and player:getMark(mark) > 0 then 
                if string.find(mark,suit.."_char") then return false end
                room:setPlayerMark(player, mark, 0)
                mark = string.sub(mark,1,-7)
            else
                mark = "&nyarz_shelie"
            end
            mark = mark.."+"..suit.."_char-Clear"
            room:addPlayerMark(player, mark)
            room:setPlayerMark(player, "nyarz_shelie-Clear", player:getMark("nyarz_shelie-Clear")+1)
        end
        if event == sgs.EventPhaseStart and player:getPhase() == sgs.Player_Finish then
            if player:getMark("nyarz_shelie-Clear") < player:getHp() then return false end
            if not room:askForSkillInvoke(player, "nyarz_shelie", sgs.QVariant("extra")) then return false end
            room:setPlayerMark(player, "nyarz_shelieextra_lun", 1)
            room:broadcastSkillInvoke("nyarz_shelie")
            
            local phase = sgs.PhaseList()
            local choices = {"draw","play"}
            local newphase = nil
            local choice = room:askForChoice(player, "nyarz_shelie", table.concat(choices, "+"))
            if choice == "draw" then 
                phase:append(sgs.Player_Draw)
                newphase = "draw"
            else
                phase:append(sgs.Player_Play)
                newphase = "play"
            end

            local log = sgs.LogMessage()
            log.type = "$nyarz_shelieextra"
            log.arg = player:getGeneralName()
            log.arg2 = newphase
            room:sendLog(log)

            player:play(phase) 
        end
    end,
    can_trigger = function(self, target)
        return target and target:hasSkill("nyarz_shelie") and target:getMark("nyarz_shelieextra_lun") == 0 and target:getPhase() ~= sgs.Player_NotActive
    end,
}


nyarz_gongxin = sgs.CreateViewAsSkill
{
    name = "nyarz_gongxin",
    n = 99,
    response_pattern = "@@nyarz_gongxin",
    expand_pile = "#nyarz_gongxin",
    view_filter = function(self, selected, to_select)
        if not sgs.Self:hasFlag("nyarz_gongxin") then
            return false
        else
            if #selected > 0 then
                for _,card in ipairs(selected) do
                    if card:isRed() and (not to_select:isRed()) then return false end
                    if card:isBlack() and (not to_select:isBlack()) then return false end
                end
            end
            if (not sgs.Self:getPile("#nyarz_gongxin"):contains(to_select:getId())) then return false end
            if #selected > 1 then return false end
        end
        return true
    end,
    view_as = function(self, cards)
        local card = nyarz_gongxinCard:clone()
        if not sgs.Self:hasFlag("nyarz_gongxin") then
            return card
        else
            card = nyarz_gongxindisCard:clone()
            if #cards > 2 then return nil end
            for _,p in ipairs(cards) do
                card:addSubcard(p)
            end
            return card
        end
    end,
    enabled_at_play = function(self, player)
        return not player:hasUsed("#nyarz_gongxin") 
    end,
}

nyarz_gongxinCard = sgs.CreateSkillCard
{
    name = "nyarz_gongxin",
    filter = function(self, targets, to_select)
        return #targets < 1 and to_select:objectName() ~= sgs.Self:objectName() and (not to_select:isKongcheng())
    end,
    on_effect = function(self, effect)
        local room = effect.from:getRoom()
        local thands = sgs.IntList()
        if not effect.to:isKongcheng() then
            for _,card in sgs.qlist(effect.to:getHandcards()) do
                thands:append(card:getId())
            end
        end

        room:notifyMoveToPile(effect.from, thands, "nyarz_gongxin", sgs.Player_PlaceHand, true)
        room:setPlayerFlag(effect.from, "nyarz_gongxin")

        local _data = sgs.QVariant()
        _data:setValue(effect.to)
        effect.from:setTag("nyarz_gongxin", _data)--ai

        local card = room:askForUseCard(effect.from, "@@nyarz_gongxin", "@nyarz_gongxin:"..effect.to:objectName())
        room:setPlayerFlag(effect.from, "-nyarz_gongxin")
        if not thands:isEmpty() then
            room:notifyMoveToPile(effect.from, thands, "nyarz_gongxin", sgs.Player_PlaceHand, false)
        end

        if not card then return false end
        
        local throwcard = card:getSubcards()
        local from_ids, to_ids = sgs.IntList(), sgs.IntList()
        
        for _,id in sgs.qlist(throwcard) do
            if thands:contains(id) then
                from_ids:append(id)
            else
                to_ids:append(id)
            end
        end
        
        local moves = sgs.CardsMoveList()
        if (not from_ids:isEmpty()) then 
            local move1 = sgs.CardsMoveStruct(from_ids, effect.to, nil, sgs.Player_PlaceHand, sgs.Player_DiscardPile,
                            sgs.CardMoveReason(sgs.CardMoveReason_S_REASON_THROW, effect.to:objectName(), nil, "nyarz_gongxin"))
            moves:append(move1)
            
        end
        
        if (not to_ids:isEmpty()) then
            local move2 = sgs.CardsMoveStruct(to_ids, effect.from, nil, sgs.Player_PlaceHand, sgs.Player_DiscardPile,
                            sgs.CardMoveReason(sgs.CardMoveReason_S_REASON_THROW, effect.from:objectName(), nil, "nyarz_gongxin"))
            moves:append(move2)
        end
        
        if (not moves:isEmpty()) then
            room:moveCardsAtomic(moves, true)
        end
    end
}

nyarz_gongxindisCard = sgs.CreateSkillCard
{
    name = "nyarz_gongxindisCard",
    handling_method = sgs.Card_MethodDiscard,
    will_throw = false,
    target_fixed = true,
    on_use = function(self, room, source, targets)
        local room = source:getRoom()
        room:broadcastSkillInvoke("nyarz_gongxin")
        return false
    end
}

nyarz_lvmeng_god:addSkill(nyarz_shelie)
nyarz_lvmeng_god:addSkill(nyarz_gongxin)
nyarz_lvmeng_god:addSkill(nyarz_shelieextra)
extension:insertRelatedSkills("nyarz_shelie","#nyarz_shelieextra")

sgs.LoadTranslationTable{
    ["nyarz_lvmeng_god"] = "群阴·神吕蒙",
    ["&nyarz_lvmeng_god"] = "吕蒙",
    ["#nyarz_lvmeng_god"] = "白衣渡江",
    ["designer:nyarz_lvmeng_god"] = "Nyarz",

    ["nyarz_shelie"] = "涉猎",
    [":nyarz_shelie"] = "摸牌阶段结束时，你可以弃置两张牌并从牌堆中获得每种花色的牌各一张。\
    每轮限一次，结束阶段，若你本回合使用的花色数不小于体力值，你可以执行一个额外的摸牌或出牌阶段",
    ["nyarz_gongxin"] = "攻心",
    [":nyarz_gongxin"] = "出牌阶段限一次，你可以观看一名其他角色的手牌，然后你可以弃置其中至多两张相同颜色的牌。",
    ["@nyarz_gongxin"] = "你可以弃置【%src】至多两张颜色相同的手牌",
    ["#nyarz_gongxin"] = "攻心",
    ["nyarz_gongxindis"] = "攻心",
    ["nyarz_shelie:extra"] = "你可以发动“涉猎”执行一个额外的摸牌或出牌阶段",
    ["nyarz_shelie:draw"] = "执行一个额外的摸牌阶段",
    ["nyarz_shelie:play"] = "执行一个额外的出牌阶段",
    ["$nyarz_shelieextra"] = "%arg 将执行一个额外的 %arg2 阶段",

    ["$nyarz_shelie1"] = "涉猎",
    ["$nyarz_shelie2"] = "涉猎",
    ["$nyarz_gongxin1"] = "攻心",
    ["$nyarz_gongxin2"] = "攻心",
    ["~nyarz_lvmeng_god"] = "群阴·神吕蒙",
}