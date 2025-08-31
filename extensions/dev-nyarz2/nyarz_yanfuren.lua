-- 严夫人
nyarz_yanfuren = sgs.General(extension, "nyarz_yanfuren", "qun", 3, false, false, false)

nyarz_nifu = sgs.CreateProhibitSkill{
    name = "nyarz_nifu",
    is_prohibited = function(self, from, to, card)
        if card:isKindOf("Slash") or card:isNDTrick() then
            return to:hasSkill(self:objectName()) and (not from:inMyAttackRange(to)) and (from:objectName() ~= to:objectName())
        end
        return false
    end,
}

nyarz_nifu_distance = sgs.CreateDistanceSkill{
    name = "#nyarz_nifu_distance",
    correct_func = function(self, from, to)
        return to:getMark("&nyarz_nifu-SelfClear")
    end,
}

nyarz_nifu_buff = sgs.CreateTriggerSkill{
    name = "#nyarz_nifu_buff",
    events = {sgs.Damaged},
    frequency = sgs.Skill_NotFrequent,
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()
        if player:isAlive() then
            room:sendCompulsoryTriggerLog(player, "nyarz_nifu", true, true)
            room:addPlayerMark(player, "&nyarz_nifu-SelfClear", 1)
        end
    end,
    can_trigger = function(self, target)
        return target and target:hasSkill("nyarz_nifu")
    end,
}

nyarz_channi = sgs.CreateTriggerSkill{
    name = "nyarz_channi",
    events = {sgs.EventPhaseStart,sgs.Damaged},
    frequency = sgs.Skill_NotFrequent,
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()
        if event == sgs.EventPhaseStart then
            if player:getPhase() ~= sgs.Player_Play then return false end
            
            for _,pl in sgs.qlist(room:findPlayersBySkillName(self:objectName())) do
                if player:isDead() then return false end
                if pl:isAlive() then
                    local duel = sgs.Sanguosha:cloneCard("duel", sgs.Card_SuitToBeDecided, -1)
                    duel:setSkillName("_"..self:objectName())
                    local targets = room:getCardTargets(player, duel)

                    if targets:isEmpty() then 
                        duel:deleteLater()
                        return false
                    end

                    local target = room:askForPlayerChosen(pl, targets, self:objectName(), "@nyarz_channi:"..player:getGeneralName(), true, false)
                    if target then
                        local log = sgs.LogMessage()
                        log.type = "#InvokeSkill"
                        log.from = pl
                        log.arg = self:objectName()
                        room:sendLog(log)

                        room:useCard(sgs.CardUseStruct(duel, player, target, false, nil, pl), false)

                        if player:isAlive() and pl:isAlive() and (not pl:isKongcheng()) and player:objectName() ~= pl:objectName() then
                            local n = 1
                            if player:getMark("nyarz_channi_damage-PlayClear") > 0 then
                                n = n + 1
                                room:setPlayerMark(player, "nyarz_channi_damage-PlayClear", 0)
                            end
                            if player:getHandcardNum() < player:getHp() then n = n + 1 end
                            local prompt = string.format("nyarz_channi_give:%s::%s:", player:getGeneralName(), n)
                            local give = room:askForExchange(pl, self:objectName(), 999, n, false, prompt, false)

                            room:giveCard(pl, player, give, self:objectName(), false)
                            -- room:obtainCard(player, give, false)
                            if player:isAlive() and pl:isAlive() and pl:getHandcardNum() < player:getHp() then
                                pl:drawCards(player:getHp() - pl:getHandcardNum(), self:objectName())
                            end
                        end
                    else
                        duel:deleteLater()
                    end
                end
            end
        end
        if event == sgs.Damaged then
            local damage = data:toDamage()
            if damage.card and damage.card:getSkillName() == self:objectName() then
                room:addPlayerMark(player, "nyarz_channi_damage-PlayClear", 1)
            end
        end
    end,
    can_trigger = function(self, target)
        return target ~= nil
    end,
}

nyarz_yanfuren:addSkill(nyarz_nifu)
nyarz_yanfuren:addSkill(nyarz_nifu_distance)
nyarz_yanfuren:addSkill(nyarz_nifu_buff)
nyarz_yanfuren:addSkill(nyarz_channi)
extension:insertRelatedSkills("nyarz_nifu", "#nyarz_nifu_distance")
extension:insertRelatedSkills("nyarz_nifu", "#nyarz_nifu_buff")

sgs.LoadTranslationTable{
    ["nyarz_yanfuren"] = "群阴·严夫人",
    ["&nyarz_yanfuren"] = "严夫人",
    ["#nyarz_yanfuren"] = "水月胧影",
    ["designer:nyarz_yanfuren"] = "Nyarz",

    ["nyarz_nifu"] = "匿伏",
    [":nyarz_nifu"] = "锁定技，攻击范围内不包含你的角色使用【杀】或锦囊牌不能指定你为目标。\
    当你受到伤害后，其他角色与你计算距离+1直到你的回合结束。",
    ["nyarz_channi"] = "谗逆",
    [":nyarz_channi"] = "一名角色的出牌阶段开始时，你可以令其视为对你选择的另一名角色使用了一张【决斗】。\
    若使用【决斗】的角色不为你，你需要交给其至少X+1张手牌，然后将手牌摸至与该角色体力值相同。\
    X为其满足的项数：①因此【决斗】受到伤害；②手牌数小于体力值。",
    ["@nyarz_channi"] = "你可以发动“谗逆”令 %src 视为对你选择的一名角色使用了【决斗】",
    ["nyarz_channi_give"] = "请交给 %src 至少 %arg 张手牌",

    ["$nyarz_nifu1"] = "春风融冷霜，藏冬之柔蓟可以亭亭矣。",
    ["$nyarz_nifu2"] = "君看枯木裹雪霜，春来一一焕荣光！",
    ["$nyarz_channi1"] = "细雨春风语七九，河开燕来芳菲流。",
    ["$nyarz_channi2"] = "莺语燕歌引春风，双瞳剪柳绿意浓。",
    ["~nyarz_yanfuren"] = "春寒料峭，此身不胜寒。",
}
-- AI
--谗逆

sgs.ai_skill_playerchosen.nyarz_channi = function(self, targets)
    local user
    for _,p in sgs.qlist(self.room:getAlivePlayers()) do
        if p:getPhase() == sgs.Player_Play then
            user = p
            break
        end
    end
    if not user then return nil end

    if self:isFriend(user) and self:isWeak(user) then return nil end
    if self:isEnemy(user) then
        if self.player:getHandcardNum() > 2 
        and user:getHandcardNum() < user:getHp() then return nil end
    end

    local enemys = {}
    for _,target in sgs.qlist(targets) do
        if self:isEnemy(target) then
            table.insert(enemys, target)
        end
    end

    if #enemys == 0 then return nil end
    self:sort(enemys, "defense")
    return enemys[1]
end

sgs.ai_skill_discard.nyarz_channi = function(self,max,min)
    local cards = sgs.QList2Table(self.player:getCards("h"))
    self:sortByCardNeed(cards)
    local user
    for _,p in sgs.qlist(self.room:getAlivePlayers()) do
        if p:getPhase() == sgs.Player_Play then
            user = p
            break
        end
    end

    local give = {}
    if user and self:isFriend(user) then
        for _,card in ipairs(cards) do
            table.insert(give, card:getEffectiveId())
        end
        return give
    end
    local need = min
    for _,card in ipairs(cards) do
        table.insert(give, card:getEffectiveId())
        need = need - 1
        if need <= 0 then break end
    end
    return give
end