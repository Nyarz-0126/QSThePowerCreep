-- 袁谭袁尚
nyarz_eryuan = sgs.General(extension, "nyarz_eryuan", "qun", 4, true, false, false)

nyarz_neifa = sgs.CreateTriggerSkill{
    name = "nyarz_neifa",
    events = {sgs.EventPhaseStart},
    frequency = sgs.Skill_Compulsory,
    on_trigger = function(self, event, player, data)
        local room = player:getRoom()
        local targets = sgs.SPlayerList()
        local cancancel = true
        local prompt
        if player:hasSkill(self:objectName()) then
            cancancel = false
            for _,p in sgs.qlist(room:getAlivePlayers()) do
                if not p:isAllNude() then
                    targets:append(p)
                end
            end
            prompt = "nyarz_neifamust"
        elseif player:getMark("&nyarz_neifa") > 0 then
            for _,p in sgs.qlist(room:getAlivePlayers()) do
                if (not p:isAllNude()) and ((p:getMark("&nyarz_neifa") > 0) or p:hasSkill(self:objectName())) then
                    targets:append(p)
                end
            end
            prompt = "nyarz_neifacan"
        end
        if targets:length() == 0 then return false end
        local target = room:askForPlayerChosen(player, targets, self:objectName(), prompt, cancancel, true)
        if target then
            room:broadcastSkillInvoke(self:objectName())
            room:setPlayerMark(target, "&nyarz_neifa", 1)
            local card = room:askForCardChosen(player, target, "hej", self:objectName())
            room:throwCard(card, nil, player)
            player:drawCards(2)
        end
    end,
    can_trigger = function(self, target)
        return target and target:getPhase() == sgs.Player_Start and (target:hasSkill(self:objectName()) or target:getMark("&nyarz_neifa") > 0)
    end,
}

nyarz_eryuan:addSkill(nyarz_neifa)

sgs.LoadTranslationTable{
    ["nyarz_eryuan"] = "群阴·袁谭袁尚",
    ["&nyarz_eryuan"] = "袁谭袁尚",
    ["#nyarz_eryuan"] = "兄弟阋墙",
    ["designer:nyarz_eryuan"] = "Nyarz",

    ["nyarz_neifa"] = "内伐",
    [":nyarz_neifa"] = "锁定技，准备阶段，你弃置一名角色区域内的一张牌，然后你摸两张牌。\
    因此失去过区域内的牌的其他角色的准备阶段，该角色可以也如此做（此时目标只能为你或因此失去过区域内的牌的角色）。",
    ["nyarz_neifamust"] = "请弃置一名角色区域内的一张牌",
    ["nyarz_neifacan"] = "你可以发动“内伐”弃置一名特定角色区域内的一张牌。",

    ["$nyarz_neifa1"] = "内伐",
    ["$nyarz_neifa2"] = "内伐",
    ["~nyarz_eryuan"] = "群阴·袁谭袁尚",
}