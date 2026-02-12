cap frame drop countycode
frame create countycode
tempfile tempdata

// 2020
import excel "C:\Users\吵雯\Desktop\表2 分年龄、性别的人口(全部数据)2020.xls", clear

ds
local nvars : word count `r(varlist)'
forvalues i = 1/`nvars' {
    local old : word `i' of `r(varlist)'
    rename `old' v`i'
}

drop v22-v24
drop if missing(v2)
labone
drop if missing(v1)
drop if missing(v3)
destring _all, replace

egen pop_g1 = rowtotal(v2-v5)
drop v2-v5
label var pop_g1 "age<5"

egen pop_g2 = rowtotal(v6-v30)
drop v6-v30
label var pop_g2 "5<=age<60"

egen pop_g3 = rowtotal(v31-v42)
drop v31-v42
label var pop_g3 "60<=age"

rename v1 region
gen year = 2020

drop if strpos(region, "合计")
drop if strpos(region, "市辖区")
drop if strpos(region, "开发区")
drop if strpos(region, "管理区")
drop if strpos(region, "名胜区")
drop if strpos(region, "管委会")
drop if strpos(region, "委员会")
drop if strpos(region, "食品区")
drop if strpos(region, "实验区")
drop if strpos(region, "保税区")
drop if strpos(region, "园区")
drop if strpos(region, "示范区")
drop if strpos(region, "聚集区")
drop if strpos(region, "产业园")


drop if region == "省直辖县级行政区划"
drop if region == "自治区直辖县级行政区划"
drop if region == "县"


frame countycode{
	import excel "D:\Shared with me\qwcwork\区县名称统一\change_new.xlsx", clear firstrow

	keep *_2020
	drop if missing(countycode_2020)
	duplicates drop
	tostring countycode, gen(citycode)
	replace citycode = substr(citycode, 1,4) + "00"
	
	destring citycode, replace
	replace citycode = 110000 if  citycode == 110100
	replace citycode = 120000 if  citycode == 120100
	replace citycode = 310000 if  citycode == 310100
	replace citycode = 500000 if  citycode == 500100
	replace citycode = 500000 if  citycode == 500200
	drop if missing(countycode_2020)
	
	merge m:1 citycode using "D:\Shared with me\qwcwork\区县名称统一\citycode_merge\provincecity.dta"
	replace citycode = floor(citycode/10000)*10000 if _merge == 1
	drop _merge
	merge m:1 citycode using "D:\Shared with me\qwcwork\区县名称统一\citycode_merge\provincecity.dta", update replace
	drop _merge
}

gen city = region
replace city = "" if strpos(region, "  ")
carryforward city, replace

replace region = subinstr(region, " ", "", .)

replace region = "荥经县" if region == "荣经县"
replace region = "湾沚区" if region == "芜湖县"
replace region = "繁昌区" if region == "繁昌县"
replace region = "崇川区" if region == "港闸区"
replace region = "海门区" if region == "海门市"
replace region = "弋江区" if region == "三山区"
replace region = "监利市" if region == "监利县"
replace region = "水城区" if region == "水城县"
replace region = "同仁市" if region == "同仁县"
replace region = "重庆市" if region == "重庆省"

bys city region: egen pop_g1_tot = sum(pop_g1) 
bys city region: egen pop_g2_tot = sum(pop_g2) 
bys city region: egen pop_g3_tot = sum(pop_g3) 

replace pop_g1 = pop_g1_tot if pop_g1_tot!= pop_g1
replace pop_g2 = pop_g2_tot if pop_g2_tot!= pop_g2
replace pop_g3 = pop_g3_tot if pop_g3_tot!= pop_g3
drop *_tot

duplicates drop city region, force

framerge 1:1 city region, frame(countycode cityname countyname_2020)  get(countycode_2020)

frame countycode: duplicates drop citycode, force
framerge m:1 region, frame(countycode cityname) get(citycode)
replace countycode_2020 = citycode if missing(countycode_2020)
drop citycode

