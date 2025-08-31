



-- 要合并的源文件列表
local input_files = {
    "dev-nyarz1/common-start.lua",
	-- "dev-nyarz1/nyarz_bailingyun.lua", -- B
	-- "dev-nyarz1/nyarz_baosanniang.lua", -- S镇南
	-- "dev-nyarz1/nyarz_caiwenji_yue.lua", -- S霜笳 过牌连杀
	-- "dev-nyarz1/nyarz_caohua.lua",
	-- "dev-nyarz1/nyarz_caojinyu.lua",
	-- "dev-nyarz1/nyarz_caojinyusp.lua", -- S隅泣 别人买血我过牌
	-- "dev-nyarz1/nyarz_caoxian.lua",
	-- "dev-nyarz1/nyarz_caoying.lua",
	-- "dev-nyarz1/nyarz_diaochan.lua",
	-- "dev-nyarz1/nyarz_huaman.lua",
	-- "dev-nyarz1/nyarz_luyi.lua",
	-- "dev-nyarz1/nyarz_daqiao.lua",
	-- "dev-nyarz1/nyarz_xiaoqiao.lua",
	-- "dev-nyarz1/nyarz_sunhanhua.lua", 		-- A妙剑冲虚 击杀必死
	-- "dev-nyarz1/nyarz_tangji.lua", 			-- A抗歌 辅助
	-- "dev-nyarz1/nyarz_tengfanglan.lua", 	-- A落宠 弃置目标牌
	-- "dev-nyarz1/nyarz_wanniang.lua", 		-- A枕戈 Buff
	-- "dev-nyarz1/nyarz_xiahoushi.lua",
	-- "dev-nyarz1/nyarz_xiahouzie.lua",
	-- "dev-nyarz1/nyarz_xvelingyun.lua", -- 霞泪 红牌怪
	-- "dev-nyarz1/nyarz_yanfuren.lua",
	-- "dev-nyarz1/nyarz_zhaoe.lua", -- S 言誓控血 刃仇无限杀
	-- "dev-nyarz1/nyarz_zhangcunhua.lua",
	-- "dev-nyarz1/nyarz_zhangxingcai.lua", -- A
	-- "dev-nyarz1/nyarz_zhangxuan.lua", -- S同礼 重复结算
	-- "dev-nyarz1/nyarz_zhangyao.lua", -- A怨语 限制目标
	-- "dev-nyarz1/nyarz_zhongyan.lua",
	-- "dev-nyarz1/nyarz_zhugeguo.lua",

	-- -- "src-nyarz/nyarz_caochong.lua", -- A
	-- -- "src-nyarz/nyarz_caopi.lua", -- S行殇放逐
	-- -- "src-nyarz/nyarz_caoren.lua", -- A据守 
	-- -- "src-nyarz/nyarz_zhaozhi.lua",
	-- -- "src-nyarz/nyarz_zhugeliang_god.lua",
	-- -- "src-nyarz/nyarz_zhugeliang_wu.lua",


	-- "dev-nyarz2/nyarz_dengai_god.lua",
	-- "dev-nyarz2/nyarz_dianwei.lua",
	-- -- "dev-nyarz2/nyarz_dianwei_god.lua",
	-- "dev-nyarz2/nyarz_dongzhuo.lua",
	-- "dev-nyarz2/nyarz_duyu.lua",
	-- "dev-nyarz2/nyarz_guanyu.lua", -- 武圣义绝
	-- "dev-nyarz2/nyarz_guojia.lua",
	-- "dev-nyarz2/nyarz_hanfu.lua",
	-- "dev-nyarz2/nyarz_jianggan.lua",
	-- "dev-nyarz2/nyarz_jushou.lua",
	-- "dev-nyarz2/nyarz_lidian.lua",
	-- "dev-nyarz2/nyarz_lingtong.lua",
	-- "dev-nyarz2/nyarz_liru.lua",
	-- "dev-nyarz2/nyarz_liuba.lua",
	-- "dev-nyarz2/nyarz_liubei.lua",
	-- "dev-nyarz2/nyarz_liuchen.lua",
	-- "dev-nyarz2/nyarz_liuzan.lua",
	-- "dev-nyarz2/nyarz_longfeng.lua",
	-- "dev-nyarz2/nyarz_lusu_mou.lua",
	-- "dev-nyarz2/nyarz_luxun.lua",
	-- "dev-nyarz2/nyarz_luxun_wu.lua",
	-- "dev-nyarz2/nyarz_lvfan.lua",
	-- "dev-nyarz2/nyarz_lvbu_god.lua",
	-- "dev-nyarz2/nyarz_shenzhaoyun.lua",
	-- "dev-nyarz2/nyarz_simafang.lua",
	-- "dev-nyarz2/nyarz_sunquan_dian.lua",
	-- "dev-nyarz2/nyarz_sunyi.lua",
	-- "dev-nyarz2/nyarz_wanglang.lua",
	-- "dev-nyarz2/nyarz_xiahoumao.lua",
	-- "dev-nyarz2/nyarz_xiahouyuan.lua",
	-- "dev-nyarz2/nyarz_xujing.lua",
	-- "dev-nyarz2/nyarz_xurong.lua",
	-- "dev-nyarz2/nyarz_xusheng.lua",
	-- "dev-nyarz2/nyarz_yangyi.lua",
	-- -- "dev-nyarz2/nyarz_yuanshao.lua",
	-- -- "dev-nyarz2/nyarz_yuanshu.lua",
	-- -- "dev-nyarz2/nyarz_zhangfei.lua",
	-- "dev-nyarz2/nyarz_zhanghua.lua",
	-- -- "dev-nyarz2/nyarz_zhangjiao.lua",
	-- "dev-nyarz2/nyarz_zhangrang.lua",
	-- "dev-nyarz2/nyarz_zhangzhi.lua",
	-- "dev-nyarz2/nyarz_zhaoyan.lua",
	-- "dev-nyarz2/nyarz_zhaoyun.lua",
	-- "dev-nyarz2/nyarz_zhouyu_mou.lua",
	-- "dev-nyarz2/nyarz_zhugejin.lua",
	-- "dev-nyarz2/nyarz_zhujun.lua",
	-- -- "dev-nyarz2/nyarz_zuoci.lua",

	-- "dev-nyarz3/nyarz_caocao.lua",
	-- "dev-nyarz3/nyarz_caocao_god.lua", -- A
 	-- "dev-nyarz3/nyarz_caochun.lua", -- A
	-- "dev-nyarz3/nyarz_eryuan.lua", -- C
	-- "dev-nyarz3/nyarz_ganning_god.lua", -- B
	-- "dev-nyarz3/nyarz_huangzhong.lua", -- 烈弓 刀刀暴击
	-- -- "dev-nyarz3/nyarz_huangzhong_god.lua",
	-- -- "dev-nyarz3/nyarz_huaxin.lua",
	-- "dev-nyarz3/nyarz_jiangwei_god.lua",
	-- "dev-nyarz3/nyarz_litong.lua",
	-- -- "dev-nyarz3/nyarz_liubei_god.lua",
	-- "dev-nyarz3/nyarz_liubian.lua",
	-- "dev-nyarz3/nyarz_liuyan.lua",
	-- -- "dev-nyarz3/nyarz_liuzhan.lua",
	-- "dev-nyarz3/nyarz_lvbu_xiao.lua",
	-- "dev-nyarz3/nyarz_lvmeng_god.lua",
	-- "dev-nyarz3/nyarz_machao.lua", -- S铁骑 无视防御
	-- "dev-nyarz3/nyarz_qinlang.lua",
	-- "dev-nyarz3/nyarz_simayi.lua",
	-- "dev-nyarz3/nyarz_simayi_god.lua",
	-- "dev-nyarz3/nyarz_sunce.lua",
	-- "dev-nyarz3/nyarz_sunquan.lua",
	-- "dev-nyarz3/nyarz_wangji.lua",
	-- -- "dev-nyarz3/nyarz_xushao.lua",
	-- "dev-nyarz3/nyarz_yangbiao.lua",
	-- "dev-nyarz3/nyarz_zhangliang.lua",
	-- "dev-nyarz3/nyarz_zhangliao_god.lua",
	-- -- "dev-nyarz3/nyarz_zhaoyun_god.lua",
	-- "dev-nyarz3/nyarz_zhonghui.lua",
	-- "dev-nyarz3/nyarz_zhonghui_zu.lua",
	-- "dev-nyarz3/nyarz_zhoushan.lua",
	-- "dev-nyarz3/nyarz_zhouxuan.lua", 
    -- "dev-nyarz1/common-end.lua",
}


