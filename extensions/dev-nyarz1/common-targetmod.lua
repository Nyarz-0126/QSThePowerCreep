
nyarz_shuangjia_buff = sgs.CreateTargetModSkill{
	name = "#nyarz_shuangjia_buff",
	pattern = ".",
	residue_func = function(self, from, card)
		if from:hasSkill("nyarz_shuangjia")
		and from:getHandcardNum() > from:getPile("nyarz_hujia"):length()*2 then
			return nyarz_max_residue
		end
		return 0
	end,
	distance_limit_func = function(self, from, card)
		if from:hasSkill("nyarz_shuangjia")
		and from:getHandcardNum() > from:getPile("nyarz_hujia"):length()*2 then
			return nyarz_max_distance
		end
		return 0
	end,
}

nyarz_wusheng_buff = sgs.CreateTargetModSkill{
	name = "#nyarz_wusheng_buff",
	residue_func = function(self, from, card)
		if card:hasFlag("nyarz_wusheng") then return nyarz_max_residue end
		return 0
	end,
}

nyarz_xili_buff = sgs.CreateTargetModSkill{
	name = "#nyarz_xili_buff",
	pattern = ".",
	residue_func = function(self, from, card)
		if card:getSkillName() == "nyarz_xili" or card:getSkillName() == "_nyarz_xili" then return 1000 end
		return 0
	end,
	distance_limit_func = function(self, from, card)
		if card:getSkillName() == "nyarz_xili" or card:getSkillName() == "_nyarz_xili" then return 1000 end
		return 0
	end,
}
nyarz_miaojian_buff = sgs.CreateTargetModSkill{
	name = "#nyarz_miaojian_buff",
	residue_func = function(self, from, card)
		if card:getSkillName() == "nyarz_miaojian" then return nyarz_max_residue end
		return 0
	end,
	distance_limit_func = function(self, from, card)
		if card:getSkillName() == "nyarz_miaojian" then return nyarz_max_distance end
		return 0
	end,
}
nyarz_zhiheng_buff = sgs.CreateTargetModSkill{
	name = "#nyarz_zhiheng_buff",
	pattern = "BasicCard,TrickCard",
	residue_func = function(self, from, card)
		if from:getMark("nyarz_zhiheng") < 0 then
			return nyarz_max_residue
		end
		return 0
	end,
	distance_limit_func = function(self, from, card)
		if from:getMark("nyarz_zhiheng") < 0 then
			return nyarz_max_distance
		end
		return 0
	end,
}
nyarz_qiangwuta = sgs.CreateTargetModSkill{
	name = "#exnyarz_qiangwuta",
	pattern = "BasicCard,TrickCard",
	residue_func = function(self, from, card)
		local mark = from:getMark("&nyarz_qiangwu-PlayClear")
		if mark > 0 and card:getNumber() >= mark then
			return nyarz_max_residue
		end
		return 0
	end,
	distance_limit_func = function(self, from, card)
		local mark = from:getMark("&nyarz_qiangwu-PlayClear")
		if mark > 0 and card:getNumber() <= mark then
			return nyarz_max_distance
		end
		return 0
	end,
}
nyarz_tongli_distance = sgs.CreateTargetModSkill{
	name = "#nyarz_tongli_distance",
	pattern = "BasicCard,TrickCard",
	residue_func = function(self, from, card)
		if card:getSkillName() == "nyarz_tongli" then return 1000 end
		return 0
	end,
}

nyarz_duwang_buff = sgs.CreateTargetModSkill{
	name = "#nyarz_duwang_buff",
	pattern = "BasicCard",
	residue_func = function(self, from, card)
		if from:getMark("&nyarz_duwang_nobasic") > 0 then return nyarz_max_residue end
		return 0
	end,
	distance_limit_func = function(self, from, card)
		if from:getMark("&nyarz_duwang_nobasic") > 0 then return nyarz_max_distance end
		return 0
	end,
}
nyarz_yaoyi_buff = sgs.CreateTargetModSkill{
    name = "#nyarz_yaoyi_buff",
    pattern = ".",
    residue_func = function(self, from, card)
        if from:hasFlag("nyarz_yaoyi") then return 1000 end
        return 0
    end,
    distance_limit_func = function(self, from, card)
        if from:hasFlag("nyarz_yaoyi") then return 1000 end
        return 0
    end,
}
nyarz_caixia_buff = sgs.CreateTargetModSkill{
	name = "#nyarz_caixia_buff",
	pattern = ".",
	residue_func = function(self, from, card)
		if from:hasSkill("nyarz_caixia") and from:getMark("nyarz_caixia_nolimit") > 0 then return 1000 end
		return 0
	end,
}

