clear all
set more off

* 设置文件路径
cd "~/Desktop/data1"
local main_file "12.2_balanced_panel_2005_2024.dta"
local excel_file "WDIdata.xlsx"
local sheets "va pv ge rq rl cc"

* ==========================================
* 1. 循环处理 Excel 的 6 个工作表，提取数据
* ==========================================
foreach s of local sheets {
    import excel using "`excel_file'", sheet("`s'") firstrow clear
    
    * 智能匹配变量名 (Code, Year, Governance estimate)
    unab allvars : _all
    local code_var ""
    local year_var ""
    local gov_var ""
    
    foreach v of local allvars {
        if strpos(lower("`v'"), "code") > 0 local code_var "`v'"
        if strpos(lower("`v'"), "year") > 0 local year_var "`v'"
        if strpos(lower("`v'"), "governance") > 0 & strpos(lower("`v'"), "estimate") > 0 local gov_var "`v'"
    }
    
    * 如果未识别出表头，使用备用列索引
    if "`code_var'" == "" local code_var : word 1 of `allvars'
    if "`year_var'" == "" local year_var : word 3 of `allvars'
    if "`gov_var'" == "" local gov_var : word 9 of `allvars' 
    
    * 清洗合并键：国家代码统一转为大写字符串，年份强制转为数值型
    capture tostring `code_var', replace format(%12.0f)
    rename `code_var' code
    replace code = upper(strtrim(code))
    
    capture destring `year_var', replace force
    rename `year_var' year
    
    * 提取治理指标数据并去重
    rename `gov_var' est_`s'
    capture destring est_`s', replace force
    
    keep code year est_`s'
    drop if missing(code) | missing(year)
    duplicates drop code year, force
    
    * 保存临时文件
    tempfile tf_`s'
    save "`tf_`s''", replace
}

* ==========================================
* 2. 加载主文件并统一合并键格式
* ==========================================
use "`main_file'", clear

* 确保主文件的国家代码和年份格式与 Excel 端完全一致
capture rename CODE code
capture rename YEAR year
capture tostring code, replace format(%12.0f)
replace code = upper(strtrim(code))
capture destring year, replace force

* ==========================================
* 3. 循环合并 6 个指标的临时文件
* ==========================================
foreach s of local sheets {
    * 一对一合并，且仅保留主面板中存在的国家-年份
    merge 1:1 code year using "`tf_`s''", keep(master match)
    drop _merge
}

* ==========================================
* 4. 排序并保存最终结果
* ==========================================
sort code year
save "merged_WGI_panel.dta", replace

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
use "merged_WGI_panel.dta", clear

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

save "merged_WGI_panel_region.dta", replace
