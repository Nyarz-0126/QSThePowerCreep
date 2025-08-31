-- 神赵云
nyarz_zhaoyun_god = sgs.General(extension, "nyarz_zhaoyun_god", "god", 2, true, false, false)

nyarz_juejin = sgs.CreateTriggerSkill{
    name = "nyarz_juejin",
    events = {sgs.HpChanged,sgs.GameStart,sgs.MaxHpChanged},
    frequency = sgs.Skill_Compulsory,
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()
        if event == sgs.HpChanged then
            room:sendCompulsoryTriggerLog(player, self:objectName())
            room:broadcastSkillInvoke(self:objectName())
            local lost = player:getMaxHp() - player:getHp()
            local n = math.max(1,lost)
            player:drawCards(n)
        elseif event == sgs.GameStart or event == sgs.MaxHpChanged or event == sgs.EventAcquireSkill then
            if player:getMaxHp() == 2 then return false end
            room:sendCompulsoryTriggerLog(player, self:objectName())
            room:broadcastSkillInvoke(self:objectName())
            room:setPlayerProperty(player, "maxhp", sgs.QVariant(2))
        end
    end,
    can_trigger = function(self, target)
        return target and target:hasSkill(self:objectName())
    end,
}

nyarz_juejinmax = sgs.CreateMaxCardsSkill{
    name = "#nyarz_juejinmax",
    extra_func = function(self, target)
        if target:hasSkill("nyarz_juejin") then return 3 end
        return 0
    end,
}

