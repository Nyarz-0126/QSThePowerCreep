-- 族钟会
nyarz_zhonghui_zu = sgs.General(extension, "nyarz_zhonghui_zu", "wei", 4, true, false, false, 3)

local function chsize(tmp)
    if not tmp then
        return 0
    elseif tmp > 240 then
        return 4
    elseif tmp > 225 then
        return 3
    elseif tmp > 192 then
        return 2
    else
        return 1
    end
end

local function utf8len(str)
    local length = 0
    local currentIndex = 1
    while currentIndex <= #str do
        local tmp = string.byte(str, currentIndex)
        currentIndex  = currentIndex + chsize(tmp)
        length = length + 1
    end
    return length
end

nyarz_yuzhi = sgs.CreateTriggerSkill{
    name = "nyarz_yuzhi",
    events = {sgs.RoundStart, sgs.Damage, sgs.RoundEnd},
    frequency = sgs.Skill_Compulsory,
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()
        if event == sgs.RoundStart then
            room:sendCompulsoryTriggerLog(player, self:objectName(), true, true)
            local name_number = 0
            if player:getHandcardNum() > 0 then
                local cards = room:askForExchange(player, self:objectName(), 1, 1, false, "@nyarz_yuzhi", false)
                local card = cards:getSubcards():first()
                card = sgs.Sanguosha:getCard(card)
                room:showCard(player, card:getEffectiveId())
                name_number = utf8len(sgs.Sanguosha:translate(card:objectName()))
                if card:isKindOf("Slash") then name_number = 1 end
            else
                local log = sgs.LogMessage()
                log.type = "$nyarz_yuzhinotcard"
                log.from = player
                room:sendLog(log)
                return false
            end
            
            local log = sgs.LogMessage()
            log.type = "$nyarz_yuzhicard"
            log.from = player
            log.arg = self:objectName()
            log.arg2 = name_number
            room:sendLog(log)

            room:setPlayerMark(player, "&nyarz_yuzhi_lun", name_number)
            room:setPlayerMark(player, "nyarz_yuzhidamage_lun", 0)
            player:drawCards(name_number*2, self:objectName())
        end

        if event == sgs.Damage then
            if player:getMark("nyarz_yuzhidamage_lun") >= player:getMark("&nyarz_yuzhi_lun") then return false end
            local num = data:toDamage().damage + player:getMark("nyarz_yuzhidamage_lun")
            room:setPlayerMark(player, "nyarz_yuzhidamage_lun", num)
            if num < player:getMark("&nyarz_yuzhi_lun") then
                local log = sgs.LogMessage()
                log.type = "$nyarz_yuzhineed"
                log.from = player
                log.arg = player:getMark("&nyarz_yuzhi_lun") - num
                room:sendLog(log)
            else
                local log = sgs.LogMessage()
                log.type = "$nyarz_yuzhicomplete"
                log.from = player
                room:sendLog(log)
            end
        end

        if event == sgs.RoundEnd then
            if player:getMark("nyarz_yuzhidamage_lun") >= player:getMark("&nyarz_yuzhi_lun") then return false end
            room:sendCompulsoryTriggerLog(player, self:objectName(), true, true)
            local num = player:getMark("&nyarz_yuzhi_lun") - player:getMark("nyarz_yuzhidamage_lun")
            
            local log = sgs.LogMessage()
            log.type = "$nyarz_yuzhifailed"
            log.from = player
            log.arg = num
            room:sendLog(log)

            room:loseHp(player, num)
        end
    end,
    can_trigger = function(self, target)
        return target and target:hasSkill(self:objectName())
    end,
}

nyarz_xieshuVS = sgs.CreateViewAsSkill
{
    name = "nyarz_xieshu",
    n = 9999,
    response_pattern = "@@nyarz_xieshu",
    view_filter = function(self, selected, to_select)
        return #selected < sgs.Self:getMark("nyarz_xieshu")
    end,
    view_as = function(self, cards)
        if #cards < sgs.Self:getMark("nyarz_xieshu") then return nil end
        local card = nyarz_xieshuCard:clone()
        for _,cc in ipairs(cards) do
            card:addSubcard(cc)
        end
        return card
    end,
    enabled_at_play = function(self, player)
        return false 
    end
}