for _, dir in ipairs({"dev-nyarz1","dev-nyarz2","dev-nyarz3"}) do
	for _, script in ipairs(sgs.GetFileNames("extensions/"..dir)) do
		if not string.find(script, "common") then
			table.insert(input_files, dir.."/"..script)
		end
	end
end
table.insert(input_files, "dev-nyarz1/common-end.lua")

if not io.open("extensions/packnyarz.lua", "r") then
	local outfile = io.open("extensions/packnyarz.lua", "w")
	local outai = io.open("lua/ai/nyarz-ai.lua", "w")
	if outfile and outai then
		-- 遍历输入文件
		for _, filename in ipairs(input_files) do
		    local infile = io.open("extensions/"..filename, "r")
		    if infile then
		        local content = infile:read("*a"):split("\n--- AI\n")  -- 读取整个文件内容
		        infile:close()
		        if content[1] then
		        	outfile:write(content[1] .. "\n")
		        end
		        if content[2] then
		        	outai:write(content[2] .. "\n")
		        end
		    else
		        outfile:write("-- 无法打开文件: " .. filename .. "\n\n")
		    end
		end
		outfile:close()
	end
end



-- nybaosanniang nyarz_baosanniang
-- nywuniang nyarz_wuniang
-- nyxushen nyarz_xushen
-- nyzhennan nyarz_zhennan
-- nycaojinyu nyarz_caojinyu
-- nyyuqi nyarz_yuqi
-- nyshanshen nyarz_shanshen
-- nyxianjing nyarz_xianjing
-- nydaqiao nyarz_daqiao
-- nyguose nyarz_guose
-- nyliuli nyarz_liuli
-- nydiaochan nyarz_diaochan 
-- nybiyue nyarz_biyue
-- nylijian nyarz_lijian
-- nyhuaman nyarz_huaman
-- nymansi nyarz_mansi
-- nyshouying nyarz_shouying
-- nyzhanyuan nyarz_zhanyuan
-- nyxili nyarz_xili
-- nyshunhanhua nyarz_sunhanhua
-- nymiaojian nyarz_miaojian
-- nylianhua nyarz_lianhua
-- nychongxu nyarz_chongxu
-- nytangji nyarz_tangji
-- nykangge nyarz_kangge
-- nyjielie nyarz_jielie
-- ny_tengfanglan nyarz_tengfanglan
-- ny_luochong nyarz_luochong
-- ny_aichen nyarz_aichen
-- ny_wanniangz nyarz_wanniang
-- ny_zhenge nyarz_zhenge
-- ny_xinghan nyarz_xinghan
-- ny_xiahoushi nyarz_xiahoushi
-- ny_qiaoshi nyarz_qiaoshi
-- ny_yanyu nyarz_yanyu
-- nyxiahouzie nyarz_xiahouzie
-- nyduoren nyarz_duoren
-- nyxuechang nyarz_xuechang
-- ny_yanfuren nyarz_yanfuren 
-- ny_nifu nyarz_nifu
-- ny_channi nyarz_channi
-- nymusiccaiwenji nyarz_caiwenji_yue
-- nyshuangjia nyarz_shuangjia
-- nybeifen nyarz_beifen
-- nyzhugeguo nyarz_zhugeguo
-- nyqirang nyarz_qirang
-- nydengxian nyarz_dengxian
-- nyjinghong nyarz_jinghong
-- nyzhangyao nyarz_zhangyao
-- nyxiyan nyarz_xiyan
-- nyyuanyu nyarz_yuanyu
-- nytongli nyarz_tongli
-- nyshezhang nyarz_shezhang
-- nyzhangxuan nyarz_zhangxuan
-- spcaojinyu nyarz_caojinyusp
-- spyuqi nyarz_spyuqi
-- spshanshen nyarz_spshanshen
-- spxianjin nyarz_spxianjin
-- jixiaoqiao nyarz_xiaoqiao
-- shaoyan nyarz_shaoyan
-- jitongxin nyarz_tongxin
-- exzhangxingcai nyarz_zhangxingcai
-- shenxianex nyarz_shenxian
-- exqiangwu nyarz_qiangwu
-- exzhangcunhua nyarz_zhangchunhua
-- exjueqing nyarz_jueqing
-- exshangshi nyarz_shangshi
-- zhaoe nyarz_zhaoe
-- yanshi nyarz_yanshi
-- renchou nyarz_renchou


