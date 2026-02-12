import delimited "C:\Users\cqw\project\mortality_new\data\raw\分省年度数据.csv", clear
drop in 1/4
drop in 32/33
keep v1
rename v1 province
rgrflct province
rename regioncode pvcode
gen pvcode_2 = substr(pvcode, 1, 2)

expand 12

bys pvcode: gen month = _n

gen season = .
label define season_lbl 1 "春" 2 "夏" 3 "秋" 4 "冬"
label values season season_lbl


replace season = 1 if (month == 3 | month == 4 | month == 5) &  ///
    pvcode == "110000" 
replace season = 2 if (month == 6 | month == 7 | month == 8) &  ///
    pvcode == "110000"
replace season = 3 if (month == 9 | month == 10) &  ///
    pvcode == "110000"
replace season = 4 if (month == 11 | month == 12 | month == 1 | month == 2) &  ///
    pvcode == "110000"

replace season = 1 if (month == 3 | month == 4 | month == 5) &  ///
    pvcode == "120000" 
replace season = 2 if (month == 6 | month == 7 | month == 8) &  ///
    pvcode == "120000"
replace season = 3 if (month == 9 | month == 10) &  ///
    pvcode == "120000"
replace season = 4 if (month == 11 | month == 12 | month == 1 | month == 2) &  ///
    pvcode == "120000"

replace season = 1 if (month == 3 | month == 4 | month == 5) &  ///
    pvcode == "130000" 
replace season = 2 if (month == 6 | month == 7 | month == 8) &  ///
    pvcode == "130000"
replace season = 3 if (month == 9 | month == 10) &  ///
    pvcode == "130000"
replace season = 4 if (month == 11 | month == 12 | month == 1 | month == 2) &  ///
    pvcode == "130000"

replace season = 1 if (month == 3 | month == 4 | month == 5) &  ///
    pvcode == "140000" 
replace season = 2 if (month == 6 | month == 7 | month == 8) &  ///
    pvcode == "140000"
replace season = 3 if (month == 9 | month == 10) &  ///
    pvcode == "140000"
replace season = 4 if (month == 11 | month == 12 | month == 1 | month == 2) & ///
    pvcode == "140000"

replace season = 1 if (month == 4 | month == 5 | month == 6) &  ///
    pvcode == "150000" 
replace season = 2 if (month == 7) &  ///
    pvcode == "150000"
replace season = 3 if (month == 8 | month == 9 | month == 10) &  ///
    pvcode == "150000"
replace season = 4 if (month == 11 | month == 12 | month == 1 | month == 2 | month == 3) & ///
    pvcode == "150000"

replace season = 1 if (month == 4 | month == 5 | month == 6) &  ///
    pvcode == "210000" 
replace season = 2 if (month == 7 | month == 8) & ///
    pvcode == "210000"
replace season = 3 if  (month == 9 | month == 10) &  ///
    pvcode == "210000"
replace season = 4 if (month == 11 | month == 12 | month == 1 | month == 2 | month == 3) & ///
    pvcode == "210000"

replace season = 1 if (month == 4 | month == 5 | month == 6) &  ///
    pvcode == "220000" 
replace season = 2 if (month == 7) & ///
    pvcode == "220000"
replace season = 3 if (month == 8 | month == 9 | month == 10) &  ///
    pvcode == "220000"
replace season = 4 if (month == 11 | month == 12 | month == 1 | month == 2 | month == 3) & ///
    pvcode == "220000"

replace season = 1 if (month == 4 | month == 5 | month == 6) &  ///
    pvcode == "230000" 
replace season = 2 if (month == 7) & ///
    pvcode == "230000"
replace season = 3 if (month == 8 | month == 9 | month == 10) &  ///
    pvcode == "230000"
replace season = 4 if (month == 11 | month == 12 | month == 1 | month == 2 | month == 3) & ///
    pvcode == "230000"

replace season = 1 if (month == 3 | month == 4 | month == 5 | month == 6) &  ///
    pvcode == "310000" 
replace season = 2 if (month == 7 | month == 8 | month == 9) & ///
    pvcode == "310000"
replace season = 3 if (month == 10 | month == 11) & ///
    pvcode == "310000"
replace season = 4 if (month == 12 | month == 1 | month == 2) & ///
    pvcode == "310000"

replace season = 1 if (month == 3 | month == 4 | month == 5) &  ///
    pvcode == "320000" 
