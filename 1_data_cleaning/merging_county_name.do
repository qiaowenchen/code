use "C:\Users\cqw\project\mortality_new\data\raw\CDC_0000totl.dta", clear

duplicates drop county_id, force
keep county_id

cap frame create counties
frame counties{
	import excel "D:\Shared with me\qwcwork\区县名称统一\change_new.xlsx", clear
	nrow
	duplicates drop countycode_2016, force
	destring countycode_2016, replace
}

framerge 1:1 county_id, frame(counties countycode_2016) get(countyname_2016)

frame counties{
	import excel "D:\Shared with me\qwcwork\区县名称统一\change_new.xlsx", clear
	nrow
	duplicates drop countycode_2017, force
	destring countycode_2017, replace
}

framerge 1:1 county_id, frame(counties countycode_2017) get(countyname_2017)

frame counties{
	import excel "D:\Shared with me\qwcwork\区县名称统一\change_new.xlsx", clear
	nrow
	duplicates drop countycode_2018, force
	destring countycode_2018, replace
}

framerge 1:1 county_id, frame(counties countycode_2018) get(countyname_2018)

frame counties{
	import excel "D:\Shared with me\qwcwork\区县名称统一\change_new.xlsx", clear
	nrow
	duplicates drop countycode_2019, force
	destring countycode_2019, replace
}

framerge 1:1 county_id, frame(counties countycode_2019) get(countyname_2019)

frame counties{
	import excel "D:\Shared with me\qwcwork\区县名称统一\change_new.xlsx", clear
	nrow
	duplicates drop countycode_2020, force
	destring countycode_2020, replace
}

framerge 1:1 county_id, frame(counties countycode_2020) get(countyname_2020)

frame counties{
	import excel "D:\Shared with me\qwcwork\区县名称统一\change_new.xlsx", clear
	nrow
	duplicates drop countycode_2021, force
	destring countycode_2021, replace
}

framerge 1:1 county_id, frame(counties countycode_2021) get(countyname_2021)

gen countyname = countyname_2021
replace countyname = countyname_2020 if countyname == ""
replace countyname = countyname_2019 if countyname == ""
replace countyname = countyname_2018 if countyname == ""
replace countyname = countyname_2017 if countyname == ""
replace countyname = countyname_2016 if countyname == ""

keep county_id countyname

list if missing(countyname)
replace countyname = "中山市" if county_id == 442000
replace countyname = "嘉峪关市" if county_id == 620200

frame counties{
	import delimited "C:\Users\cqw\project\mortality_new\data\raw\map_counties.csv", clear
	duplicates list gb
	tostring gb, gen(gb_str)
	gen county_id = (substr(gb_str, 4, 9))
	destring county_id, replace
}

framerge 1:1 county_id, frame(counties) get(name gb)

tostring county_id, gen(county_id_str)
gen citycode_4 = substr(county_id_str, 1, 4)
gen citycode = citycode_4 + "00"
drop county_id_str citycode_4
replace citycode = "419001" if county_id == 419001
replace citycode = "429006" if county_id == 429006
replace citycode = "469001" if county_id == 469001
replace citycode = "469002" if county_id == 469002
replace citycode = "469006" if county_id == 469006
replace citycode = "469021" if county_id == 469021
replace citycode = "469026" if county_id == 469026
replace citycode = "469029" if county_id == 469029

export delimited using "C:\Users\cqw\project\mortality_new\data\merging_county_name.csv", replace