-- xsxingshang nyarz_xingshang
-- xsfangzu nyarz_fangzu
-- xssongwei nyarz_songwei
-- xscaopi nyarz_caopi
-- jsjushou nyarz_jushou
-- jsjiewei nyarz_jiewei
-- jscaoren nyarz_caoren
-- bnbenghuai nyarz_benghuai
-- bnbaonve nyarz_baonve
-- bnhengzheng nyarz_hengzheng
-- bnjiuchi nyarz_jiuchi
-- bndongzhuo nyarz_dongzhuo
-- nyarz_lidian_plus nyarz_lidian
-- ny_zhanjue_diy nyarz_zhanjue_diy
-- ny_qingwang_diy nyarz_qingwang_diy
-- ny_liuchen_diy nyarz_liuchen_diy
-- gsgushe nyarz_gushe
-- gsjici nyarz_jici
-- gswanglang nyarz_wanglang
-- mjmengjie nyarz_mengjie
-- mjtongguan nyarz_tongguan
-- mjzhaozhi nyarz_zhaozhi
-- jxyangjie nyarz_yangjie
-- jxjuxiang nyarz_juxiang
-- jxhoulu nyarz_houlu
-- jxzhujun nyarz_zhujun
-- ty_tuoyu nyarz_tuoyu
-- ty_xianjin nyarz_xianjin
-- tyqijin nyarz_qijin
-- tycuixin nyarz_cuixin
-- tyshendengai nyarz_dengai_god
-- jjjuanjia nyarz_juanjia
-- jjqiexie nyarz_qiexie
-- jjcuijue nyarz_cuijue
-- jjshendianwei nyarz_dianwei_god
-- jjxiahouyuan nyarz_xiahouyuan
-- jjjijin nyarz_jijin
-- ny_second_dingcuo nyarz_dingcuo
-- ny_second_juanxia nyarz_juanxia
-- ny_second_yangyi nyarz_yangyi

 

