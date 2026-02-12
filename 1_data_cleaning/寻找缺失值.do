use "${data_path}/2_estimation/CDC_000age.dta", clear

// 生成所有组合
levelsof county_id, local(ids)
levelsof ymvar, local(ymvars)
local ages 1 2 3 4 5 6 7

fillin county_id ymvar age

// 找出哪些组合没有观测（即新生成的，原数据没有的）
list county_id ymvar age if _fillin==1