frame countycode{
	import excel "D:\Shared with me\qwcwork\区县名称统一\change_new.xlsx", clear firstrow

	keep *_2020
	drop if missing(countycode_2020)
	duplicates drop
	tostring countycode, gen(citycode)
	replace citycode = substr(citycode, 1,4) + "00"
	
	destring citycode, replace
	replace citycode = 110000 if  citycode == 110100
	replace citycode = 120000 if  citycode == 120100
	replace citycode = 310000 if  citycode == 310100
	replace citycode = 500000 if  citycode == 500100
	replace citycode = 500000 if  citycode == 500200
	drop if missing(countycode_2020)
	
	merge m:1 citycode using "D:\Shared with me\qwcwork\区县名称统一\citycode_merge\provincecity.dta"
	replace citycode = floor(citycode/10000)*10000 if _merge == 1
	drop _merge
	merge m:1 citycode using "D:\Shared with me\qwcwork\区县名称统一\citycode_merge\provincecity.dta", update replace
	drop _merge
	keep if mod(citycode, 10000) == 0
	drop if missing(countyname_2020)
}

framerge m:1 region, frame(countycode countyname_2020)  get(countycode_2020) suf(_pvdr)

replace countycode_2020 = countycode_2020_pvdr if missing(countycode_2020)
gen countyname_2020 = region
drop countycode_2020_pvdr region
drop if mod(countycode_2020, 100) == 0

save `tempdata', replace



// 2010
import excel "C:\Users\吵雯\Desktop\表2 分年龄、性别的人口(全部数据) 2010.xls", clear

ds
local nvars : word count `r(varlist)'
forvalues i = 1/`nvars' {
    local old : word `i' of `r(varlist)'
    rename `old' v`i'
}


drop if missing(v2)
labone
drop if missing(v1)
drop if missing(v3)
destring _all, replace

egen pop_g1 = rowtotal(v2-v5)
drop v2-v5
label var pop_g1 "age<5"

egen pop_g2 = rowtotal(v6-v27)
drop v6-v27
label var pop_g2 "5<=age<60"

egen pop_g3 = rowtotal(v28-v39)
drop v28-v39
label var pop_g3 "60<=age"

rename v1 region
gen year = 2010


drop if strpos(region, "市辖区")
drop if strpos(region, "管理区")
drop if strpos(region, "园区")
drop if strpos(region, "行委")
drop if region == "省直辖县级行政区划"
drop if region == "自治区直辖县级行政区划"
drop if region == "县"


frame countycode{
	import excel "D:\Shared with me\qwcwork\区县名称统一\change_new.xlsx", clear firstrow

	keep *_2010
	drop if missing(countycode_2010)
	duplicates drop
	tostring countycode, gen(citycode)
	replace citycode = substr(citycode, 1,4) + "00"
	
	destring citycode, replace
	replace citycode = 110000 if  citycode == 110100
	replace citycode = 110000 if  citycode == 110200
	replace citycode = 120000 if  citycode == 120100
	replace citycode = 120000 if  citycode == 120200
	replace citycode = 310000 if  citycode == 310100
	replace citycode = 310000 if  citycode == 310200
	replace citycode = 500000 if  citycode == 500100
	replace citycode = 500000 if  citycode == 500200
	drop if missing(countycode_2010)
	
	merge m:1 citycode using "D:\Shared with me\qwcwork\区县名称统一\citycode_merge\provincecity.dta"
	replace citycode = floor(citycode/10000)*10000 if _merge == 1 & missing(citycode)
	drop if _merge == 2
	drop _merge

	replace cityname = "巢湖市" if citycode == 341400
	replace cityname = "莱芜市" if citycode == 371200
	replace cityname = "铜仁地区" if citycode == 522200
	replace cityname = "毕节地区" if citycode == 522400
	replace cityname = "昌都地区" if citycode == 542100
	replace cityname = "山南地区" if citycode == 542200
	replace cityname = "日喀则地区" if citycode == 542300
	replace cityname = "那曲地区" if citycode == 542400
	replace cityname = "林芝地区" if citycode == 542600
	replace cityname = "海东地区" if citycode == 632100
	replace cityname = "吐鲁番地区" if citycode == 652100
	replace cityname = "哈密地区" if citycode == 652200

	
	merge m:1 citycode using "D:\Shared with me\qwcwork\区县名称统一\citycode_merge\provincecity.dta", update replace
	drop if _merge == 2
	drop _merge
}

