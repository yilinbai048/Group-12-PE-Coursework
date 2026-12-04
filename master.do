* ============================================
* Master Do-file
* Group 12 - PE Coursework
* Trade Openness and Foreign Direct Investment
* ============================================

clear all
set more off
capture log close

* Run this script from the repository root

* Create output directories
capture mkdir "data/processed"
capture mkdir "results"

* Start the master log
log using "results/master_log.log", text replace

* 1. Data Cleaning
do "code/12.4_data clean.do"

* 2. RQ1 Analysis
do "code/12.4_RQ1.do"

* 3. Merge WGI and Geographic Region Data
do "code/12.4_merge rq2.do"

* 4. RQ2 Analysis
do "code/12.4_rq2.do"

* 5. RQ3 Analysis
* To be added when the RQ3 script is finalised

* Close the master log
log close

display "All analyses completed successfully."
