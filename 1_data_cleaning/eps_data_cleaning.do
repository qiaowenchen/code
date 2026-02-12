global eps_path "D:/cqw/data/income_pgdp/eps_data/county_data"
cap frame drop results
cap frame drop county_city
frame create results
frame create county_city


// 可支配收入
** 安徽 // 缺失值太多 用官方数据
import delimited "$eps_path/安徽_区县_农村居民人均可支配收入.csv", clear
// import excel "D:\cqw\data\官方统计数据\安徽.xlsx", sheet("合并") firstrow clear
// rename (市 区县 全体居民人均可支配收入 年份) (city region income_percap year)
// gen province = "安徽"
// label var income_percap "居民人均可支配收入（元）"
// rgrflct province city region
// drop 单位元

************************************
*                 北京             *
************************************

import delimited "$eps_path/北京_区县_居民人均可支配收入.csv", clear 
drop in 145/146
drop 指标
rename 数值 income_percap
gen province = "北京市"

frame county_city{
    use "D:\cqw\data\income_pgdp\2023民政部区县数据.dta", clear
    keep if provincename=="北京市"
}
framerge m:1 province 地区, frame(county_city provincename countyname) get(countycode)

tempfile results
save `results'
frame results: append using `results'




************************************
*                 福建             *
************************************

import delimited "$eps_path/福建_区县_人均可支配收入（城镇+农村）.csv", clear
replace 地区 = subinstr(地区, " ", "", .)

cap frame create urbanrate
cap frame create ruralincome

frame urbanrate{
    import delimited "$eps_path/福建_区县_人均可支配收入（城镇+农村）.csv", clear
    keep if 指标=="城镇化水平（%）"
}
frame ruralincome{
    import delimited "$eps_path/福建_区县_人均可支配收入（城镇+农村）.csv", clear
    keep if 指标=="农村居民人均可支配收入（元）"
}
keep if 指标=="城镇居民人均可支配收入（元）"
framerge 1:1 地区 时间, frame(urbanrate) get(数值) suf(_urbanrate)
framerge 1:1 地区 时间, frame(ruralincome) get(数值) suf(_rural_income)
replace 数值_urbanrate = 数值_urbanrate/100
gen income_percap = 数值 * 数值_urbanrate + 数值_rural_income * (1 - 数值_urbanrate)
replace income_percap = 数值 if 数值_urbanrate == 1

drop 数值* 指标

keep 地区 时间 income_percap
gen province = "福建省"
drop if strpos(地区, "市辖区")

frame county_city{
    use "D:\cqw\data\income_pgdp\2023民政部区县数据.dta", clear
    keep if provincename=="福建省"
}
framerge m:1 province 地区, frame(county_city provincename countyname) get(cityname)
drop if missing(cityname)

framerge m:1 province cityname 地区, frame(county_city provincename cityname countyname) get(countycode)

tempfile results
save `results'
frame results: append using `results'




************************************
*                 甘肃             *
************************************
**  只有2021-2024数据 // 用官方数据
import delimited "$eps_path/甘肃_区县_城镇居民人均可支配收入.csv", clear
replace 地区 = subinstr(地区, " ", "", .)
keep if 指标=="城镇居民人均可支配收入（元）"
frame ruralincome{
    import delimited "$eps_path/甘肃_区县_农村居民人均可支配收入.csv", clear
    replace 地区 = subinstr(地区, " ", "", .)
    keep if 指标=="农村居民人均可支配收入（元）"
}
frame urbanrate{
    import delimited "$eps_path/甘肃_区县_城市化率.csv", clear
    replace 地区 = subinstr(地区, " ", "", .)
    keep if 指标=="城镇人口占比（%）"
}
framerge 1:1 地区 时间, frame(urbanrate) get(数值) suf(_urbanrate)
framerge 1:1 地区 时间, frame(ruralincome) get(数值) suf(_rural_income)




************************************
*                 广东             *
************************************
**  数据缺失很多 // 用官方数据代替
import delimited "$eps_path/广东_区县_城镇居民人均可支配收入.csv", clear




