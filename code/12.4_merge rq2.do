clear all
set more off

* Define file paths
local main_file "data/processed/12.2_balanced_panel_2005_2024.dta"
local excel_file "data/raw/WDIdata.xlsx"
local sheets "va pv ge rq rl cc"

* ==========================================
* 1. Extract Governance Indicators from Six Excel Worksheets
* ==========================================
foreach s of local sheets {
    import excel using "`excel_file'", sheet("`s'") firstrow clear
    
    * Identify variable names (Code, Year, Governance Estimate)
    unab allvars : _all
    local code_var ""
    local year_var ""
    local gov_var ""
    
    foreach v of local allvars {
        if strpos(lower("`v'"), "code") > 0 local code_var "`v'"
        if strpos(lower("`v'"), "year") > 0 local year_var "`v'"
        if strpos(lower("`v'"), "governance") > 0 & strpos(lower("`v'"), "estimate") > 0 local gov_var "`v'"
    }
    
    * Use fallback column positions if variable names are not identified
    if "`code_var'" == "" local code_var : word 1 of `allvars'
    if "`year_var'" == "" local year_var : word 3 of `allvars'
    if "`gov_var'" == "" local gov_var : word 9 of `allvars' 
    
    * Standardise merge keys: uppercase country codes and numeric years
    capture tostring `code_var', replace format(%12.0f)
    rename `code_var' code
    replace code = upper(strtrim(code))
    
    capture destring `year_var', replace force
    rename `year_var' year
    
    * Extract governance estimates and remove duplicates
    rename `gov_var' est_`s'
    capture destring est_`s', replace force
    
    keep code year est_`s'
    drop if missing(code) | missing(year)
    duplicates drop code year, force
    
    * Save temporary datasets
    tempfile tf_`s'
    save "`tf_`s''", replace
}

* ==========================================
* 2. Load the Main Dataset and Standardise Merge Keys
* ==========================================
use "`main_file'", clear

* Ensure consistent country code and year formats across datasets
capture rename CODE code
capture rename YEAR year
capture tostring code, replace format(%12.0f)
replace code = upper(strtrim(code))
capture destring year, replace force

* ==========================================
* 3. Merge the Six Governance Indicators
* ==========================================
foreach s of local sheets {
    * Perform a one-to-one merge, retaining only country-year observations in the main panel
    merge 1:1 code year using "`tf_`s''", keep(master match)
    drop _merge
}

* ==========================================
* 4. Sort and Save the Merged WGI Dataset
* ==========================================
sort code year
save "data/processed/merged_WGI_panel.dta", replace

* ==========================================
* 5. Extract geographic region
* ==========================================
import excel using "`excel_file'", sheet("pv") clear

keep C D
drop in 1

rename C code
rename D region

replace code = upper(strtrim(code))
replace region = strtrim(region)

drop if missing(code) | missing(region)

duplicates drop code region, force

isid code

tempfile region_data
save "`region_data'", replace

* ==========================================
* 6. Merge geographic region
* ==========================================
use "data/processed/merged_WGI_panel.dta", clear

merge m:1 code using "`region_data'", keep(master match)

tab _merge
assert _merge == 3
assert !missing(region)

drop _merge

* ==========================================
* 7. Check and save final dataset
* ==========================================
tab region

isid code year
assert _N == 1640

sort code year

save "data/processed/merged_WGI_panel_region.dta", replace
