-- 神司马懿
nyarz_simayi_god = sgs.General(extension, "nyarz_simayi_god", "god", 4, true, false, false)

nyarz_renjie = sgs.CreateTriggerSkill
{
    name = "nyarz_renjie",
    events = {sgs.CardsMoveOneTime,sgs.Damaged,sgs.GameStart},
    frequency = sgs.Skill_Compulsory,
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()
        if event == sgs.CardsMoveOneTime then
            local move = data:toMoveOneTime()
            if move.from and (move.from:objectName() == player:objectName())
                    and (bit32.band(move.reason.m_reason, sgs.CardMoveReason_S_MASK_BASIC_REASON) == sgs.CardMoveReason_S_REASON_DISCARD) then
                local n = move.card_ids:length()
                if n > 0 then
                    room:sendCompulsoryTriggerLog(player, "nyarz_renjie")
                    room:broadcastSkillInvoke("nyarz_renjie")
                    room:setPlayerMark(player, "&spren", player:getMark("&spren")+n)
                end
            end
        elseif event == sgs.Damaged then
            local damage = data:toDamage()
            room:sendCompulsoryTriggerLog(player, "nyarz_renjie")
            room:broadcastSkillInvoke("nyarz_renjie")
            room:setPlayerMark(player, "&spren", player:getMark("&spren")+damage.damage)
        elseif event == sgs.GameStart then
            room:sendCompulsoryTriggerLog(player, "nyarz_renjie")
            room:broadcastSkillInvoke("nyarz_renjie")
            room:setPlayerMark(player, "&spren", player:getMark("&spren")+1)
        end
    end,
    can_trigger = function(self, target)
        return target and target:hasSkill(self:objectName()) and target:isAlive()
    end,
}

nyarz_lianpo = sgs.CreateTriggerSkill{
    name = "nyarz_lianpo",
    events = {sgs.Death,sgs.EventPhaseStart},
    frequency = sgs.Skill_Compulsory,
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()
        if event == sgs.Death then
            local death = data:toDeath()
            if death.who:getMark("nyarz_lianpotrigger") > 0 then return false end
            local killer
            if death.damage then
                killer = death.damage.from
            else
                killer = nil
            end
            if killer and killer:hasSkill(self:objectName()) and killer:isAlive() then
                room:setPlayerMark(death.who, "nyarz_lianpotrigger", 1)
                room:setPlayerMark(killer, "nyarz_lianpo", 1)
                room:sendCompulsoryTriggerLog(killer, self:objectName())
                room:broadcastSkillInvoke(self:objectName())
                local skills = {}
                local skilllist = death.who:getVisibleSkillList()
                for _,skill in sgs.qlist(skilllist) do
                    if (not skill:isAttachedLordSkill()) and (not player:hasSkill(skill:objectName())) then
                        table.insert(skills,skill:objectName())
                    end
                end
                table.insert(skills,"redr")
                local choice = room:askForChoice(killer, self:objectName(), table.concat(skills,"+"))
                if choice == "redr" then
                    if killer:isWounded() then
                        local rec = sgs.RecoverStruct(killer, nil, 1)
                        room:recover(killer, rec)
                    end
                    killer:drawCards(2)
                else
                    room:acquireSkill(killer, choice, true)
                end
            end
        end
        if event == sgs.EventPhaseStart then
            if player:getPhase() ~= sgs.Player_NotActive then return false end
            for _,p in sgs.qlist(room:getAlivePlayers()) do
                if p:getMark("nyarz_lianpo") > 0 then
                    room:sendCompulsoryTriggerLog(p, self:objectName())
                    room:broadcastSkillInvoke(self:objectName())
                    room:setPlayerMark(p, "nyarz_lianpo", 0)
                    local log = sgs.LogMessage()
                    log.type = "$nyarz_lianpoturn"
                    log.arg = p:getGeneralName()
                    log.arg2 = self:objectName()
                    room:sendLog(log)

                    p:drawCards(3)
                    p:gainAnExtraTurn()
                    break
                end
            end
        end
    end,
    can_trigger = function(self, target)
        return target 
    end,
}

