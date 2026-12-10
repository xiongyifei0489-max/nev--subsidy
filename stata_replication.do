*==============================================================
* Subsidy withdrawal and R&D in China's NEV supply chain
* Stata replication of python_replication.py -- Stata 15+, no external packages
* Input: firm_year_panel.csv (30 firms x 2017-2022). Output: stata_replication.log
*==============================================================
clear all
set more off
set seed 2026
capture log close
log using stata_replication.log, replace text

import delimited "firm_year_panel.csv", clear encoding("utf-8") varnames(1)
capture confirm string variable code
if _rc == 0 {
    destring code, replace force        // "002594" -> 2594
}
capture drop pc_index

*--- variables -------------------------------------------------
gen double lnratio = ln(rd/rev)
gen double rd_ta   = rd/ta
gen byte   post    = (year>=2019)

* reconstruct the PCA inputs: 2017-18 mean R&D intensity, by firm
gen double rd_tmp = rd_ratio if year<=2018
bysort code: egen double rd_pre = mean(rd_tmp)
drop rd_tmp

*--- exposure index: PCA on three pre-policy proxies -----------
*    Stata's pca works on the correlation matrix, matching numpy's
*    correlation-based decomposition once variables are standardised.
preserve
    keep code nev rd_pre sector_score
    duplicates drop
    pca nev rd_pre sector_score
    predict double pc1
    quietly correlate pc1 nev
    if r(r) < 0 {
        quietly replace pc1 = -pc1        // eigenvector sign is arbitrary
    }
    quietly summarize pc1
    gen double pc_std = (pc1 - r(mean))/r(sd)
    quietly correlate pc_std nev
    display as text "check: corr(index, nev) = " as result %5.3f r(r) ///
        as text "   (target 0.930)"
    keep code pc_std
    tempfile idx
    save `idx'
restore
merge m:1 code using `idx', nogenerate
rename pc_std pc_index
xtset code year

*==============================================================
* 1. conventional binary DiD -- the null
*==============================================================
gen double purepost = pure*post
display as text _n "--- 1. binary DiD (pure-play vs diversified)"
xtreg lnratio purepost ln_size roa lev i.year, fe vce(cluster code)
lincom purepost

*==============================================================
* 2. stratified DiD: top vs bottom exposure tercile
*==============================================================
display as text _n "--- 2. stratified: High vs Low tercile"
preserve
    keep if inlist(ter,"High","Low")
    gen byte   t     = (ter=="High")
    gen double tpost = t*post
    xtreg lnratio tpost ln_size roa lev i.year, fe vce(cluster code)
    lincom tpost
    scalar b_strat = _b[tpost]

    quietly xtreg lnratio ln_size roa lev i.year, fe
    quietly predict double ehat, e
    quietly predict double yhat, xb
    quietly levelsof code, local(firms)
    matrix B = J(1999,1,.)
    forvalues r = 1/1999 {
        quietly gen double w = .
        foreach f of local firms {
            local s = cond(runiform()<0.5,-1,1)
            quietly replace w = `s' if code==`f'
        }
        quietly gen double ystar = yhat + ehat*w
        quietly xtreg ystar tpost ln_size roa lev i.year, fe
        matrix B[`r',1] = _b[tpost]
        quietly drop w ystar
    }
    capture drop B exceed
    quietly svmat B, names(col)
    quietly gen byte exceed = abs(B) >= abs(b_strat)
    quietly summarize exceed
    display as text "wild cluster bootstrap p = " as result %5.3f r(mean)
restore

*==============================================================
* 3. main specification: continuous exposure x post
*==============================================================
display as text _n "--- 3. continuous exposure x post (main)"
gen double pcpost = pc_index*post
xtreg lnratio pcpost ln_size roa lev i.year, fe vce(cluster code)
lincom pcpost
scalar b_main = _b[pcpost]

quietly xtreg lnratio ln_size roa lev i.year, fe
quietly predict double ehat, e
quietly predict double yhat, xb
quietly levelsof code, local(firms)
matrix B = J(1999,1,.)
forvalues r = 1/1999 {
    quietly gen double w = .
    foreach f of local firms {
        local s = cond(runiform()<0.5,-1,1)
        quietly replace w = `s' if code==`f'
    }
    quietly gen double ystar = yhat + ehat*w
    quietly xtreg ystar pcpost ln_size roa lev i.year, fe
    matrix B[`r',1] = _b[pcpost]
    quietly drop w ystar
}
capture drop B exceed
quietly svmat B, names(col)
quietly gen byte exceed = abs(B) >= abs(b_main)
quietly summarize exceed
display as text "wild cluster bootstrap p = " as result %5.3f r(mean)

*==============================================================
* 4. event study, base year 2018 -- no pre-trend
*==============================================================
display as text _n "--- 4. event study (base 2018)"
foreach y in 2017 2019 2020 2021 2022 {
    quietly gen double pc_e`y' = pc_index*(year==`y')
}
xtreg lnratio pc_e2017 pc_e2019 pc_e2020 pc_e2021 pc_e2022 ///
      ln_size roa lev i.year, fe vce(cluster code)
foreach y in 2017 2019 2020 2021 2022 {
    lincom pc_e`y'
}

*==============================================================
* 5. other outcomes and robustness
*==============================================================
display as text _n "--- 5a. log R&D spending"
xtreg lnrd pcpost ln_size roa lev i.year, fe vce(cluster code)
lincom pcpost

display as text _n "--- 5b. R&D over assets"
xtreg rd_ta pcpost ln_size roa lev i.year, fe vce(cluster code)
lincom pcpost

display as text _n "--- 5c. drop BYD (002594) and CATL (300750)"
xtreg lnratio pcpost ln_size roa lev i.year if !inlist(code,2594,300750), ///
      fe vce(cluster code)
lincom pcpost

display as text _n "--- 5d. drop charging infrastructure"
xtreg lnratio pcpost ln_size roa lev i.year if sector!="Charging", ///
      fe vce(cluster code)
lincom pcpost

display as text _n "--- done. expected: -0.295 / -0.204 / -0.149 / -0.104 / -0.001"
log close