replace season = 2 if (month == 6 | month == 7 | month == 8) & ///
    pvcode == "320000"
replace season = 3 if (month == 9 | month == 10 | month == 11) & ///
    pvcode == "320000"
replace season = 4 if (month == 12 | month == 1 | month == 2) & ///
    pvcode == "320000"

replace season = 1 if (month == 3 | month == 4 | month == 5) &  ///
    pvcode == "330000" 
replace season = 2 if (month == 6 | month == 7 | month == 8 | month == 9) & ///
    pvcode == "330000"
replace season = 3 if (month == 10 | month == 11) & ///
    pvcode == "330000"
replace season = 4 if (month == 12 | month == 1 | month == 2) & ///
    pvcode == "330000"

replace season = 1 if (month == 3 | month == 4 | month == 5) &  ///
    pvcode == "340000" 
replace season = 2 if (month == 6 | month == 7 | month == 8) & ///
    pvcode == "340000"
replace season = 3 if (month == 9 | month == 10 | month == 11) & ///
    pvcode == "340000"
replace season = 4 if (month == 12 | month == 1 | month == 2) & ///
    pvcode == "340000"

replace season = 1 if (month == 12 | month == 1 | month == 2 | month == 3 | month == 4 | month == 5) &  ///
    pvcode == "350000" 
replace season = 2 if (month == 6 | month == 7 | month == 8 | month == 9) & ///
    pvcode == "350000"
replace season = 3 if  (month == 10 | month == 11) & ///
    pvcode == "350000"

replace season = 1 if (month == 3 | month == 4 | month == 5) &  ///
    pvcode == "360000" 
replace season = 2 if (month == 6 | month == 7 | month == 8 | month == 9) & ///
    pvcode == "360000"
replace season = 3 if (month == 10 | month == 11) & ///
    pvcode == "360000"
replace season = 4 if (month == 12 | month == 1 | month == 2) & ///
    pvcode == "360000"

replace season = 1 if (month == 3 | month == 4 | month == 5) &  ///
    pvcode == "370000" 
replace season = 2 if (month == 6 | month == 7 | month == 8) & ///
    pvcode == "370000"
replace season = 3 if (month == 9 | month == 10 | month == 11) & ///
    pvcode == "370000"
replace season = 4 if (month == 12 | month == 1 | month == 2) & ///
    pvcode == "370000"

replace season = 1 if (month == 3 | month == 4 | month == 5) &  ///
    pvcode == "410000" 
replace season = 2 if (month == 6 | month == 7 | month == 8) & ///
    pvcode == "410000"
replace season = 3 if (month == 9 | month == 10 | month == 11) & ///
    pvcode == "410000"
replace season = 4 if (month == 12 | month == 1 | month == 2) & ///
    pvcode == "410000"

replace season = 1 if (month == 3 | month == 4 | month == 5) &  ///
    pvcode == "420000" 
replace season = 2 if (month == 6 | month == 7 | month == 8 | month == 9) & ///
    pvcode == "420000"
replace season = 3 if (month == 10 | month == 11) & ///
    pvcode == "420000"
replace season = 4 if (month == 12 | month == 1 | month == 2) & ///
    pvcode == "420000"

replace season = 1 if (month == 3 | month == 4 | month == 5) &  ///
    pvcode == "430000" 
replace season = 2 if (month == 6 | month == 7 | month == 8 | month == 9) & ///
    pvcode == "430000"
replace season = 3 if (month == 10 | month == 11) & ///
    pvcode == "430000"
replace season = 4 if (month == 12 | month == 1 | month == 2) & ///
    pvcode == "430000"

replace season = 1 if (month == 2 | month == 3 | month == 4) &  ///
    pvcode == "440000" 
replace season = 2 if (month == 5 | month == 6 | month == 7 | month == 8 | month == 9 | month == 10) & ///
    pvcode == "440000"
replace season = 3 if (month == 11 | month == 12 | month == 1) & ///
    pvcode == "440000"

replace season = 1 if (month == 2 | month == 3 | month == 4) &  ///
    pvcode == "450000" 
replace season = 2 if (month == 5 | month == 6 | month == 7 | month == 8 | month == 9 | month == 10) & ///
    pvcode == "450000"
replace season = 3 if (month == 11 | month == 12 | month == 1) & ///
    pvcode == "450000"