************************************
*                 广西             *
************************************
**  可以通过计算得到估计值 总共20个样本county
import delimited "$eps_path/广西_区县_居民人均可支配收入.csv", clear
replace 地区 = subinstr(地区, " ", "", .)
drop if 地区 == "" & 时间==.

frame urbanrate{
    import delimited "$eps_path/广西_区县_人口（分城乡）.csv", clear
    keep if 指标=="城镇常住人口（万人）"
    replace 地区 = subinstr(地区, " ", "", .)
    rename 数值 urban_popu
    drop if 地区=="市辖区"
    tempfile tempdata
    save `tempdata'
    import delimited "$eps_path/广西_区县_人口.csv", clear
    keep if 指标=="常住人口（万人）"
    replace 地区 = subinstr(地区, " ", "", .)
    drop if 地区=="市辖区"
    merge 1:1 地区 时间 using `tempdata'
    drop _merge
    rename 数值 total_popu
    gen urban_rate = urban_popu / total_popu
    bys 地区 : egen urban_rate_avg = mean(urban_rate)
    duplicates drop 地区, force
    keep 地区 urban_rate_avg
}

frame ruralincome{
    import delimited "$eps_path/广西_区县_农村居民人均可支配收入.csv", clear
    rename 数值 rural_income
    replace 地区 = subinstr(地区, " ", "", .)
    drop if 地区 == "" & 时间==.
    drop if 地区=="市辖区"
}
frame urbanincome{
    import delimited "$eps_path/广西_区县_城镇居民人均可支配收入.csv", clear
    rename 数值 urban_income
    replace 地区 = subinstr(地区, " ", "", .)
    drop if 地区 == "" & 时间==.
    drop if 地区=="市辖区"
    framerge 1:1 地区 时间, frame(ruralincome) get(rural_income)
    framerge m:1 地区, frame(urbanrate) get(urban_rate_avg)
    gen income_percap = urban_income * urban_rate_avg + rural_income * (1 - urban_rate_avg)

}
framerge 1:1 地区 时间, frame(urbanincome) get(income_percap)
replace income_percap = 数值 if !missing(数值)

gen province = "广西壮族自治区"

keep province 地区 时间 income_percap


frame county_city{
    use "D:\cqw\data\income_pgdp\2023民政部区县数据.dta", clear
    keep if provincename=="广西壮族自治区"
}

replace 地区="荔浦市" if 地区=="荔浦县"
replace 地区="武鸣区" if 地区=="武鸣县"
replace 地区="横州市" if 地区=="横县"
replace 地区="柳江区" if 地区=="柳江县"
replace 地区="田阳区" if 地区=="田阳县"
replace 地区="平果市" if 地区=="平果县"
replace 地区="靖西市" if 地区=="靖西县"   
replace 地区="平桂区" if 地区=="平桂管理区"
replace 地区="宜州区" if 地区=="宜州市"
framerge m:1 province 地区, frame(county_city provincename countyname) get(cityname)
framerge m:1 province cityname 地区, frame(county_city provincename cityname countyname) get(countycode)

tempfile results
save `results'
frame results: append using `results'




************************************
*                 贵州             *
************************************
**  缺少城市化率和城镇人口，或许通过城镇化率平均值代替
frame ruralincome{
    import delimited "$eps_path/贵州_区县_人均可支配收入（城镇+农村）.csv",clear
    keep if 指标=="农村居民人均纯收入（元）"
    rename 数值 rural_income
    replace 地区 = subinstr(地区, " ", "", .)
    duplicates list 地区 时间
}
frame urbanrate{
    import delimited "D:/cqw/data/income_pgdp/官方统计数据/贵州/贵州_区县_城镇人口比重.csv", clear
}

frame county_city{
    use "D:\cqw\data\income_pgdp\2023民政部区县数据.dta", clear
    keep if provincename=="贵州省"
}


