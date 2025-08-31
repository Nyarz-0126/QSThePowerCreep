-- 周善
nyarz_zhoushan = sgs.General(extension, "nyarz_zhoushan", "wu", 4, true, false, false)

nyarz_miyun = sgs.CreateTriggerSkill{
    name = "nyarz_miyun",
    events = {sgs.RoundStart,sgs.RoundEnd},
    frequency = sgs.Skill_Compulsory,
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()
        if event == sgs.RoundStart then
            local targets = sgs.SPlayerList()
            for _,p in sgs.qlist(room:getOtherPlayers(player)) do
                if not p:isNude() then
                    targets:append(p)
                end
            end
            if targets:length() == 0 then return false end

            room:setPlayerFlag(player, "nyarz_miyunget")
            local target = room:askForPlayerChosen(player, targets, self:objectName(), "@nyarz_miyun", false, true)
            room:setPlayerFlag(player, "-nyarz_miyunget")

            room:broadcastSkillInvoke(self:objectName())
            local safe = room:askForCardChosen(player, target, "he", self:objectName())
            room:showCard(target, safe)
            room:obtainCard(player, safe, true)
            room:setCardFlag(sgs.Sanguosha:getCard(safe), "nyarz_miyunsafe")
            room:setCardTip(safe,"nyarz_miyunsafe")
        end
        if event == sgs.RoundEnd then
            local an = nil
            for _,card in sgs.qlist(player:getHandcards()) do
                if card:hasFlag("nyarz_miyunsafe") then
                    an = card
                    break
                end
            end
            if not an then return false end

            room:setPlayerFlag(player, "nyarz_miyungive1")
            local target = room:askForPlayerChosen(player, room:getOtherPlayers(player), self:objectName(), "nyarz_miyun-give", false, true)
            room:setPlayerFlag(player, "-nyarz_miyungive1")

            room:broadcastSkillInvoke(self:objectName())
            room:obtainCard(target, an, true)
            player:drawCards(player:getMaxHp())
            if player:getHandcardNum() <= player:getMaxHp() then return false end
            local n = player:getHandcardNum() - player:getMaxHp()
            local dis = room:askForExchange(player, self:objectName(), n, n, false, "nyarz_miyun-dis:"..n, false)
            
            room:setPlayerFlag(player, "nyarz_miyungive2")
            local ta = room:askForPlayerChosen(player, room:getOtherPlayers(player), self:objectName(), "nyarz_miyun-obtain:"..n, true, true)
            room:setPlayerFlag(player, "-nyarz_miyungive2")
           
            if ta then
                room:obtainCard(ta, dis, true)
            else
                room:throwCard(dis, nil, player)
            end
        end
    end,
    can_trigger = function(self, target)
        return target and target:hasSkill(self:objectName())
    end,
}

nyarz_miyunmax = sgs.CreateMaxCardsSkill
{
    name = "#nyarz_miyunmax",
    fixed_func = function(self, target)
        local can = false
        for _,card in sgs.qlist(target:getHandcards()) do
            if card:hasFlag("nyarz_miyunsafe") then
                can = true
                break
            end
        end
        if target:hasSkill("nyarz_miyun") and can then
            return target:getMaxHp() + 1
        else
            return -1
        end
    end
}

nyarz_miyunmaxignore = sgs.CreateTriggerSkill{
    name = "#nyarz_miyunmaxignore",
    events = {sgs.EventPhaseStart,sgs.EventPhaseEnd},
    frequency = sgs.Skill_Compulsory,
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()
        if event == sgs.EventPhaseStart then
            if player:getHandcardNum() == 0 then return false end
            for _,card in sgs.qlist(player:getHandcards()) do
                if card:hasFlag("nyarz_miyunsafe") then
                    room:setPlayerCardLimitation(player, "discard", card:toString(), true)
                end
            end
        elseif event == sgs.EventPhaseEnd then
            if player:getHandcardNum() == 0 then return false end
            for _,card in sgs.qlist(player:getHandcards()) do
                if card:hasFlag("nyarz_miyunsafe") then
                    room:removePlayerCardLimitation(player, "discard", card:toString())
                end
            end
        end
    end,
    can_trigger = function(self, target)
        return target and target:hasSkill("nyarz_miyun") and target:getPhase() == sgs.Player_Discard
    end,
}