nyarz_pojun_buff = sgs.CreateTargetModSkill{
	name = "#nyarz_pojun_buff",
	residue_func = function(self, from, card)
		if card:getSkillName() == "nyarz_pojun" then return 1000 end
		return 0
	end,
	distance_limit_func = function(self, from, card)
		if card:getSkillName() == "nyarz_pojun" then return 1000 end
		return 0
	end,
}
nyarz_fengyingtarget = sgs.CreateTargetModSkill{
    name = "#nyarz_fengyingtarget",
    residue_func = function(self, from, card)
        if card:getSkillName() == "nyarz_fengying" then return 1000 end
        return 0
    end,
    distance_limit_func = function(self, from, card)
        if card:getSkillName() == "nyarz_fengying" then return 1000 end
        return 0
    end,
}
nyarz_shanjiabuff = sgs.CreateTargetModSkill{
    name = "#nyarz_shanjiabuff",
    residue_func = function(self, from, card)
        if card:getSkillName() == "nyarz_shanjia" then return 1000 end
        return 0
    end,
    distance_limit_func = function(self, from, card)
        if card:getSkillName() == "nyarz_shanjia" then return 1000 end
        return 0
    end,
}

nyarz_tuoyu_distance = sgs.CreateTargetModSkill{
	name = "#nyarz_tuoyu_distance",
	pattern = ".",
	distance_limit_func = function(self, from, card)
		if from:getMark("nyarz_tuoyu_expand") >= 3 then return 1000 end
		return 0
	end,
}
nyarz_jiuchi_target = sgs.CreateTargetModSkill{
	name = "#nyarz_jiuchi_target",
	pattern = "Analeptic",
	residue_func = function(self, from, card) 
		if from:hasSkill("nyarz_jiuchi") then return 1000 end
		return 0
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

nyarz_longnu_buff = sgs.CreateTargetModSkill{
	name = "#nyarz_longnu_buff",
	residue_func = function(self, from, card)
		return from:getMark("nyarz_longnu_slash-PlayClear")
	end,
	distance_limit_func = function(self, from, card)
		if card:getSkillName() == "nyarz_longnu" then return 1000 end
		return 0
	end,
}
nyarz_wuqian_god_buff = sgs.CreateTargetModSkill{
	name = "#nyarz_wuqian_god_buff",
	residue_func = function(self, from, card)
		if card:getSkillName() == "nyarz_wuqian_god" then return 1000 end
		return 0
	end,
}

nyarz_shenji_god = sgs.CreateTargetModSkill{
	name = "nyarz_shenji_god",
	pattern = "Slash,Duel",
	distance_limit_func = function(self, from, card)
		if from:hasSkill("nyarz_shenji_god") then return 1000 end
		return 0
	end,
	extra_target_func = function(self, from, card)
		if from:hasSkill("nyarz_shenji_god") then return 2 end
		return 0
	end,
}
xiaoyifuslash = sgs.CreateTargetModSkill{
    name = "#xiaoyifuslash",
    distance_limit_func = function(self, from, card)
        if card:getSkillName() == "xiaoyizi" then return 1000 end
        return 0
    end,
}
nyarz_tongwei_dis = sgs.CreateTargetModSkill{
	name = "#nyarz_tongwei_dis",
	pattern = ".",
	distance_limit_func = function(self, from, card)
		if card:getSkillName() == "nyarz_tongwei" then return 1000 end
		return 0
	end,
}

nyarz_shajve_buff = sgs.CreateTargetModSkill{
	name = "#nyarz_shajve_buff",
	residue_func = function(self, from, card)
		if from:hasFlag("nyarz_shajve") then return 1000 end
		return 0
	end,
	distance_limit_func = function(self, from, card)
		if from:hasFlag("nyarz_shajve") then return 1000 end
		return 0
	end,
}

nyarz_funing_buff = sgs.CreateTargetModSkill{
	name = "#nyarz_funing_buff",
	distance_limit_func = function(self, from, card)
		if from:hasSkill("nyarz_funing") then return 1000 end
		return 0
	end,
}

nyarz_ronghuo_mou_buff = sgs.CreateTargetModSkill{
	name = "#nyarz_ronghuo_mou_buff",
	residue_func = function(self, from, card)
		if card:hasFlag("nyarz_ronghuo_mou") then return 1000 end
		return 0
	end,
}


nyarz_yingmou_mou_buff = sgs.CreateTargetModSkill{
	name = "#nyarz_yingmou_mou_buff",
	pattern = ".",
	residue_func = function(self, from, card)
		if from and from:hasFlag("nyarz_yingmou_mou") then return 1000 end
		return 0
	end,
}