import delimited "$eps_path/贵州_区县_人均可支配收入（城镇+农村）.csv",clear
keep if 指标=="城镇居民家庭人均可支配收入（元）"
rename 数值 urban_income
replace 地区 = subinstr(地区, " ", "", .)
duplicates list 地区 时间

framerge 1:1 地区 时间, frame(ruralincome) get(rural_income)

framerge 1:1 地区 时间, frame(urbanrate) get(urban_rate)
gen income_percap = urban_income * urban_rate + rural_income * (1 - urban_rate)
replace income_percap = urban_income if 地区 == "南明区" & 时间>=2018

gen province = "贵州省"
keep province 地区 时间 income_percap

replace 地区="镇宁布依族苗族自治县" if 地区=="镇宁县"
replace 地区="玉屏侗族自治县" if 地区=="玉屏县"

framerge m:1 province 地区, frame(county_city provincename countyname) get(cityname)
framerge m:1 province cityname 地区, frame(county_city provincename cityname countyname) get(countycode)


tempfile results
save `results'
frame results: append using `results'





************************************
*                 海南             *
************************************
**  缺少美兰区和天涯区，其他样本county都有
frame county_city{
    use "D:\cqw\data\income_pgdp\2023民政部区县数据.dta", clear
    keep if provincename=="海南省"
}

import delimited "$eps_path/海南_区县_居民人均可支配收入.csv", clear
keep if 指标=="城乡居民人均可支配收入（元）"
drop 指标
replace 地区 = subinstr(地区, " ", "", .)
rename 数值 income_percap
gen province = "海南省"

frame county_city{
    use "D:\cqw\data\income_pgdp\2023民政部区县数据.dta", clear
    keep if provincename=="海南省"
}
framerge m:1 province 地区, frame(county_city provincename countyname) get(cityname)
framerge m:1 province cityname 地区, frame(county_city provincename cityname countyname) get(countycode)

// rgrflct province 地区
// replace countycode = regioncode if missing(countycode)
// drop regioncode

tempfile results
save `results'
frame results: append using `results'







************************************
*                 河北             *
************************************
frame ruralincome{
    import delimited "$eps_path/河北_区县_农村居民人均可支配收入.csv", clear
    keep if 指标=="农村人均可支配收入（元）"
    drop 指标
    rename 数值 rural_income
    replace 地区 = subinstr(地区, " ", "", .)
    duplicates list 地区 时间
    gen city = ""
    replace city = "张家口市" if 地区=="桥东区"
    replace city = "张家口市" if 地区=="桥西区"
    replace city = "沧州市" if 地区=="新华区"
    gen province = "河北"
    drop if 地区=="开发区"

}

frame urbanrate{
    import delimited "$eps_path/河北_区县_人口.csv", clear
    keep if 指标=="常住人口城镇化率（%）"
    replace 地区 = subinstr(地区, " ", "", .)
    drop 指标
    rename 数值 urban_rate
    duplicates list 地区 时间
    gen city = ""
    replace city = "石家庄市" if 地区== "桥西区" & _n <= 48
    replace city = "石家庄市" if 地区=="新华区" & _n <= 72
    replace city = "沧州市" if 地区=="新华区" & _n >= 3433
    // replace city = "邢台市" if 地区=="桥东区" & _n >= 925 & _n <= 935 // 襄都区
    // replace city = "邢台市" if 地区=="桥西区" & _n >= 936 & _n <= 1004 // 信都区 
    replace city = "张家口市" if 地区=="桥东区"  & _n >= 2712 & _n <= 2736
    replace city = "张家口市" if 地区=="桥西区"  & _n >= 2737 & _n <= 2760
    drop if 地区 =="开发区"
    drop if 地区 == "高新区"
    drop if 地区 == "高新技术产业开发区"

}

import delimited "$eps_path/河北_区县_城镇居民人均可支配收入.csv", clear
keep if 指标=="城镇居民人均可支配收入（元）"
drop 指标
replace 地区 = subinstr(地区, " ", "", .)
rename 数值 urban_income

gen city = ""