nyarz_danyin = sgs.CreateZeroCardViewAsSkill
{
    name = "nyarz_danyin",
    view_as = function(self, cards)
        local pattern = sgs.Sanguosha:getCurrentCardUsePattern()
        local card = sgs.Self:getTag("nyarz_danyin"):toCard()
        if pattern == "jink" or pattern == "slash" then
            card = sgs.Sanguosha:cloneCard(pattern, sgs.Card_SuitToBeDecided, 0)
        elseif string.find(pattern, "peach") then
            if string.find(pattern, "analeptic") then
                card = sgs.Sanguosha:cloneCard("analeptic", sgs.Card_SuitToBeDecided, 0)
            else
                card = sgs.Sanguosha:cloneCard("peach", sgs.Card_SuitToBeDecided, 0)
            end
        end
        card:setSkillName(self:objectName())
        return card
    end,
    enabled_at_play = function(self, player)
        if player:getMark("nyarz_danyin-Clear") > 0 then return false end
        if player:getHandcardNum() == 0 then return false end
        local can = false
        for _,card in sgs.qlist(player:getHandcards()) do
            if card:hasFlag("nyarz_miyunsafe") then
                can = true
                break
            end
        end
        if not can then return false end
        return (player:isWounded() or sgs.Slash_IsAvailable(player) or sgs.Analeptic_IsAvailable(player)) 
    end,
    enabled_at_response = function(self, player, pattern)
        if player:getMark("nyarz_danyin-Clear") > 0 then return false end
        if player:getHandcardNum() == 0 then return false end
        local can = false
        for _,card in sgs.qlist(player:getHandcards()) do
            if card:hasFlag("nyarz_miyunsafe") then
                can = true
                break
            end
        end
        if not can then return false end
        if pattern == "slash" or pattern == "jink" then return true end
        if pattern == "peach" then return not player:hasFlag("Global_PreventPeach") end
        if string.find(pattern,"analeptic") then return true end
        return false
    end,
}
nyarz_danyin:setGuhuoDialog("l")

nyarz_danyinbuff = sgs.CreateTriggerSkill{
    name = "#nyarz_danyinbuff",
    events = {sgs.Damaged,sgs.PreCardResponded,sgs.PreCardUsed},
    frequency = sgs.Skill_NotFrequent,
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()
        if event == sgs.Damaged then
            if player:getMark("nyarz_danyin-Clear") == 0 then return false end
            if player:getMark("nyarz_danyin-Clear") == 2 then return false end
            for _,cc in sgs.qlist(player:getHandcards()) do
                if cc:hasFlag("nyarz_miyunsafe") then
                    room:sendCompulsoryTriggerLog(player, "nyarz_danyin")
                    room:broadcastSkillInvoke("nyarz_danyin")
                    room:throwCard(cc, nil, player)
                end
            end
            room:setPlayerMark(player, "nyarz_danyin-Clear", 2)
        end
        if event == sgs.PreCardUsed or event == sgs.PreCardUsed then
            local card = nil
            if event == sgs.PreCardUsed then
                card = data:toCardUse().card
            else
                card = data:toCardResponse().m_card
            end
            if card:isKindOf("SkillCard") then return false end
            if card:getSkillName() ~= "nyarz_danyin" then return false end
            room:setPlayerMark(player, "nyarz_danyin-Clear", 1)
            for _,cc in sgs.qlist(player:getHandcards()) do
                if cc:hasFlag("nyarz_miyunsafe") then
                    room:showCard(player, cc:getEffectiveId())
                end
            end
        end
    end,
    can_trigger = function(self, target)
        return target and target:hasSkill("nyarz_danyin") 
    end,
}

nyarz_zhoushan:addSkill(nyarz_miyun)
nyarz_zhoushan:addSkill(nyarz_miyunmax)
nyarz_zhoushan:addSkill(nyarz_miyunmaxignore)
nyarz_zhoushan:addSkill(nyarz_danyin)
nyarz_zhoushan:addSkill(nyarz_danyinbuff)
extension:insertRelatedSkills("nyarz_miyun","#nyarz_miyunmax")
extension:insertRelatedSkills("nyarz_miyun","#nyarz_miyunmaxignore")
extension:insertRelatedSkills("nyarz_danyin","#nyarz_danyinbuff")

sgs.LoadTranslationTable{
    ["nyarz_zhoushan"] = "群阴·周善",
    ["&nyarz_zhoushan"] = "周善",
    ["#nyarz_zhoushan"] = "荆吴刑天",
    ["designer:nyarz_zhoushan"] = "Nyarz",

    ["nyarz_miyun"] = "密运",
    [":nyarz_miyun"] = "锁定技，每轮游戏开始时，你展示并获得一名其他角色的一张牌，称为“安”。\
    若你的手牌中有“安”，你的手牌上限等于体力上限，“安”不计入你的手牌上限。\
    每轮游戏结束时，你将“安”交给一名其他角色，然后你摸X张牌并弃置手牌至X张（X为你的体力上限）。你可以改为将以此法弃置的牌交给一名其他角色。",
    ["nyarz_miyunsafe"] = "安",
    ["@nyarz_miyun"] = "请获得一名其他角色的一张牌作为“安”",
    ["nyarz_miyun-give"] = "你须将“安”交给一名其他角色",
    ["nyarz_miyun-dis"] = "请弃置%src张手牌",
    ["nyarz_miyun-obtain"] = "你可以将这 %src 张牌交给一名其他角色",
    ["nyarz_danyin"] = "胆迎",
    [":nyarz_danyin"] = "每回合限一次，你可以展示手牌中的“安”，然后视为你使用或打出了一张任意的基本牌。\
    若如此做，本回合中你下次受到伤害时，你弃置“安”。",
    ["@nyarz_danyin"] = "请为【%src】选择目标",

    ["$nyarz_miyun1"] = "夫人夫人，国太病危，请速随我来！",
    ["$nyarz_miyun2"] = "今儿擒住了阿斗，来日必加官进爵。",
    ["$nyarz_danyin1"] = "几百钱的月俸，将军玩什么命呀。",
    ["$nyarz_danyin2"] = "什么动静？哎呦，赵云来了！",
    ["~nyarz_zhoushan"] = "你这黑厮，不讲武德。",
}