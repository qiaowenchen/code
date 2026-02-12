global data_path "D:/cqw/data/income_pgdp"

cap frame drop income
cap frame drop county_city
frame create income
frame create county_city

use "C:\Users\cqw\project\mortality_new\data\1_data_cleaning\sample_counties.dta", clear
rename name county
expand 6
bysort county_id : gen year = 2016 + _n - 1

frame income{
    use "${data_path}/income_all.dta", clear
    rename countycode county_id
    destring county_id, replace
    drop if missing(county_id)

    drop if missing(year)
    duplicates list county_id year
}

framerge 1:1 county_id year, frame(income) get(income_percap)


frame income{
    use "${data_path}/income_wind.dta", clear
    rename regioncode county_id

    duplicates list county_id year
}
framerge 1:1 county_id year, frame(income) get(income_percap) suffix(_wind)

replace income_percap = income_percap_wind if missing( income_percap )
drop income_percap_wind

frame income{
    use "${data_path}/income_other.dta", clear
    rename regioncode county_id

    duplicates list county_id year
}
framerge 1:1 county_id year, frame(income) get(income_percap) suffix(_other)

replace income_percap = income_percap_other if missing( income_percap )
drop income_percap_other

bys county_id (year): ipolate income_percap year, gen(income_percap_interp) epolate
replace income_percap = income_percap_interp if missing( income_percap )
drop income_percap_interp


frame county_city{
    use "D:\cqw\data\income_pgdp\2023民政部区县数据.dta", clear
    duplicates drop cityname, force
}
keep if missing( income_percap )
duplicates drop county_id , force
framerge m:1 cityname, frame(county_city cityname) get(provincename)

