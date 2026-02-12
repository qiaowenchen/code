
// 加载死亡率数据
use "${data_path}/2_estimation/CDC_000age.dta", clear

gen age3 = .
replace age3 = 1 if age == 1 | age == 2
replace age3 = 3 if age == 7
replace age3 = 2 if age3 == .
label define age_label 1 "age<5" 2 "5<=age<60" 3 "age>=60"
bys county_id ymvar age3: egen death_age = total(Total_death)
drop age
duplicates drop county_id ymvar age3, force

// // 生成所有组合
// levelsof county_id, local(ids)
// levelsof ymvar, local(ymvars)

// fillin county_id ymvar age3

// // 找出哪些组合没有观测（即新生成的，原数据没有的）
// list county_id ymvar age if _fillin==1
// count if _fillin==1

gen date = dofm(ymvar)
gen year = year(date)
gen month = month(date)
tostring year, replace
gen str2 month_str = string(month, "%02.0f")
gen ymvar_str = year + "-" + month_str
drop date month_str
destring year, replace
drop if year >= 2021

gen monthday = .
replace monthday = 31 if inlist(month,1,3,5,7,8,10,12)
replace monthday = 30 if inlist(month,4,6,9,11)
replace monthday = 28 if month == 2 & mod(year,4) != 0
replace monthday = 29 if month == 2 & mod(year,4) == 0