nyarz_baiyin = sgs.CreateTriggerSkill{
    name = "nyarz_baiyin",
    events = {sgs.EventPhaseStart},
    frequency = sgs.Skill_Wake,
    waked_skills = "nyarz_jilve",
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()
        room:setPlayerMark(player, "nyarz_baiyin", 1)
        room:sendCompulsoryTriggerLog(player, self:objectName())
        room:broadcastSkillInvoke(self:objectName())
        room:loseMaxHp(player, 1)
        room:setPlayerMark(player, "&spren", player:getMark("&spren")+2)
        room:acquireSkill(player, "nyarz_jilve", true)
        if player:getJudgingArea():length() > 0 then
            local card = room:askForCardChosen(player, player, "j", self:objectName())
            room:throwCard(card, nil, player)
        end
    end,
    can_trigger = function(self, target)
        return target and target:hasSkill(self:objectName()) 
        and (target:getPhase() == sgs.Player_Start or target:getPhase() == sgs.Player_Finish) and target:getMark("&spren") >= 4 and target:getMark("nyarz_baiyin") == 0
    end,
}

nyarz_jilve = sgs.CreateZeroCardViewAsSkill
{
    name = "nyarz_jilve",
    view_as = function(self,cards)
        return nyarz_jilveCard:clone()
    end,
    enabled_at_play = function(self, player)
        return (not player:hasUsed("#nyarz_jilve")) and player:getMark("&spren") > 0
    end,
} 

nyarz_jilveCard = sgs.CreateSkillCard
{
    name = "nyarz_jilve",
    target_fixed = true,
    on_use = function(self, room, source, targets)
        local room = source:getRoom()
        local names = {}
        local n = source:getMaxHp()
        local get = sgs.Sanguosha:cloneCard("jink", sgs.Card_SuitToBeDecided, -1)
        for _,id in sgs.qlist(room:getDrawPile()) do
            local card = sgs.Sanguosha:getCard(id)
            if card:isKindOf("TrickCard") and (not table.contains(names,card:objectName())) then
                get:addSubcard(card)
                table.insert(names,card:objectName())
                n = n - 1
            end
            if n <= 0 then break end
        end
        room:obtainCard(source, get, false)
        get:deleteLater()
        room:setPlayerMark(source, "&spren", source:getMark("&spren")-1)
    end,
}

nyarz_jilvere = sgs.CreateTriggerSkill
{
    name = "#nyarz_jilvere",
    events = {sgs.AskForRetrial},
    frequency = sgs.Skill_NotFrequent,
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()
        if event == sgs.AskForRetrial then
            local judge = data:toJudge()

            local tag = sgs.QVariant()
            tag:setValue(judge)
            player:setTag("nyarz_jilvejudge", tag)
            room:setPlayerMark(player, "nyarz_jilvejudge", 1)

            if not room:askForSkillInvoke(player, "nyarz_jilve", sgs.QVariant("retrial")) then 
                room:setPlayerMark(player, "nyarz_jilvejudge", 0)
                return false 
            end
            room:setPlayerMark(player, "nyarz_jilvejudge", 0)

            room:broadcastSkillInvoke("nyarz_jilve",2)
            room:setPlayerMark(player, "&spren", player:getMark("&spren")-1)
            local suits = "spade+club+diamond+heart"
            local suit = room:askForChoice(player, "nyarz_jilve", suits)
            local numbers = {}
            for i = 1, 13, 1 do
                table.insert(numbers,string.format("%d",i))
            end
            local number = room:askForChoice(player, "nyarz_jilve", table.concat(numbers,"+"))
            for i = 1, 13, 1 do
                if number == string.format("%d",i) then
                    number = i
                    break
                end
            end

            local new_card = sgs.Sanguosha:getWrappedCard(judge.card:getEffectiveId())
            new_card:setSkillName("nyarz_jilve")
            new_card:setNumber(number)
            new_card:setModified(true)
            new_card:deleteLater()
            if suit == "spade" then
                new_card:setSuit(sgs.Card_Spade)
            elseif suit == "club" then
                new_card:setSuit(sgs.Card_Club)
            elseif suit == "diamond" then
                new_card:setSuit(sgs.Card_Diamond)
            elseif suit == "heart" then
                new_card:setSuit(sgs.Card_Heart)
            end
            local log = sgs.LogMessage()
            log.type = "$nyarz_jilvere"
            log.arg = player:getGeneralName()
            log.arg2 = "nyarz_jilve"
            log.arg3 = new_card:objectName()
            log.arg4 = new_card:getSuitString().."_char"
            log.arg5 = new_card:getNumber()
            room:sendLog(log)
            room:broadcastUpdateCard(room:getAllPlayers(true), judge.card:getEffectiveId(), new_card)
            judge:updateResult()
        end
    end,
    can_trigger = function(self, target)
        return target and target:hasSkill("nyarz_jilve") and target:getMark("&spren") > 0
    end,
}