replace city = "石家庄市" if 地区=="新华区" & _n <= 33
// replace city = "石家庄市" if _n <= 242
replace city = "沧州市" if 地区=="新华区" & _n >= 1508
replace city = "邢台市" if 地区=="桥东区" & _n >= 925 & _n <= 935 // 襄都区
replace city = "邢台市" if 地区=="桥西区" & _n >= 936 & _n <= 1004 // 信都区 
replace city = "张家口市" if 地区=="桥东区"  & _n >= 1211 & _n <= 1221
replace city = "张家口市" if 地区=="桥西区"  & _n >= 1222 & _n <= 1232

replace city = "石家庄市" if 地区== "桥西区" & _n <= 242
gen province = "河北省"


drop if 地区=="开发区" 


framerge 1:1 地区 city 时间, frame(ruralincome) get(rural_income)

framerge 1:1 地区 city 时间, frame(urbanrate) get(urban_rate)

bys 地区 city (时间): ipolate urban_rate 时间, gen(urban_rate_interp) epolate
replace urban_rate_interp = urban_rate_interp/100 
gen income_percap = urban_income * urban_rate_interp + rural_income * (1 - urban_rate_interp)

replace income_percap = urban_income if urban_rate_interp ==1
keep 地区 时间 city province income_percap


frame county_city{
    use "D:\cqw\data\income_pgdp\2023民政部区县数据.dta", clear
    keep if provincename=="河北省"
    drop if countyname == "新华区"
    drop if countyname == "桥东区"
    drop if countyname == "桥西区"
}

framerge m:1 province 地区, frame(county_city provincename countyname) get(cityname)
replace cityname = city if missing(cityname)
drop city

frame county_city{
    use "D:\cqw\data\income_pgdp\2023民政部区县数据.dta", clear
    keep if provincename=="河北省"
}

framerge m:1 province cityname 地区, frame(county_city provincename cityname countyname) get(countycode)


tempfile results
save `results'
frame results: append using `results'






************************************
*                河南              *
************************************
import delimited "$eps_path/河南_县_居民人均可支配收入.csv", clear
keep if 指标 =="城镇居民人均可支配收入（元）"
drop 指标
replace 地区 = subinstr(地区, " ", "", .)
rename 数值 income_percap
gen province = "河南省"

frame county_city{
    use "D:\cqw\data\income_pgdp\2023民政部区县数据.dta", clear
    keep if provincename=="河南省"
}

framerge m:1 province 地区, frame(county_city provincename countyname) get(cityname)
framerge m:1 province cityname 地区, frame(county_city provincename cityname countyname) get(countycode)

tempfile results
save `results'
frame results: append using `results'




************************************
*                黑龙江              *
************************************
** 只到2017年 // 用官方数据代替
import delimited "$eps_path/黑龙江_区县_人均可支配收入（城镇+农村）.csv", clear


************************************
*                湖北              *
************************************
*人口数据只到2015年 // 需要查找官方人口数据
import delimited "$eps_path/湖北_区县_城镇居民人均可支配收入.csv", clear
import delimited "$eps_path/湖北_区县_农村居民人均可支配收入.csv", clear
import delimited "$eps_path/湖北_区县_人口（分城镇农村）.csv", clear



************************************
*                吉林              *
************************************
** 根本没有人均可支配收入数据 // 用官方数据代替


************************************
*                江苏              *
************************************
** 缺少城镇化率数据及区的农村居民人均可支配收入 // 用官方数据代替
import delimited "$eps_path/江苏_区_城镇居民人均可支配收入.csv", clear
import delimited "$eps_path/江苏_县_城镇居民人均可支配收入.csv", clear
import delimited "$eps_path/江苏_县_农村居民人均可支配收入.csv", clear
import delimited "$eps_path/江苏_县_人口.csv", clear



************************************
*                江西              *
************************************
** 城镇化率大部分只到2012年，城镇和农村人均可支配收入可以到2014-2023年
frame ruralincome{
    import delimited "$eps_path/江西_区县_居民人均可支配收入（三合一）.csv",clear
    keep if 指标=="农村居民人均可支配收入（元）"
    drop 指标
    rename 数值 rural_income
    replace 地区 = subinstr(地区, " ", "", .)
}