-- Dcaocao nyarz_caocao
-- Ghuangzhong nyarz_huangzhong_god
-- Dliuyan nyarz_liuyan
-- Dwangji nyarz_wangji
-- Godganning nyarz_ganning_god
-- Diyliuzhan nyarz_liuzhan
-- exzhangliang nyarz_zhangliang
-- godlvmeng nyarz_lvmeng_god
-- exlitong nyarz_litong
-- godzhaoyun nyarz_zhaoyun_god
-- excaochong nyarz_caochong
-- exzhonghui nyarz_zhonghui
-- dliubian nyarz_liubian
-- spsunquan nyarz_sunquan
-- dhuaxin nyarz_huaxin
-- xushaoex nyarz_xushao
-- spzhangliao nyarz_zhangliao_god
-- spsunce nyarz_sunce
-- spsimayi nyarz_simayi_god
-- spshenjiangwei nyarz_jiangwei_god
-- zhoushand nyarz_zhoushan
-- spqinlang nyarz_qinlang
-- hfsimayi nyarz_simayi
-- dyangbiao nyarz_yangbiao
-- dwzhugeliang nyarz_zhugeliang_wu
-- dmzhouxuan nyarz_zhouxuan
-- godliubei nyarz_liubei_god
-- xiaolvbu nyarz_lvbu_xiao
-- doubleO nyarz_eryuan
-- wwcaocao nyarz_caocao_god
-- jfwolong nyarz_zhugeliang_god
-- xrcaocun nyarz_caochun
-- cqmachao nyarz_machao
-- yzzhonghui nyarz_zhonghui_zu
-- lghuangzhong nyarz_huangzhong