nyarz_jilveda = sgs.CreateTriggerSkill{
    name = "#nyarz_jilveda",
    events = {sgs.Damaged},
    frequency = sgs.Skill_NotFrequent,
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()
        local target = room:askForPlayerChosen(player, room:getOtherPlayers(player), "nyarz_jilve", "nyarz_jilvedamaged", true, true)
        if not target then return false end
        room:setPlayerMark(player, "&spren", player:getMark("&spren")-1)
        room:broadcastSkillInvoke("nyarz_jilve",3)
        player:drawCards(3)
        local give = room:askForExchange(player, "nyarz_jilve", 1, 1, false, "nyarz_jilvegive:"..target:getGeneralName(), false)
        target:obtainCard(give, false)
        target:turnOver()
    end,
    can_trigger = function(self, target)
        return target and target:hasSkill("nyarz_jilve") and target:getMark("&spren") > 0
    end,
}

nyarz_jilvedea = sgs.CreateTriggerSkill{
    name = "#nyarz_jilvedea",
    events = {sgs.EnterDying,sgs.AskForPeaches},
    frequency = sgs.Skill_NotFrequent,
    priority = 4,
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()
        if event == sgs.EnterDying then
            local dying = data:toDying()
            if dying.who:getMark("nyarz_jilvedeath-Clear") > 0 then return false end
            for _,p in sgs.qlist(room:getAlivePlayers()) do
                if p:hasSkill("nyarz_jilve") and p:getMark("&spren") > 0 then
                    local prompt = string.format("peach:%s:",dying.who:getGeneralName())
                    if room:askForSkillInvoke(p, "nyarz_jilve", sgs.QVariant(prompt)) then
                        room:broadcastSkillInvoke("nyarz_jilve",4)
                        room:setPlayerMark(p, "&spren", p:getMark("&spren")-1)
                        room:setPlayerMark(dying.who, "nyarz_jilvedeath-Clear", 1)

                        local log = sgs.LogMessage()
                        log.type = "$nyarz_jilvedea"
                        log.arg = dying.who:getGeneralName()
                        room:sendLog(log)

                        break
                    end
                end
            end
        end
        if event == sgs.AskForPeaches then
            local dying = data:toDying()
            if dying.who:getMark("nyarz_jilvedeath-Clear") > 0 and player:objectName() ~= dying.who:objectName() then
                return true
            end
        end
    end,
    can_trigger = function(self, target)
        return target
    end,
}

nyarz_jilvepr = sgs.CreateProhibitSkill{
    name = "#nyarz_jilvepr",
    is_prohibited = function(self, from, to, card)
        return to:getMark("nyarz_jilvedeath-Clear") > 0 and card:objectName() == "peach" and from:objectName() ~= to:objectName()
    end,
}

