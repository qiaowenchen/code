qui{

local incomevar $incomevar
local temp $temp_var
local min = 10
local max = 40
local obs = `max' - `min' + 1
local omit = 26
local gini = scalar(gini_median)

local intervars `incomevar' gini
local q1 10
local q2 50
local q3 90

estimates use "$data_path/2_estimation/poly4_`temp'`omit'_age_spec_`incomevar'_gini.ster"

cap frame drop covars
frame put county_id year `intervars', into(covars)
frame covars{
    duplicates drop county_id year, force
    drop county_id year 
    foreach var of local intervars {
    qui centile `var', centile(`q1' `q2' `q3')
    gen `var'_q1 = r(c_1)
    local `var'_q1 : display %6.2f r(c_1)
    gen `var'_q2 = r(c_2)
    local `var'_q2 : display %6.2f r(c_2)
    gen `var'_q3 = r(c_3)
    local `var'_q3 : display %6.2f r(c_3)
    }
    drop `intervars'
    gen id = _n
}


preserve
clear
set obs `obs'
gen temp1_`omit'_`temp' = .
gen `incomevar' = .
gen gini = .
gen death_rate = .
replace temp1_`omit'_`temp' = _n + `min' - 1
forvalues k = 2/4 {
	gen temp`k'_`omit'_`temp' = temp1_`omit'_`temp' ^ `k'
}

replace gini = `gini'

gen id = _n
framerge 1:1 id, frame(covars) get(_all)
cap drop yhat_* lowerci_* upperci_* se_*


foreach `incomevar'q in "q1" "q2" "q3" {
    foreach giniq in "q1" "q2" "q3" {
        foreach age in "1" "2" "3" {
        local line = "_b[`age'.age3#c.temp1_`omit'_`temp']*(temp1_`omit'_`temp' - `omit')"
        foreach k of numlist 2/4 {
            local add = "+ _b[`age'.age3#c.temp`k'_`omit'_`temp']*(temp`k'_`omit'_`temp' - `omit'^`k')"
            local line "`line' `add'"
            }
            foreach var of local intervars {
                foreach k of numlist 1/4 {
                    local add = "+ _b[`age'.age3#c.temp`k'_`omit'_`temp'#c.`var'] * (temp`k'_`omit'_`temp' - `omit'^`k') * `var'_``var'q'"
                    local line "`line' `add'"
                    }
                }
            // di "`line'"
            qui predictnl yhat_``incomevar'q'_`giniq'_`age' = `line', se(se_``incomevar'q'_`giniq'_`age') ci(lowerci_``incomevar'q'_`giniq'_`age' upperci_``incomevar'q'_`giniq'_`age')
        }
    }
}

foreach `incomevar'q in "q1" "q2" "q3" {
    foreach giniq in "q1" "q2" "q3" {
        local ytitle " "
        if "``incomevar'q'" == "q1" {
            local ytitle "Deaths per 100,000"
        }
        local xtitle " "
        if "`giniq'" == "q1" {
            local xtitle "Temperature (°C)"
        }
        foreach age in 1 2 3 {
            tw (rarea  upperci_``incomevar'q'_`giniq'_`age' lowerci_``incomevar'q'_`giniq'_`age' temp1_`omit'_`temp', col("198 212 234%60") lpattern(dash_dot)) ///
            (line yhat_``incomevar'q'_`giniq'_`age' temp1_`omit'_`temp', lw(medthick) lc("45 45 114")) ///
        , yline(0, lcolor(red) lwidth(vthin)) ///
        legend(off) /// 
        ytitle("`ytitle'", size(3)) ylabel(-2(2)6, labsize(2)) xlabel(10(5)40, labsize(2)) ///
        xtitle("`xtitle'", size(3)) plotregion(color(white)) graphregion(color(white)) name("income``incomevar'q'_gini`giniq'_`age'", replace) ///
        subtitle("Income: ```incomevar'q''th Gini: ``giniq''th", size(3)) 
        }
    }
}

restore

local output_path "${REPO}/output/figures"
foreach age in 1 2 3 {
    local combinegraphs
    foreach giniq in "q3" "q2" "q1"{
        foreach incomeq in  "q1" "q2" "q3"{
            local combinegraphs "`combinegraphs' income`incomeq'_gini`giniq'_`age'"
        }
    }
    graph combine `combinegraphs', cols(3) name("age`age'", replace) ///
        ysize(3) xsize(3) graphregion(color(white))
    noisily graph export "`output_path'/interact_age`age'.png", name(age`age') replace
}
}