-- Djianxiong jianxiong
-- Dzhishi zhishi
-- wwxionglve xionglve
-- wwguixin guixin
-- exchengxiang chengxiang
-- exrenxin renxin
-- xrxiaorui xiaorui
-- xrshanjia shanjia
-- doubleneifa neifa
-- Godjieying jieying
-- Godpoxi poxi
-- dxibin xibin
-- dwanggui wanggui
-- sptianren tianren
-- sppingxiang pingxiang
-- spjiufa jiufa
-- extuifeng tuifeng
-- godlongnu longnu
-- godjieyin jieyin
-- xuzun xuzun
-- dyuyuan yuyuan
-- Dtushe tushe
-- Dlimu limu
-- xiaorenfu renfu
-- xiaosheji sheji
-- godshelie shelie
-- godgongxin gongxin
-- cqtieji tieji
-- cqchangqu changqu
-- sphaochong haochong
-- spjinjin jinjin
-- hflanggu langgu
-- hfgushi gushi
-- sprenjie renjie
-- splianpo lianpo
-- spjilve jilve
-- spjiang jiang
-- sphunzi hunzi
-- spyinghun yinghun
-- spyingzi yingzi
-- spzhiheng zhiheng
-- shouchang shouchang
-- Dqizhi qizhi
-- Djinqu jinqu
-- pingjianex pingjian
-- dzhaohan zhaohan
-- dyizheng yizheng
-- drangjie rangjie
-- exjijun jijun
-- exfangtong fangtong
-- spduorui duorui
-- gfengying fengying
-- godjuejin juejin
-- LuaLonghun Longhun
-- exquanji quanji
-- ziliex zili
-- paiyiex paiyi
-- miyund miyun
-- danyind danyin
-- dmwumei wumei
-- dmzhanmeng zhanmeng
-- dmshenyou shenyou
-- jfjifeng jifeng
-- jfyueyin yueyin
-- jfqixing qixing
-- dwzhizhe zhizhe
-- dwqingshi qingshi
-- dwjingcui jingcui


-- yzyuzhi nyarz_yuzhi
-- yzxieshu nyarz_xieshu
-- exjijun nyarz_jijun
-- exfangtong nyarz_fangtong
-- spbaiyin nyarz_baiyin
-- basuran nyarz_suran
-- bajuwei nyarz_juwei
-- basimafang nyarz_simafang
-- diansunquan nyarz_sunquan_dian
-- dianyingfu nyarz_yingfu
-- dianfengshao nyarz_fengshao
-- dianshiwan nyarz_shiwan


-- lightning use.from nil
-- askForExchange return nil