// frame urbanrate{
//     import delimited "$eps_path/江西_区县_居民人均可支配收入（三合一）.csv",clear
//     keep if 指标=="年末总人口（万人）"
//     drop 指标
//     rename 数值 total_popu
//     replace 地区 = subinstr(地区, " ", "", .)
//     tempfile tempdata
//     save `tempdata'
//     import delimited "$eps_path/江西_区县_居民人均可支配收入（三合一）.csv",clear
//     keep if 指标=="乡村人口（万人）"
//     drop 指标
//     rename 数值 rural_popu
//     replace 地区 = subinstr(地区, " ", "", .)
//     merge 1:1 地区 时间 using `tempdata'
//     keep if _merge ==3
//     drop _merge
//     gen urban_rate = (total_popu - rural_popu) / total_popu
// }

import delimited "$eps_path/江西_区县_居民人均可支配收入（三合一）.csv",clear

keep if 指标=="城镇居民人均可支配收入（元）"
drop 指标
replace 地区 = subinstr(地区, " ", "", .)
rename 数值 urban_income

framerge 1:1 地区 时间, frame(ruralincome) get(rural_income)



************************************
*                辽宁              *
************************************
* 只到2018年




************************************
*                内蒙古              *
************************************
frame urbanrate{
    import delimited "$eps_path/内蒙_区县_人口.csv", clear
    keep if 指标=="年末总人口（人）"
    drop 指标
    rename 数值 total_popu
    replace 地区 = subinstr(地区, " ", "", .)
    tempfile tempdata
    save `tempdata'
    import delimited "$eps_path/内蒙_区县_人口.csv", clear
    keep if 指标=="    乡村人口（人）"
    drop 指标
    rename 数值 rural_popu
    replace 地区 = subinstr(地区, " ", "", .)
    merge 1:1 地区 时间 using `tempdata'
    keep if _merge ==3
    drop _merge
    gen urban_rate = (total_popu - rural_popu) / total_popu
    duplicates list 地区 时间
}

frame ruralincome{
    import delimited "$eps_path/内蒙_区县_居民人均可支配收入（三合一）.csv", clear
    keep if 指标=="农牧民人均纯收入（元）"
    drop 指标
    rename 数值 rural_income
    replace 地区 = subinstr(地区, " ", "", .)
    duplicates list 地区 时间
}
frame urbanincome{
    import delimited "$eps_path/内蒙_区县_居民人均可支配收入（三合一）.csv", clear
    keep if 指标=="城镇居民人均可支配收入（元）"
    drop 指标
    replace 地区 = subinstr(地区, " ", "", .)
    rename 数值 urban_income
    framerge 1:1 地区 时间, frame(ruralincome) get(rural_income)
    framerge 1:1 地区 时间, frame(urbanrate) get(urban_rate)

    gen income_percap = urban_income * urban_rate + rural_income * (1 - urban_rate)
}

frame change default
import delimited "$eps_path/内蒙_区县_居民人均可支配收入（三合一）.csv", clear
keep if 指标=="全体居民人均可支配收入（元）"
drop 指标
replace 地区 = subinstr(地区, " ", "", .)
rename 数值 income_percap
framerge 1:1 地区 时间, frame(urbanincome) get(income_percap) suf(_cal)

replace income_percap = income_percap_cal if missing(income_percap)
bys 地区 (时间): ipolate income_percap 时间, gen(income_percap_interp)

drop income_percap income_percap_cal
rename income_percap_interp income_percap
keep 地区 时间 income_percap
gen province = "内蒙古自治区"



frame county_city{
    use "D:\cqw\data\income_pgdp\2023民政部区县数据.dta", clear
    keep if provincename=="内蒙古自治区"
}

framerge m:1 province 地区, frame(county_city provincename countyname) get(cityname)
framerge m:1 province cityname 地区, frame(county_city provincename cityname countyname) get(countycode)

