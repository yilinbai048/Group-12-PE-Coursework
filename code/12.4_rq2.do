* RQ2: Trade openness and FDI across PISI groups
clear all
set more off

cd "~/Desktop/data1"
use "merged_WGI_panel_region.dta", clear

* 1. gen ln
generate double ln_population = ln(pop)
generate double ln_gdppc = ln(gdp_pc)

xtset country_id year

* 2. 构建等权 PISI
egen double z_pv = std(est_pv)
egen double z_ge = std(est_ge)
egen double z_rl = std(est_rl)
generate double PISI = (z_pv + z_ge + z_rl) / 3

* 3. Index Sensitivity Analysis
* 3.1 Alternative weighting schemes
gen double pisi_equal = PISI
gen double pisi_pv = 0.50*z_pv + 0.25*z_ge + 0.25*z_rl
gen double pisi_ge = 0.25*z_pv + 0.50*z_ge + 0.25*z_rl
gen double pisi_rl = 0.25*z_pv + 0.25*z_ge + 0.50*z_rl

* 3.2 Country-level index sensitivity
preserve

collapse (mean) pisi_equal pisi_pv pisi_ge pisi_rl, by(code)

assert _N == 82

* Pearson correlation
pwcorr pisi_equal pisi_pv pisi_ge pisi_rl, sig

* Spearman rank correlation
spearman pisi_equal pisi_pv pisi_ge pisi_rl

* 3.3 Classification stability

foreach s in equal pv ge rl {
    xtile group_`s' = pisi_`s', nq(3)
    tab group_`s'
}

* Compare alternative groups with equal-weighted groups

foreach s in pv ge rl {
    tab group_equal group_`s'

    count if group_equal != group_`s'

    display "Countries reclassified (`s'): " r(N)

    display "Reclassification rate (%): " 100*r(N)/_N

    display "Classification agreement (%): " 100*(1-r(N)/_N)
}

restore

* 4. 按经济体 2005–2024 年平均 PISI 的三分位分组 Classification of PISI Groups
* 每个经济体只参与一次切点计算
tempfile pisi_groups

preserve
collapse (mean) mean_pisi = PISI, by(code)
xtile stability_group = mean_pisi, nq(3)

label define pisi_group_lbl 1 "Low PISI" 2 "Middle PISI" 3 "High PISI"
label values stability_group pisi_group_lbl

* 此处显示各组经济体数
tabulate stability_group

save "`pisi_groups'"
restore

merge m:1 code using "`pisi_groups'", assert(match) nogen

* 4. 三组分别跑基准回归
reghdfe fdi trade inflation ln_population ln_gdppc ///
    if stability_group == 1, ///
    absorb(country_id year) vce(cluster country_id)
estimates store pisi_low

reghdfe fdi trade inflation ln_population ln_gdppc ///
    if stability_group == 2, ///
    absorb(country_id year) vce(cluster country_id)
estimates store pisi_mid

reghdfe fdi trade inflation ln_population ln_gdppc ///
    if stability_group == 3, ///
    absorb(country_id year) vce(cluster country_id)
estimates store pisi_high

* 5. 并排展示三组回归
esttab pisi_low pisi_mid pisi_high, ///
    mtitles("Low PISI" "Middle PISI" "High PISI") ///
    b(4) se(4) star(* 0.10 ** 0.05 *** 0.01) ///
    stats(N r2_within, fmt(0 4) ///
    labels("Observations" "Within R-squared"))

* 6. Chow-type coefficient equality test（因为组间系数检验做出来有点不好看，但是交互项是好看的，所以说我在想要不要就先分组回归一下得到系数，再做这个交互项，不做组间系数了）
reghdfe fdi ib1.stability_group##(c.trade c.inflation ///
    c.ln_population c.ln_gdppc), ///
    absorb(country_id stability_group#year) ///
    vce(cluster country_id)

* Low PISI vs Middle PISI
test 2.stability_group#c.trade = 0

* Low PISI vs High PISI
test 3.stability_group#c.trade = 0

* Middle PISI vs High PISI
test 2.stability_group#c.trade = 3.stability_group#c.trade

* Overall test
test (2.stability_group#c.trade = 0) ///
     (3.stability_group#c.trade = 0)
	 
* 8. Continuous Interaction Model
reghdfe fdi c.trade##c.PISI ///
    inflation ln_population ln_gdppc, ///
    absorb(country_id year) ///
    vce(cluster country_id)

estimates store pisi_interaction

* Test the interaction term
test c.trade#c.PISI = 0


* 9. Marginal Effects Analysis

summarize PISI if e(sample), detail

local p10 = r(p10)
local p25 = r(p25)
local p50 = r(p50)
local p75 = r(p75)
local p90 = r(p90)

margins, dydx(trade) ///
    at(PISI=(`p10' `p25' `p50' `p75' `p90'))

marginsplot, ///
    yline(0, lpattern(dash)) ///
    title("Marginal Effect of Trade Openness on FDI") ///
    xtitle("Political and Institutional Stability Index") ///
    ytitle("Marginal Effect of Trade Openness")