replace season = 1 if (month == 2 | month == 3) &  ///
    pvcode == "460000" 
replace season = 2 if (month == 4 | month == 5 | month == 6 | month == 7 | month == 8 | month == 9 | month == 10) & ///
    pvcode == "460000"
replace season = 3 if (month == 11 | month == 12 | month == 1) & ///
    pvcode == "460000"

replace season = 1 if (month == 2 | month == 3 | month == 4 | month == 5) &  ///
    pvcode == "500000" 
replace season = 2 if (month == 6 | month == 7 | month == 8 | month == 9) & ///
    pvcode == "500000"
replace season = 3 if (month == 10 | month == 11) & ///
    pvcode == "500000"
replace season = 4 if (month == 12 | month == 1) & ///
    pvcode == "500000"

replace season = 1 if (month == 2 | month == 3 | month == 4 | month == 5) &  ///
    pvcode == "510000" 
replace season = 2 if (month == 6 | month == 7 | month == 8) & ///
    pvcode == "510000"
replace season = 3 if (month == 9 | month == 10 | month == 11) & ///
    pvcode == "510000"
replace season = 4 if (month == 12 | month == 1) & ///
    pvcode == "510000"

replace season = 1 if  (month == 3 | month == 4 | month == 5 |  month == 6 | month == 7 | month == 8 | month == 9) &  ///
    pvcode == "520000" 
replace season = 3 if  (month == 10 | month == 11) & ///
    pvcode == "520000"
replace season = 4 if (month == 12 | month == 1 | month == 2) & ///
    pvcode == "520000"

replace season = 1 if (month == 2 | month == 3 | month == 4 | month == 5 |  month == 6 | month == 7 | month == 8 | month == 9) &  ///
    pvcode == "530000" 
replace season = 3 if  (month == 10 | month == 11 | month == 12 | month == 1) & ///
    pvcode == "530000"

replace season = 1 if  (month == 3 | month == 4 | month == 5 |  month == 6 | month == 7 | month == 8 | month == 9) &  ///
    pvcode == "540000" 
replace season = 3 if  (month == 10 | month == 11) & ///
    pvcode == "540000"
replace season = 4 if (month == 12 | month == 1 | month == 2) & ///
    pvcode == "540000"

replace season = 1 if (month == 3 | month == 4 | month == 5) &  ///
    pvcode == "610000" 
replace season = 2 if (month == 6 | month == 7 | month == 8) & ///
    pvcode == "610000"
replace season = 3 if (month == 9 | month == 10 | month == 11) & ///
    pvcode == "610000"
replace season = 4 if (month == 12 | month == 1 | month == 2) & ///
    pvcode == "610000"

replace season = 1 if (month == 3 | month == 4 | month == 5 | month == 6) &  ///
    pvcode == "620000" 
replace season = 2 if month == 7 & ///
    pvcode == "620000"
replace season = 3 if (month == 8 | month == 9 | month == 10) &  ///
    pvcode == "620000"
replace season = 4 if (month == 11 | month == 12 | month == 1 | month == 2) & ///
    pvcode == "620000"

replace season = 1 if (month == 4 | month == 5 | month == 6 | month == 7 | month == 8) &  ///
    pvcode == "630000" 
replace season = 3 if (month == 9 | month == 10) &  ///
    pvcode == "630000"
replace season = 4 if (month == 11 |  month == 12 | month == 1 | month == 2 | month == 3) & ///
    pvcode == "630000"

replace season = 1 if (month == 3 | month == 4 | month == 5) & ///
    pvcode == "640000" 
replace season = 2 if (month == 6 | month == 7 | month == 8) & ///
    pvcode == "640000"
replace season = 3 if (month == 9 | month == 10) &  ///
    pvcode == "640000"
replace season = 4 if (month == 11 | month == 12 | month == 1 | month == 2) & ///
    pvcode == "640000"

replace season = 1 if (month == 4 | month == 5) & ///
    pvcode == "650000" 
replace season = 2 if (month == 6 | month == 7 | month == 8) & ///
    pvcode == "650000"
replace season = 3 if (month == 9 | month == 10) &  ///
    pvcode == "650000"
replace season = 4 if (month == 11 | month == 12 | month == 1 | month == 2 | month == 3) & ///
    pvcode == "650000"

save "C:/Users/cqw/project/mortality_new/data/2_estimation/province_season.dta", replace