tempfile results
save `results'
frame results: append using `results'


************************************
*                宁夏              *
************************************
import delimited "$eps_path/宁夏_区县_居民人均可支配收入.csv", clear
keep if 指标=="全体居民人均可支配收入（元）"
drop 指标
replace 地区 = subinstr(地区, " ", "", .)
rename 数值 income_percap
gen province = "宁夏回族自治区"

frame county_city{
    use "D:\cqw\data\income_pgdp\2023民政部区县数据.dta", clear
    keep if provincename=="宁夏回族自治区"
}

framerge m:1 province 地区, frame(county_city provincename countyname) get(cityname)
framerge m:1 province cityname 地区, frame(county_city provincename cityname countyname) get(countycode)


tempfile results
save `results'
frame results: append using `results'


************************************
*                青海              *
************************************
** 只有农村居民人均可支配收入数据，并且只到2014年
import delimited "$eps_path/青海_区县_农村居民人均可支配收入.csv", clear



************************************
*                山东              *
************************************
** 只有农村居民人均可支配收入数据，并且只到2014年
import delimited "$eps_path/山东_区县_农村居民人均可支配收入.csv", clear


************************************
*                山西              *
************************************
frame urbanrate{
    import delimited "$eps_path/山西_区县_人口.csv", clear
    
    keep if 指标=="常住人口（人）"
    drop 指标

    rename 数值 total_popu
    replace 地区 = subinstr(地区, " ", "", .)

    gen city = ""
    replace city = "阳泉市" if 地区=="城区" & _n <= 196 & _n >= 183
    replace city = "阳泉市" if 地区=="矿区" & _n <= 210 & _n >= 197
    replace city = "阳泉市" if 地区=="郊区" & _n <= 224 & _n >= 211    
    replace city = "晋城市" if 地区=="城区" & _n <= 462 & _n >= 449
    replace city = "长治市" if 地区=="城区" & _n <= 266 & _n >= 253
    replace city = "长治市" if 地区=="郊区" & _n <= 280 & _n >= 267 
    duplicates list city 地区 时间
    tempfile tempdata
    save `tempdata'

    import delimited "$eps_path/山西_区县_人口.csv", clear
    keep if 指标=="乡村常住人口（人）"
    drop 指标
    rename 数值 rural_popu
    replace 地区 = subinstr(地区, " ", "", .)
    // drop in 211/224
    gen city = ""
    replace city = "阳泉市" if (_n <=182  & _n >= 155)
    replace city = "长治市" if 地区=="郊区" & _n <= 224 & _n >= 211 
    duplicates list city 地区 时间

    merge 1:1 city 地区 时间 using `tempdata'
    drop _merge
    save `tempdata',replace

    import delimited "$eps_path/山西_区县_人口.csv", clear
    keep if 指标=="城镇常住人口（人）"
    drop 指标
    rename 数值 urban_popu
    replace 地区 = subinstr(地区, " ", "", .)
    gen city = ""
    replace city = "阳泉市" if _n >= 183 & _n <= 224
    replace city = "长治市" if _n >= 253 & _n <= 280
    replace city = "晋城市" if _n >= 449 & _n <= 462

    duplicates list city 地区 时间
    merge 1:1 city 地区 时间 using `tempdata'
    drop _merge
    gen urban_rate = urban_popu / total_popu

}

frame ruralincome{
    import delimited "$eps_path/山西_区县_居民人均可支配收入（三合一）.csv", clear
    keep if 指标=="    农村居民人均可支配收入（元）"
    drop 指标
    rename 数值 rural_income
    replace 地区 = subinstr(地区, " ", "", .)
    gen city = ""
    replace city = "阳泉市" if _n >= 210 & _n <= 228
    replace city = "长治市" if _n >= 267 & _n <= 304
    replace city = "晋城市" if _n >= 533 & _n <= 551
    duplicates list city 地区 时间
}