replace region = "襄阳市" if region == "襄樊市"
gen city = region
replace city = "" if strpos(region, "  ")
carryforward city, replace

replace region = subinstr(region, " ", "", .)
replace region = subinstr(region, "巿", "市", .)

replace region = "东城区" if region == "崇文区"
replace region = "西城区" if region == "宣武区"
replace region = "内丘县" if region == "内邱县"
replace region = "铜山区" if region == "铜山县" 
replace region = "铜山区" if region == "九里区" 
replace region = "浉河区" if region == "狮河区"
replace region = "襄州区" if region == "襄阳区"
replace region = "汨罗市" if region == "汩罗市"
replace region = "利州区" if region == "市中区" & city == "广元市"
replace region = "蒙自市" if region == "蒙自县"
replace region = "文山市" if region == "文山县"
replace region = "芒市" if region == "潞西市"
replace region = "班戈县" if region == "班嘎县"
replace region = "吴起县" if region == "吴旗县"

 
bys city region: egen pop_g1_tot = sum(pop_g1) 
bys city region: egen pop_g2_tot = sum(pop_g2) 
bys city region: egen pop_g3_tot = sum(pop_g3) 

replace pop_g1 = pop_g1_tot if pop_g1_tot!= pop_g1
replace pop_g2 = pop_g2_tot if pop_g2_tot!= pop_g2
replace pop_g3 = pop_g3_tot if pop_g3_tot!= pop_g3
drop *_tot

duplicates drop city region, force

framerge 1:1 city region, frame(countycode cityname countyname_2010)  get(countycode_2010)

frame countycode: duplicates drop cityname, force
framerge m:1 region, frame(countycode cityname) get(citycode)
replace countycode_2010 = citycode if missing(countycode_2010)
drop citycode

frame countycode{
	import excel "D:\Shared with me\qwcwork\区县名称统一\change_new.xlsx", clear firstrow

	keep *_2010
	drop if missing(countycode_2010)
	duplicates drop
	tostring countycode, gen(citycode)
	replace citycode = substr(citycode, 1,4) + "00"
	
	destring citycode, replace
	replace citycode = 110000 if  citycode == 110100
	replace citycode = 120000 if  citycode == 120100
	replace citycode = 310000 if  citycode == 310100
	replace citycode = 500000 if  citycode == 500100
	replace citycode = 500000 if  citycode == 500200
	drop if missing(countycode_2010)
	
	merge m:1 citycode using "D:\Shared with me\qwcwork\区县名称统一\citycode_merge\provincecity.dta"
	replace citycode = floor(citycode/10000)*10000 if _merge == 1
	drop _merge
	merge m:1 citycode using "D:\Shared with me\qwcwork\区县名称统一\citycode_merge\provincecity.dta", update replace
	drop _merge
	keep if mod(citycode, 10000) == 0
	drop if missing(countyname_2010)
}

framerge m:1 region, frame(countycode countyname_2010)  get(countycode_2010) suf(_pvdr)

replace countycode_2010 = countycode_2010_pvdr if missing(countycode_2010)
drop countycode_2010_pvdr

rgrflct region
destring regioncode, replace
replace countycode_2010 = regioncode if strpos(region, "省") | strpos(region, "自治区")
replace countycode_2010 = 469003 if region =="儋州市" 
replace countycode_2010 = regioncode if missing(countycode_2010) 
drop regioncode


frame countycode{
	import excel "D:\Shared with me\qwcwork\区县名称统一\change_new.xlsx", clear firstrow

	keep *_2010 *_2020
	drop if missing(countycode_2010)
	duplicates drop countycode_2010 countycode_2020, force
}
drop if missing(countycode_2010)
drop if mod(countycode_2010, 100) == 0
drop if region == "儋州市"

