drop if missing(var2)
drop var3-var7
labone
drop in 1
rename var1 regioncode
rename var2 regionname
gen citycode = regioncode
replace citycode = "" if !(substr(regioncode, 5, 6) == "00")
carryforward citycode, replace
gen cityname = regionname
replace cityname = "" if  !(substr(regioncode, 5, 6) == "00")
carryforward cityname , replace
gen provincecode = regioncode
replace provincecode = "" if  !(substr(regioncode, 3, 6) == "0000")
carryforward provincecode, replace
gen provincename = regionname
replace provincename = "" if  !(substr(regioncode, 3, 6) == "0000")
carryforward provincename , replace

replace cityname = "省直辖行政单位" if cityname == "三亚市" & regionname !="三亚市"
replace cityname = "省直辖行政单位" if regionname == "石河子市"
replace cityname = "省直辖行政单位" if regionname == "仙桃市"
replace cityname = "省直辖行政单位" if regionname == "天门市"
replace cityname = "省直辖行政单位" if regionname == "潜江市"
replace cityname = "省直辖行政单位" if regionname == "神农架林区"


save "D:\Shared with me\qwcwork\mortality\data\2000_city_county.dta", replace