nyarz_longhun = sgs.CreateViewAsSkill{
    name = "nyarz_longhun" ,
    n = 1 ,
    view_filter = function(self, selected, to_select)
        if (#selected >= 1) or to_select:hasFlag("using") then return false end
        if sgs.Sanguosha:getCurrentCardUseReason() == sgs.CardUseStruct_CARD_USE_REASON_PLAY then
            if sgs.Self:isWounded() and (to_select:getSuit() == sgs.Card_Heart) then
                return true
            elseif sgs.Slash_IsAvailable(sgs.Self) and (to_select:getSuit() == sgs.Card_Diamond) then
                if sgs.Self:getWeapon() and (to_select:getEffectiveId() == sgs.Self:getWeapon():getId())
                        and to_select:isKindOf("Crossbow") then
                    return sgs.Self:canSlashWithoutCrossbow()
                else
                    return true
                end
            else
                return false
            end
        elseif (sgs.Sanguosha:getCurrentCardUseReason() == sgs.CardUseStruct_CARD_USE_REASON_RESPONSE)
                or (sgs.Sanguosha:getCurrentCardUseReason() == sgs.CardUseStruct_CARD_USE_REASON_RESPONSE_USE) then
            local pattern = sgs.Sanguosha:getCurrentCardUsePattern()
            if pattern == "jink" then
                return to_select:getSuit() == sgs.Card_Club
            elseif pattern == "nullification" then
                return to_select:getSuit() == sgs.Card_Spade
            elseif string.find(pattern, "peach") then
                return to_select:getSuit() == sgs.Card_Heart
            elseif pattern == "slash" then
                return to_select:getSuit() == sgs.Card_Diamond
            end
            return false
        end
        return false
    end ,
    view_as = function(self, cards)
        if #cards ~= 1 then return nil end
        local card = cards[1]
        local new_card = nil
        if card:getSuit() == sgs.Card_Spade then
            new_card = sgs.Sanguosha:cloneCard("nullification", sgs.Card_SuitToBeDecided, -1)
        elseif card:getSuit() == sgs.Card_Heart then
            new_card = sgs.Sanguosha:cloneCard("peach", sgs.Card_SuitToBeDecided, -1)
        elseif card:getSuit() == sgs.Card_Club then
            new_card = sgs.Sanguosha:cloneCard("jink", sgs.Card_SuitToBeDecided, -1)
        elseif card:getSuit() == sgs.Card_Diamond then
            new_card = sgs.Sanguosha:cloneCard("fire_slash", sgs.Card_SuitToBeDecided, -1)
        end
        if new_card then
            new_card:setSkillName(self:objectName())
            for _, c in ipairs(cards) do
                new_card:addSubcard(c)
            end
        end
        return new_card
    end ,
    enabled_at_play = function(self, player)
        return player:isWounded() or sgs.Slash_IsAvailable(player)
    end ,
    enabled_at_response = function(self, player, pattern)
        return pattern == "slash"
        or pattern == "jink"
        or (string.find(pattern, "peach") and not player:hasFlag("Global_PreventPeach"))
        or pattern == "nullification"
    end,
}

nyarz_zhaoyun_god:addSkill(nyarz_juejin)
nyarz_zhaoyun_god:addSkill(nyarz_juejinmax)
nyarz_zhaoyun_god:addSkill(nyarz_longhun)
extension:insertRelatedSkills("nyarz_juejin", "#nyarz_juejinmax")

sgs.LoadTranslationTable{
    ["nyarz_zhaoyun_god"] = "群阴·神赵云",
    ["&nyarz_zhaoyun_god"] = "赵云",
    ["#nyarz_zhaoyun_god"] = "龙战于野",
    ["designer:nyarz_zhaoyun_god"] = "Nyarz",

    ["nyarz_juejin"] = "绝境",
    [":nyarz_juejin"] = "锁定技，你的体力上限为2；在你的体力值变化后，你摸等于你已损失体力值的牌（至少为1）;你的手牌上限+3。",
    ["nyarz_longhun"] = "龙魂",
    [":nyarz_longhun"] = "你可以将一张牌按以下规则使用或打出：♥当【桃】；♦当火【杀】；♠当【无懈可击】；♣当【闪】。",

    ["$nyarz_juejin1"] = "绝境",
    ["$nyarz_juejin2"] = "绝境",
    ["$nyarz_longhun1"] = "龙魂",
    ["$nyarz_longhun2"] = "龙魂",
    ["~nyarz_zhaoyun_god"] = "群阴·神赵云",
}
-- AI
--龙魂
 
local nyarz_longhun_skill={}
nyarz_longhun_skill.name="nyarz_longhun"
table.insert(sgs.ai_skills, nyarz_longhun_skill)
nyarz_longhun_skill.getTurnUseCard = function(self)
    local cards = sgs.QList2Table(self.player:getCards("he"))
    self:sortByUseValue(cards,true)
    for _, card in ipairs(cards) do
        if card:getSuit() == sgs.Card_Diamond and self:slashIsAvailable() then
            return sgs.Card_Parse(("fire_slash:longhun[%s:%s]=%d"):format(card:getSuitString(), card:getNumberString(), card:getId()))
        end
    end
end

sgs.ai_view_as.nyarz_longhun = function(card, player, card_place)
    local suit = card:getSuitString()
    local number = card:getNumberString()
    local card_id = card:getEffectiveId()
    if card_place == sgs.Player_PlaceSpecial then return end
    if card:getSuit() == sgs.Card_Diamond then
        return ("fire_slash:longhun[%s:%s]=%d"):format(suit, number, card_id)
    elseif card:getSuit() == sgs.Card_Club then
        return ("jink:longhun[%s:%s]=%d"):format(suit, number, card_id)
    elseif card:getSuit() == sgs.Card_Heart and player:getMark("Global_PreventPeach") == 0 then
        return ("peach:longhun[%s:%s]=%d"):format(suit, number, card_id)
    elseif card:getSuit() == sgs.Card_Spade then
        return ("nullification:longhun[%s:%s]=%d"):format(suit, number, card_id)
    end
end

sgs.nyarz_longhun_suit_value = {
    heart = 6.7,
    spade = 5,
    club = 4.2,
    diamond = 3.9,
}

function sgs.ai_cardneed.nyarz_longhun(to, card, self)
    if to:getCardCount() > 3 then return false end
    if to:isNude() then return true end
    return card:getSuit() == sgs.Card_Heart or card:getSuit() == sgs.Card_Spade
end
