qui{
forv age = 1/3 {
    local templist 40 35 30 10
    * 2. loop over the 4 temperature points and get the marginal effect
    local i = 1
    foreach t in `templist' {
        * 2.1 estimate the marginal effects of income
        lincom (  _b[`age'.age3#c.temp1_26_met#c.pre_lnincome3_ihs] * (`t' - 26) ///
                + _b[`age'.age3#c.temp2_26_met#c.pre_lnincome3_ihs] * (`t'*`t' - 26*26) ///
                + _b[`age'.age3#c.temp3_26_met#c.pre_lnincome3_ihs] * (`t'*`t'*`t' - 26*26*26) ///
                + _b[`age'.age3#c.temp4_26_met#c.pre_lnincome3_ihs] * (`t'*`t'*`t'*`t' - 26*26*26*26))

            * store the 2 parameters into macro
            local point_est_`i'_inc 	= `r(estimate)'
            local se_`i'_inc  			= `r(se)'

        * 2.2 estimate the marginal effects of Tbar
        lincom (  _b[`age'.age3#c.temp1_26_met#c.gini] * (`t' - 26) ///
                + _b[`age'.age3#c.temp2_26_met#c.gini] * (`t'*`t' - 26*26) ///
                + _b[`age'.age3#c.temp3_26_met#c.gini] * (`t'*`t'*`t' - 26*26*26)  ///
                + _b[`age'.age3#c.temp4_26_met#c.gini] * (`t'*`t'*`t'*`t' - 26*26*26*26))

            * store the 2 parameters into macro
            local point_est_`i'_gini 	= `r(estimate)'
            local se_`i'_gini  		= `r(se)'
        local i = `i' + 1
    }


    * 3. get parameters of the regression
    local N_obs  = `e(N)'
    local r2 = `e(r2_a)'


    * 1. set up the table
    clear 
    local N : word count `templist'

    set obs `N'
    gen T = .
    forv i = 1(1)`N' {
        replace T = `: word `i' of `templist'' in `i'
    }


    * 2. fill in the estimations

    gen point_est_inc = .
    gen se_inc = .
    gen point_est_gini = .
    gen se_gini = .

    forvalues n = 1(1)`N' {
        replace point_est_inc 	= `point_est_`n'_inc' in `n'
        replace se_inc 			= `se_`n'_inc' in `n'
        replace point_est_gini 	= `point_est_`n'_gini' in `n'
        replace se_gini 			= `se_`n'_gini' in `n'
    }


    * 3. calculate significance level
    foreach covariate in "inc" "gini" {
        gen t_stats_`covariate' 	= abs(point_est_`covariate'/se_`covariate')
        gen p_`covariate' 		= 0
        replace p_`covariate' 	= 1 if t_stats_`covariate' > 1.645
        replace p_`covariate' 	= 2 if t_stats_`covariate' > 1.960
        replace p_`covariate' 	= 3 if t_stats_`covariate' > 2.576
        drop t_stats_`covariate' 
    }


    order T *inc *gini 

    * 4. export to table
    * 4.1 change p value to stars

    foreach covariate in "inc" "gini" {
        tostring p_`covariate', replace
        replace p_`covariate' = "" if p_`covariate' == "0"
        replace p_`covariate' = "*" if p_`covariate' == "1"
        replace p_`covariate' = "**" if p_`covariate' == "2"
        replace p_`covariate' = "***" if p_`covariate' == "3"
    }
    *

    * 4.2 reshape to long (with point estimates in row1 and se in row2)
    foreach covariate in "inc" "gini" {
        rename point_est_`covariate' `covariate'_par1
        rename se_`covariate' 		`covariate'_par2
        rename p_`covariate' 		`covariate'_star1
        gen `covariate'_star2 = ""
    }

    *
    reshape long inc_par inc_star gini_par gini_star ///
                , i(T) j(row)


    * keep the order of T
    gen order = -T
    sort order row
    drop order


    * 4.3 add N and R2 for each regression
    local new = `N'*2 + 3
    set obs `new'
    local a = `N'*2 + 3
    local b = `N'*2 + 2
    forvalues j = 1(1)4{
        replace inc_par = `N_obs' in `a'
        replace inc_par = `r2' in `b'
    }
    *

    * 4.4 clean
    * (1) keep 3 decimal digit
    local precision 3
    replace T = . if row== 2
    format *_par %10.`precision'f
    * (2) add brackets for SEs
    tostring *_par, replace usedisplayformat force

    foreach covariate in "inc" "gini" {
        replace `covariate'_par = "(" + `covariate'_par + ")" if row == 2
        * correct the N and r2 row
        replace `covariate'_par = "" if _n > `N'*2 & `covariate'_par == "."

    }
    * correct the N row: not 3 decimal digit
    replace inc_par = substr(inc_par,1,5) if _n == `a'
    * (3) correct the first column
    tostring T, replace force
    replace T = T + "℃" if row == 1
    replace T = "" if row != 1
    // replace T = "N" if _n == `a'
    // replace T = "Adj R-squared" if _n == `b'

    foreach covariate in "inc" "gini" {
        replace `covariate'_par = `covariate'_par + `covariate'_star
    }

    drop *_star row

    * 4.5 add in fixed effects
    // local new = `N'*2 + 3 + 3
    // set obs `new'
    // replace T = "County Year FE" 			if _n == `N'*2 + 3 + 1
    // replace inc_par = "Yes"		if _n == `N'*2 + 3 + 1
    // replace T = "County Age FE" 		if _n == `N'*2 + 3 + 2
    // replace inc_par = "Yes"		if _n == `N'*2 + 3 + 2
    // replace T = "Age Month FE" 		if _n == `N'*2 + 3 + 3
    // replace inc_par = "Yes"		if _n == `N'*2 + 3 + 3

    rename inc_par lnIncome
    rename gini_par Gini

    local output_path "${REPO}/output/tables"
    noisily export delimited using "`output_path'/interacted_marginaleffects_age`age'.csv", replace
}
}