framerge 1:m countycode_2010, frame(countycode) get(countycode_2020 countyname_2020)

duplicates tag countycode_2010 , g(dup)
list  city region countyname_2020 if dup !=0

replace pop_g1 = pop_g1 / (dup+1)
replace pop_g2 = pop_g2 / (dup+1)
replace pop_g3 = pop_g3 / (dup+1)

bys countycode_2020: egen pop_g1_tot = sum(pop_g1)
bys countycode_2020: egen pop_g2_tot = sum(pop_g2)
bys countycode_2020: egen pop_g3_tot = sum(pop_g3)

replace pop_g1 = pop_g1_tot
replace pop_g2 = pop_g2_tot
replace pop_g3 = pop_g3_tot

duplicates drop countycode_2020, force

drop region countycode_2010 dup *tot

append using `tempdata'
save `tempdata', replace





// 2000
import delimited "C:\Users\吵雯\Desktop\2000_区县_分年龄段人口.csv", clear

drop v22-v24
drop if missing(v2)
labone
drop if missing(v1)
drop if missing(v3)
foreach var of varlist v2-v42 {
    cap replace `var' = subinstr(`var', " ", "", .)
}

destring _all, replace 


egen pop_g1 = rowtotal(v2-v5)
drop v2-v5
label var pop_g1 "age<5"

egen pop_g2 = rowtotal(v6-v30)
drop v6-v30
label var pop_g2 "5<=age<60"

egen pop_g3 = rowtotal(v31-v42)
drop v31-v42
label var pop_g3 "60<=age"

rename v1 region
gen year = 2000


drop if strpos(region, "市辖区")
drop if strpos(region, "园区")
drop if strpos(region, "市辖县")
drop if strpos(region, "直辖行政单位")

frame countycode{
	use "D:\Shared with me\qwcwork\mortality\data\2000_city_county.dta", clear 
}

replace region = "怒江傈僳族自治州" if region == "  怒江僳僳族自治州"
replace region = "淮安市" if region == "  淮阴市"
replace region = "宜宾市" if region == "  宣宾市"
replace region = "湘西土家族苗族自治州" if region == "  湘西土家族苗族自"
replace region = "保山市" if region == "  保山地区"
replace region = "巴音郭楞蒙古自治州" if region == "  巴青郭楞蒙古自治州"

gen city = region
replace city = "" if strpos(region, "    ")
carryforward city, replace

replace region = subinstr(region, " ", "", .)
replace city = subinstr(city, " ", "", .)

drop if strpos(region, "省直辖市行政单位")


replace city = "邯郸市" if region == "邯山区"
replace city = "邯郸市" if region == "丛台区"
replace city = "邯郸市" if region == "复兴区"
replace city = "邯郸市" if region == "峰峰矿区"
replace city = "邯郸市" if region == "邯郸市"
replace city = "宜昌市" if region == "宜昌市"
replace city = "宜昌市" if region == "西陵区"
replace city = "宜昌市" if region == "伍家岗区"
replace city = "宜昌市" if region == "点军区"
replace city = "宜昌市" if region == "猇亭区"

replace city = "省直辖行政单位" if region ==  "济源市"

replace city = "宜昌市" if city == "宜昌县"
replace city = "邯郸市" if city == "邯郸县"
replace city = "省直辖行政单位" if city == "省直辖市行政单位"
replace city = "省直辖行政单位" if region == "石河子市"
replace city = "省直辖行政单位" if region == "仙桃市"
replace city = "省直辖行政单位" if region == "天门市"
replace city = "省直辖行政单位" if region == "潜江市"
replace city = "省直辖行政单位" if region == "神农架林区"