nyarz_xieshuCard = sgs.CreateSkillCard
{
    name = "nyarz_xieshu",
    will_throw = false,
    filter = function(self, targets, to_select)
        return #targets < 1
    end,
    on_effect = function(self, effect)
        local room = effect.from:getRoom()
        local num = self:subcardsLength()
        room:setPlayerMark(effect.from, "nyarz_xieshu"..num.."-Clear", 1)
        local n = effect.from:getLostHp()
        room:throwCard(self, effect.from, effect.from)
        if effect.from:isAlive() then
            effect.from:drawCards(n)
        end
        if effect.to:isAlive() then
            if effect.to:objectName() == effect.from:objectName() and effect.to:isWounded() then
                room:recover(effect.from, sgs.RecoverStruct(effect.from, nil, 1))
            else
                room:damage(sgs.DamageStruct(self, effect.from, effect.to, 1, sgs.DamageStruct_Normal))
            end
        end
    end
}

nyarz_xieshu = sgs.CreateTriggerSkill{
    name = "nyarz_xieshu",
    events = {sgs.Damage, sgs.Damaged},
    frequency = sgs.Skill_NotFrequent,
    view_as_skill = nyarz_xieshuVS,
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()
        local card = data:toDamage().card

        if (not card) or card:isKindOf("SkillCard") then return false end

        local name_number = utf8len(sgs.Sanguosha:translate(card:objectName()))
        if card:isKindOf("Slash") then name_number = 1 end

        if player:getMark("nyarz_xieshu"..name_number.."-Clear") > 0 then return false end

        room:setPlayerMark(player, "nyarz_xieshu", name_number)
        room:askForUseCard(player, "@@nyarz_xieshu", "@nyarz_xieshu:"..name_number.."::"..player:getLostHp())
    end,
    can_trigger = function(self, target)
        return target and target:hasSkill(self:objectName()) and target:isAlive()
    end,
}

nyarz_zhonghui_zu:addSkill(nyarz_yuzhi)
nyarz_zhonghui_zu:addSkill(nyarz_xieshu)
nyarz_zhonghui_zu:addSkill(nyarz_xieshuVS)

sgs.LoadTranslationTable{
    ["nyarz_zhonghui_zu"] = "群阴·族钟会",
    ["&nyarz_zhonghui_zu"] = "族钟会",
    ["#nyarz_zhonghui_zu"] = "纵恣挥军",
    ["designer:nyarz_zhonghui_zu"] = "Nyarz",

    ["nyarz_yuzhi"] = "迂志",
    [":nyarz_yuzhi"] = "锁定技，一轮游戏开始时，你展示一张手牌并摸相当于牌名字数两倍数量的牌。\
    本轮结束时，若你本轮造成的伤害小于所展示的牌名字数，你失去相当于差值的体力。",
    ["$nyarz_yuzhinotcard"] = "%from 胸无大志，决定在本轮游戏中碌碌无为。",
    ["$nyarz_yuzhicard"] = "%from 发动 %arg 确定的志向是于本轮游戏内造成至少 %arg2 点伤害。",
    ["$nyarz_yuzhineed"] = "%from 离完成志向还缺少 %arg 点伤害。",
    ["$nyarz_yuzhicomplete"] = "%from 完成了志向。",
    ["@nyarz_yuzhi"] = "请展示一张手牌以确立“迂志”目标",
    ["$nyarz_yuzhifailed"] = "%from 的志向失败了。（仍需 %arg 点伤害）",
    ["nyarz_xieshu"] = "挟术",
    [":nyarz_xieshu"] = "每回合每种牌名字数限一次，当你造成或受到游戏牌的伤害后，你可以弃置相当于牌名字数的牌并摸相当于你已损失体力值的牌，然后你回复一点体力或对一名其他角色造成1点伤害。",
    ["@nyarz_xieshu"] = "你可以弃置%src张牌并摸%arg张牌，然后你回复一点体力或对一名其他角色造成1点伤害",

    ["$nyarz_yuzhi1"] = "我欲行夏禹旧事，为天下人。",
    ["$nyarz_yuzhi2"] = "汉鹿已失，魏牛犹在，吾欲执其耳。",
    ["$nyarz_xieshu1"] = "今长缨在手，欲问鼎九州。",
    ["$nyarz_xieshu2"] = "我有佐国之术，可缚苍龙。",
    ["~nyarz_zhonghui_zu"] = "谋事在人，成事在天……",
}