frame urbanincome{
    import delimited "$eps_path/山西_区县_居民人均可支配收入（三合一）.csv", clear
    keep if 指标=="    城镇居民人均可支配收入（元）"
    drop 指标
    replace 地区 = subinstr(地区, " ", "", .)
    rename 数值 urban_income
    gen city = ""
    replace city = "阳泉市" if _n >= 248 & _n <= 304
    replace city = "长治市" if _n >= 343 & _n <= 380
    replace city = "晋城市" if _n >= 609 & _n <= 627
    duplicates list city 地区 时间

    framerge 1:1 city 地区 时间, frame(ruralincome) get(rural_income)
    framerge 1:1 city 地区 时间, frame(urbanrate) get(urban_rate)

    gen income_percap = urban_income * urban_rate + rural_income * (1 - urban_rate)
    replace income_percap = urban_income if urban_rate ==1
}

import delimited "$eps_path/山西_区县_居民人均可支配收入（三合一）.csv", clear
keep if 指标=="居民人均可支配收入（元）"
drop 指标
replace 地区 = subinstr(地区, " ", "", .)
rename 数值 income_percap
gen city = ""
replace city = "阳泉市" if _n >= 248 & _n <= 304
replace city = "长治市" if _n >= 343 & _n <= 380
replace city = "晋城市" if _n >= 609 & _n <= 627

framerge 1:1 city 地区 时间, frame(urbanincome) get(income_percap) suf(_cal)
replace income_percap = income_percap_cal if missing(income_percap)
gen income_percap_merge = income_percap_cal
replace income_percap_merge = income_percap if missing(income_percap_merge)

gen province = "山西省"

keep province city 地区 时间 income_percap_merge
rename income_percap_merge income_percap


frame county_city{
    use "D:\cqw\data\income_pgdp\2023民政部区县数据.dta", clear
    keep if provincename=="山西省"
    drop if countyname == "城区"
    drop if countyname == "矿区"
    drop if countyname == "郊区"
}

framerge m:1 province 地区, frame(county_city provincename countyname) get(cityname)
replace cityname = city if missing(cityname)
drop city

frame county_city{
    use "D:\cqw\data\income_pgdp\2023民政部区县数据.dta", clear
    keep if provincename=="山西省"
}

framerge m:1 province cityname 地区, frame(county_city provincename cityname countyname) get(countycode)
// rgrflct province cityname 地区
// replace countycode = regioncode if missing(countycode)
// drop regioncode

tempfile results
save `results'
frame results: append using `results'


************************************
*                陕西              *
************************************
** 完全没有可支配收入数据



************************************
*                四川              *
************************************
** 完全没有可支配收入数据


************************************
*                天津              *
************************************
** 完全没有可支配收入数据


************************************
*                新疆               *
************************************
** 完全没有可支配收入数据


************************************
*               云南               *
************************************
** 只有农村居民人均可支配收入数据


************************************
*               浙江               *
************************************
** 常住人口（和城镇常住）缺失比较多，只有2020-2023年数据较完整
frame ruralincome{
    import delimited "$eps_path/浙江_区县_人均可支配收入（城镇+农村）.csv", clear
    keep if 指标=="农村常住居民人均可支配收入（元）"
    drop 指标
    rename 数值 rural_income
    replace 地区 = subinstr(地区, " ", "", .)
    duplicates list 地区 时间
}
frame urbanrate{
    import delimited "$eps_path/浙江_区县_人口.csv", clear
    keep if 指标=="年末常住人口（万人）"
    drop 指标
    rename 数值 total_popu
    replace 地区 = subinstr(地区, " ", "", .)
    duplicates list 地区 时间
    tempfile tempdata
    save `tempdata'

    import delimited "$eps_path/浙江_区县_人口.csv", clear
    keep if 指标=="    城镇常住人口（万人）"
    drop 指标
    rename 数值 urban_popu
    replace 地区 = subinstr(地区, " ", "", .)
    merge 1:1 地区 时间 using `tempdata'
    drop _merge
    gen urban_rate = urban_popu / total_popu
    bys 地区 (时间): ipolate urban_rate 时间, gen(urban_rate_interp) epolate
    duplicates list 地区 时间
}