replace region = "围场满族蒙古族自治县" if region == "围场满族蒙古族"
replace region = "昆都仑区" if region == "昆都伦区"
replace region = "靖宇县" if region == "靖宁县"
replace region = "木兰县" if region == "术兰县" 
replace region = "穆棱市" if region == "穆梭市" 
replace region = "绥棱县" if region == "绥梭县"
replace region = "黄浦区" if region == "南市区" & city == "上海市"
replace region = "江宁区" if region == "江宁县"
replace region = "铁西区" if region == "铁两区" & city == "四平市"
replace region = "滨湖区" if region == "郊区" & city == "无锡市"
replace region = "滨湖区" if region == "马山区"
replace region = "锡山区" if region == "锡山市"
replace region = "吴中区" if region == "吴县市"
replace region = "崇川区" if region == "祟川区"
replace region = "崇川区" if region == "祟川区"
replace region = "邗江区" if region == "邗江县"
replace region = "金华市" if region == "金华县"
replace region = "瀍河回族区" if region == "廛河回族区"

replace region = "临颍县" if region == "临颖县"
replace region = "湘西土家族苗族自治州" if region == "湘西土家族苗族自"
replace region = "达豪区" if region == "达濠区"
replace region = "连山壮族瑶族自治县" if region == "连山壮族瑶族自"
replace region = "秀山土家族苗族自治县" if region == "秀山土家族苗族自"
replace region = "酉阳土家族苗族自治县" if region == "酉阳土家族苗族自"
replace region = "彭水苗族土家族自治县" if region == "彭水苗族土家族自"
replace region = "江城哈尼族彝族自治县" if region == "江城哈尼族彝族自"
replace region = "双江拉祜族佤族布朗族傣族自治县" if region == "双江拉枯族佤族布"
replace region = "凤翔县" if region == "风翔县"
replace region = "白水县" if region == "自水县"
replace region = "榆中县" if region == "愉中县"
replace region = "阿克塞哈萨克族自治县" if region == "阿克寒哈萨克族自治县"
replace region = "积石山保安族东乡族撒拉族自治县" if region == "积石山东乡族保安族撒托族自治县"
replace region = "城西区" if region == "城两区" & city == "西宁市"
replace region = "柯坪县" if region == "扣坪县"
replace region = "淮阴区" if region == "淮阴县"
replace region = "保亭黎族苗族自治县" if region == "保亭黎族苗族自"
replace region = "琼中黎族苗族自治县" if region == "琼中黎族苗族自"

 
bys city region: egen pop_g1_tot = sum(pop_g1) 
bys city region: egen pop_g2_tot = sum(pop_g2) 
bys city region: egen pop_g3_tot = sum(pop_g3) 

replace pop_g1 = pop_g1_tot if pop_g1_tot!= pop_g1
replace pop_g2 = pop_g2_tot if pop_g2_tot!= pop_g2
replace pop_g3 = pop_g3_tot if pop_g3_tot!= pop_g3
drop *_tot

duplicates drop city region, force

framerge 1:1 city region, frame(countycode cityname regionname)  get(regioncode)

rename regioncode countycode_2000
destring countycode_2000, replace
drop if missing(countycode_2000)

frame countycode{
	import excel "D:\Shared with me\qwcwork\区县名称统一\change_new.xlsx", clear firstrow

	keep *_2000 *_2020
	drop if missing(countycode_2000)
	duplicates drop countycode_2000 countycode_2020, force
}

drop if missing(countycode_2000)
drop if mod(countycode_2000, 100) == 0
drop if region == "儋州市"

framerge 1:m countycode_2000, frame(countycode) get(countycode_2020 countyname_2020)

duplicates tag countycode_2000 , g(dup)
list  city region countyname_2020 if dup !=0

replace pop_g1 = pop_g1 / (dup+1)
replace pop_g2 = pop_g2 / (dup+1)
replace pop_g3 = pop_g3 / (dup+1)

bys countycode_2020: egen pop_g1_tot = sum(pop_g1)
bys countycode_2020: egen pop_g2_tot = sum(pop_g2)
bys countycode_2020: egen pop_g3_tot = sum(pop_g3)

replace pop_g1 = pop_g1_tot
replace pop_g2 = pop_g2_tot
replace pop_g3 = pop_g3_tot

duplicates drop countycode_2020, force

drop region countycode_2000 dup *tot

append using `tempdata'

save "D:\Shared with me\qwcwork\mortality\data\county_pop_age.dta", replace