nyarz_simayi_god:addSkill(nyarz_renjie)
nyarz_simayi_god:addSkill(nyarz_lianpo)
nyarz_simayi_god:addSkill(nyarz_baiyin)
extension:insertRelatedSkills("nyarz_jilve","#nyarz_jilvere")
extension:insertRelatedSkills("nyarz_jilve","#nyarz_jilveda")
extension:insertRelatedSkills("nyarz_jilve","#nyarz_jilvedea")
extension:insertRelatedSkills("nyarz_jilve","#nyarz_jilvepr")
if not sgs.Sanguosha:getSkill("nyarz_jilve") then skills:append(nyarz_jilve) end
if not sgs.Sanguosha:getSkill("#nyarz_jilvere") then skills:append(nyarz_jilvere) end
if not sgs.Sanguosha:getSkill("#nyarz_jilveda") then skills:append(nyarz_jilveda) end
if not sgs.Sanguosha:getSkill("#nyarz_jilvedea") then skills:append(nyarz_jilvedea) end
if not sgs.Sanguosha:getSkill("#nyarz_jilvepr") then skills:append(nyarz_jilvepr) end

sgs.LoadTranslationTable{
    ["nyarz_simayi_god"] = "群阴·神司马懿",
    ["#nyarz_simayi_god"] = "三分归晋",
    ["&nyarz_simayi_god"] = "司马懿",
    ["designer:nyarz_simayi_god"] = "Nyarz",

    ["nyarz_renjie"] = "忍戒",
    [":nyarz_renjie"] = "锁定技，游戏开始时、你受到1点伤害后、你因弃置失去1张牌后,你获得1枚“忍”。",
    ["spren"] = "忍",
    ["nyarz_lianpo"] = "连破",
    [":nyarz_lianpo"] = "锁定技，在你杀死一名角色后，你可以获得其一个技能或回复一点体力并摸2张牌。\
    一名角色的回合结束时，若你于此回合内杀死过角色，你摸3张牌并执行一个额外回合。",
    ["$nyarz_lianpoturn"] = "%arg 因 %arg2 的效果将获得一个额外的回合。",
    ["nyarz_lianpo:redr"] = "回复1点体力并摸2张牌",
    ["nyarz_baiyin"] = "拜印",
    [":nyarz_baiyin"] = "觉醒技，准备阶段或结束阶段，若你有至少四枚“忍”，你减1点体力上限并获得“极略”,然后你获得2枚“忍”。若你的判定区有牌，你可以弃置其中一张。",
    ["nyarz_jilve"] = "极略",
    [":nyarz_jilve"] = "你可以于以下时机弃置1枚“忍”并执行对应效果：\
    ①出牌阶段限一次，从牌堆中获得X张不同的锦囊牌。（X为你的体力上限）\
    ②一张判定牌生效前，将判定结果修改为任意花色和点数。\
    ③受到伤害后，摸3张牌并交给一名其他角色1张手牌，令该角色翻面。\
    ④一名角色进入濒死状态后，令其本回合不能成为其他角色使用【桃】的目标",
    ["nyarz_jilve:retrial"] = "你可以发动“极略”修改此次判定结果",
    ["nyarz_jilvedamaged"] = "你可以摸3张牌并交给一名其他角色1张手牌，令该角色翻面",
    ["$nyarz_jilvere"] = "%arg 发动 %arg2 将判定结果修改为了 %arg3 [%arg4%arg5]。",
    ["nyarz_jilvegive"] = "请选择你要交给%src的手牌",
    ["nyarz_jilve:peach"] = "你可以弃置一枚“忍”并令%src本回合中不能成为其他角色使用【桃】的目标",
    ["$nyarz_jilvedea"] = "%arg 本回合中不能成为其他角色使用【桃】的目标。",

    ["$nyarz_renjie1"] = "忍戒",
    ["$nyarz_renjie2"] = "忍戒",
    ["$nyarz_lianpo1"] = "连破",
    ["$nyarz_lianpo2"] = "连破",
    ["$nyarz_baiyin1"] = "拜印",
    ["$nyarz_baiyin2"] = "拜印",
    ["$nyarz_jilve1"] = "极略",
    ["$nyarz_jilve2"] = "极略",
    ["$nyarz_jilve3"] = "极略",
    ["$nyarz_jilve4"] = "极略",
    ["~nyarz_simayi_god"] = "群阴·神司马懿",
}