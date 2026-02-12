program define constraints
    * Constraints for age-specific responses, input is the the beta prefix for poly1-poly3 of specific age groups and the number of that group. 
    args betaprefix incomevar ginivar age polynum templevel
    * Assumption #2: Good money.
    forv poly = 1/`polynum' {
        gen beta_`betaprefix'`poly'_gm = beta_`betaprefix'`poly'
    }
    local line "_b[`age'.age3#c.temp1_26#c.`incomevar']*temp1_`templevel'"
    forv poly = 2/`polynum' {
        local add = "+ _b[`age'.age3#c.temp`poly'_26#c.`incomevar']*temp`poly'_`templevel'"
        local line "`line' `add'"
    }
    gen mareff_income = `line'

    gen deltaincome = `incomevar' - `incomevar'_baseline

    forv poly = 1/`polynum' {
        gen beta_`betaprefix'`poly'_ajm = beta_`betaprefix'`poly' - _b[`age'.age3#c.temp`poly'_26#c.`incomevar']*deltaincome
        replace beta_`betaprefix'`poly'_gm = beta_`betaprefix'`poly'_ajm if mareff_income > 0
        gen beta_`betaprefix'`poly'_gm_bg = beta_`betaprefix'`poly'_gm
    }
    
    * Assumption #3: Bad gini.
    local line "_b[`age'.age3#c.temp1_26#c.`ginivar']*temp1_`templevel'"
    forv poly = 2/`polynum' {
        local add = "+ _b[`age'.age3#c.temp`poly'_26#c.`ginivar']*temp`poly'_`templevel'"
        local line "`line' `add'"
    }
    gen mareff_gini = `line'

    gen deltagini = `ginivar' - `ginivar'_baseline

    forv poly = 1/`polynum' {
        gen beta_`betaprefix'`poly'_ajm_ajg = beta_`betaprefix'`poly'_gm - _b[`age'.age3#c.temp`poly'_26#c.`ginivar']*deltagini
        replace beta_`betaprefix'`poly'_gm_bg = beta_`betaprefix'`poly'_ajm_ajg if mareff_gini < 0
    }

    * Assumption #1: Weak monotonicity.
    // gen dr_`betaprefix'_nocl_`templevel' = beta_`betaprefix'1*temp1_`templevel' + beta_`betaprefix'2*temp2_`templevel' + beta_`betaprefix'3*temp3_`templevel' + beta_`betaprefix'4*temp4_`templevel'
    // gen dr_`betaprefix'_gm_only_`templevel' = beta_`betaprefix'1_gm*temp1_`templevel' + beta_`betaprefix'2_gm*temp2_`templevel' + beta_`betaprefix'3_gm*temp3_`templevel' + beta_`betaprefix'4_gm*temp4_`templevel'
    gen dr_`betaprefix'_gm_bg_`templevel' = beta_`betaprefix'1_gm_bg*temp1_`templevel' + beta_`betaprefix'2_gm_bg*temp2_`templevel' + beta_`betaprefix'3_gm_bg*temp3_`templevel' + beta_`betaprefix'4_gm_bg*temp4_`templevel'
    
    replace dr_`betaprefix'_gm_bg_`templevel' = 0 if dr_`betaprefix'_gm_bg_`templevel' < 0

    if "`templevel'" == "hot" {
        gen dr_hot_cm = .
        bys id temp_year income_year gini_year (temp1_`templevel'): replace dr_hot_cm = ///
            cond(_n == 1,  dr_`betaprefix'_gm_bg_`templevel', ///
            max( dr_`betaprefix'_gm_bg_`templevel', dr_hot_cm[_n-1]))
        gen dr_`betaprefix'_`templevel' = .
        replace dr_`betaprefix'_`templevel' = dr_hot_cm 
    }
    if "`templevel'" == "cold" {
        gen dr_cold_cm = .
        gsort id temp_year income_year gini_year -temp1_`templevel'
        by id temp_year income_year gini_year: replace dr_cold_cm = ///
            cond(_n == 1, dr_`betaprefix'_gm_bg_`templevel', ///
            max(dr_`betaprefix'_gm_bg_`templevel', dr_cold_cm[_n-1]))
        gen dr_`betaprefix'_`templevel' = .
        replace dr_`betaprefix'_`templevel' = dr_cold_cm 
    }
    drop dr_`betaprefix'_gm_bg_`templevel' dr_`templevel'* mareff_* deltaincome deltagini beta_`betaprefix'*_gm beta_`betaprefix'*_ajm beta_`betaprefix'*_gm_bg beta_`betaprefix'*_ajm_ajg
end









*************************************************
*This command is adapted from the following code*
*************************************************
// * Assumption #2: Good money.
// foreach poly in 1 2 3{
//     gen beta`poly'_gm = beta`poly'
// }
// gen mareff_income = _b[3.age3#c.tavg_poly_1_GMFD#c.loggdppc_adm1_avg]*`tempvar' ///
//                     + _b[3.age3#c.tavg_poly_2_GMFD#c.loggdppc_adm1_avg]*(dailytemp^2 - mmt^2) ///
//                     + _b[3.age3#c.tavg_poly_3_GMFD#c.loggdppc_adm1_avg]*(dailytemp^3 - mmt^3)

// gen deltaincome = loggdppc - loggdppc_baseline

// foreach poly in 1 2 3{
//     gen beta`poly'_ajm = beta`poly' - _b[3.age3#c.tavg_poly_`poly'_GMFD#c.loggdppc_adm1_avg]*deltaincome
//     replace beta`poly'_gm = beta`poly'_ajm if mareff_income > 0
//     gen beta`poly'_gm_bg = beta`poly'_gm
// }

// * Assumption #3: Bad gini.
// gen mareff_gini = _b[3.age3#c.tavg_poly_1_GMFD#c.gini]*`tempvar' ///
//                     + _b[3.age3#c.tavg_poly_2_GMFD#c.gini]*(dailytemp^2 - mmt^2) ///
//                     + _b[3.age3#c.tavg_poly_3_GMFD#c.gini]*(dailytemp^3 - mmt^3)

// gen deltagini = gini - gini_baseline

// foreach poly in 1 2 3{
//     gen beta`poly'_ajm_ajg = beta`poly'_gm - _b[3.age3#c.tavg_poly_`poly'_GMFD#c.gini]*deltagini
//     replace beta`poly'_gm_bg = beta`poly'_ajm_ajg if mareff_gini < 0
// }


// * Assumption #1: Weak monotonicity.
// gen dr_noclipped = beta1*`tempvar' + beta2*(dailytemp^2 - mmt^2) + beta3*(dailytemp^3 - mmt^3)
// gen dr_gm_only = beta1_gm*(dailytemp-mmt) + beta2_gm*(dailytemp^2-mmt^2) + beta3_gm*(dailytemp^3-mmt^3)
// gen response = beta1_gm_bg*`tempvar' + beta2_gm_bg*(dailytemp^2 - mmt^2) + beta3_gm_bg*(dailytemp^3 - mmt^3)

// replace response = 0 if response < 0
// gen dr_hot = .
// replace dr_hot = response if dailytemp >= mmt
// bys hierid (dailytemp): gen dr_hot_cm = .
// bys hierid (dailytemp): replace dr_hot_cm = ///
//     cond(_n == 1, dr_hot, ///
//     max(dr_hot, dr_hot_cm[_n-1]))

// gen dr_cold = .
// replace dr_cold = response if dailytemp < mmt
// gen dr_cold_cm = .
// gsort hierid -dailytemp
// by hierid: replace dr_cold_cm = ///
//     cond(_n == 1, dr_cold, ///
//     max(dr_cold, dr_cold_cm[_n-1]))

// gen dr_allpred = .
// replace dr_allpred = dr_hot_cm if dailytemp >= mmt
// replace dr_allpred = dr_cold_cm if dailytemp < mmt