-- 柏灵筠 复制武将稍微强化，未完成
-- 乐蔡文姬 霜笳: 改为游戏开始或回合开始时发动，距离调整为X，手牌大于2X时使用牌无限制。
-- 魏武大帝 群阴: 重新写了一遍，允许玩家同意时自选技能。
-- 魏武大帝 归心: 添加条件若手牌数大于你时交给你其中一张牌，获得卡时不会再次插入结算归心。
-- 金玉大帝 草金鱼改名
-- 金玉大帝 隅泣: 重写，存在观看牌被摸BUG。
-- 金玉大帝 善身: 上限改3次。
-- 曹仁 据守: 添加条件要求若你手牌不是全场最多
-- 大乔 流离: 重写转移目标操作方式，内置默认流量无AI。
-- 关羽 武圣: 不再选杀类型，根据颜色自动属性杀。
-- 花鬘 战缘: 取消弃牌。
-- 刘巴 流转: 弃置限制为六次，造成伤害后重置计数，调整AI。
-- 刘巴 铸币: 添加洞烛先机。
-- 陆逊 连营: 改为受到伤害就重置。
-- 孙寒华 妙剑: 修改创建刺杀卡，适应版本。
-- 孙权 权御: 重写实现，但是AI不识别非标准卡，需要统一重写额外目标。
-- 孙权 守常: 添加一次标准制衡重铸。
-- 孙权 救援: 追究默认的主公技。
-- 唐姬 抗歌: 修改摸牌判断条件，防止循环结算。
-- 滕芳兰 落宠: 重写弃牌方法。
-- 万年公主 枕戈: 增加游戏开始触发一次，调整加成效果。
-- 张星彩 甚贤: 手牌有所有点数牌时失效。
-- 张嫙 同礼: 重写操作方法允许批量同礼，限制为首次同礼的花色摸牌。
-- 张嫙 奢葬: 改为受到伤害后，每回合最少摸2张。
-- 张媱 怨语: 修复无法取消怨语效果，取消把弃置的牌变成怨牌。
-- 张媱 夕颜: 改为每个准备阶段获得任意不同花色怨牌。
-- 赵云 龙胆: 与武圣一样，不再选杀类型，操作麻烦，但是AI未适配。
-- 赵直 梦解: 重新实现改为使用任务效果，默认AI不使用，同时配合神吕布过于变态。
-- 祭风卧龙 祭风: 重新实现改为描述一致，使用默认你的火攻，但是是技能卡不是锦囊卡，AI可能问题，伤害上限过高。
-- 武诸葛亮 尽瘁: 体力调整改为只增不减；取消弃手牌，使用牌堆卡即可发动。
-- 武诸葛亮 情势: 重新修复瑕疵，任意名角色摸一不选目标取消时，改为上次选择目标摸一。
-- 武诸葛亮 智哲: 重新写代码

-- 曹操 奸雄: 适配版本记录卡
-- 曹金玉 隅泣: 造成伤害-1BUG了没修，但是还是不够强。
-- 夏侯氏 燕语: 改为总计摸2张，不会给杀摸3。
-- 郭嘉 遗计: AI给出任意张浪费时间，同时也会引起移除BUG，未修改。
-- 夏侯紫萼 夺刃: 取消扣除体力上限，改为一个武将的技能，不是玩家全部技能，降低双将模式上限。
-- 夏侯紫萼 血偿: 每位每人拼点一次。
-- 极小乔 部分重新代码。
-- 许靖 赏誉: 改为锁环技，每名角色限X次，X为其体力上限。
-- 薛灵芸 霞泪: 改为备阶段或当你失去红牌牌后，取消技能失效。
-- 钟琰 观骨: 禁用，AI非法读取未知数据。


-- 典韦 狞恶: 改为重铸2X张牌，X为你已损失的体力值，限制张数降低上限。
-- 黄忠 需要重新设计合并两个版本，定位暴击。
-- 蒋干 盗书: 禁用，AI非法读取未知数据。
-- 李典 禁用 双将模式容易未知效果。
-- 谋鲁肃 盟谋: 成功后不能再选择目标，与遗迹会BUG。
-- 神吕布 神威: 重写，摸牌阶段，所有玩家选择弃一张手牌或者令你摸牌数量和手牌上限+1
-- 司马懿·晋 狼顾：存在BUG 未适配。
-- 神司马懿 忍戒：需要修改，双将容易标记自由。
-- 王朗 鼓舌: 拼点失败后不能与其拼点 影响游戏稳定性
-- 徐荣 杀绝: 取消摸牌+1，双将容易异常。
-- 袁术 禁用 未知
-- 张让 禁用 操作无限制，导致极度浪费时间。
-- 朱儁 佯解 代码搞丢了，忠臣AI容易弄死主公。