import delimited "$eps_path/浙江_区县_人均可支配收入（城镇+农村）.csv", clear
keep if 指标=="城镇常住居民人均可支配收入（元）"
drop 指标
replace 地区 = subinstr(地区, " ", "", .)
rename 数值 urban_income
duplicates list 地区 时间

framerge 1:1 地区 时间, frame(ruralincome) get(rural_income)
framerge 1:1 地区 时间, frame(urbanrate) get(urban_rate_interp)

gen income_percap = urban_income * urban_rate_interp + rural_income * (1 - urban_rate_interp)
replace income_percap = urban_income if urban_rate_interp ==1
gen province = ""

keep province 地区 时间 income_percap

frame county_city{
    use "D:\cqw\data\income_pgdp\2023民政部区县数据.dta", clear
    keep if provincename=="浙江省"
}

framerge m:1 province 地区, frame(county_city provincename countyname) get(cityname)
framerge m:1 province cityname 地区, frame(county_city provincename cityname countyname) get(countycode)

tempfile results
save `results'
frame results: append using `results'




************************************
*               重庆               *
************************************
import delimited "$eps_path/重庆_区县_居民人均可支配收入（三合一）.csv", clear
keep if 指标=="全体居民人均可支配收入（元）"
drop 指标
replace 地区 = subinstr(地区, " ", "", .)
rename 数值 income_percap
gen province = "重庆市"

frame county_city{
    use "D:\cqw\data\income_pgdp\2023民政部区县数据.dta", clear
    keep if provincename=="重庆市"
}

framerge m:1 province 地区, frame(county_city provincename countyname) get(cityname)
framerge m:1 province cityname 地区, frame(county_city provincename cityname countyname) get(countycode)


tempfile results
save `results'
frame results: append using `results'



************************************
*             导出数据              *
************************************
frame results{
    rename 地区 region
    rename 时间 year
    order province cityname region countycode year income_percap
    save "D:/cqw/data/income_pgdp/income_eps.dta", replace
}



****** 官方统计数据补充省份
global data_path "D:/cqw/data/income_pgdp"
frame results{
    use "D:/cqw/data/income_pgdp/income_eps.dta", clear
}

// 安徽
frame county_city{
    use "D:\cqw\data\income_pgdp\2023民政部区县数据.dta", clear
    keep if provincename=="安徽省"
}

import delimited "${data_path}/安徽_区县_人均可支配收入.csv", clear
rename 市 cityname
rename 区县 region
rename 年份 year
rename 全体居民人均可支配收入 income_percap
framerge m:1 cityname region, frame(county_city cityname countyname) get(countycode)

gen province = "安徽省"
keep province cityname region countycode year income_percap

tempfile results
save `results'
frame results: append using `results'


// 甘肃
frame county_city{
    use "D:\cqw\data\income_pgdp\2023民政部区县数据.dta", clear
    keep if provincename=="甘肃省"
}

import delimited "${data_path}/甘肃_区县_人均可支配收入.csv", clear

framerge m:1 province region, frame(county_city provincename countyname) get(cityname)
framerge m:1 province region, frame(county_city provincename countyname) get(countycode)

keep province cityname region countycode year income_percap

tempfile results
save `results'
frame results: append using `results'


//广东
frame county_city{
    use "D:\cqw\data\income_pgdp\2023民政部区县数据.dta", clear
    keep if provincename=="广东省"
}
import delimited "${data_path}/广东_区县_人均可支配收入.csv", clear
replace region = subinstr(region, " ", "", .)
framerge m:1 province region, frame(county_city provincename countyname) get(cityname)
framerge m:1 province region, frame(county_city provincename countyname) get(countycode)
replace cityname = "中山市" if region=="中山市"
replace countycode = "442000" if region=="中山市"

keep province cityname region countycode year income_percap
duplicates list countycode year

tempfile results
save `results'
frame results: append using `results'

frame results{
    save "D:/cqw/data/income_pgdp/income_all.dta", replace
}
