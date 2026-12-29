/* ============================================================
   Script  : Silver layer quality checks
   Purpose : Test the silver tables for bad keys, stray spaces,
             mixed values, wrong dates and mismatched numbers
   When    : Run after silver.load_silver, then look into
             anything that shows up
   ============================================================ */


/* ########################################################
   SOURCE SYSTEM: CRM
   ######################################################## */

/* ----- 1. silver.crm_cust_info ------------------------- */

-- 1.1  Primary key: missing or repeated IDs (should return nothing)
select
      cst_id
    , count(*)
from silver.crm_cust_info
group by cst_id
having count(*) > 1
    or cst_id is null;

-- 1.2  Extra spaces in customer key (should return nothing)
select
      cst_key
from silver.crm_cust_info
where cst_key != trim(cst_key);

-- 1.3  Review marital status values
select distinct
      cst_marital_status
from silver.crm_cust_info;


/* ----- 2. silver.crm_prd_info -------------------------- */

-- 2.1  Primary key: missing or repeated IDs (should return nothing)
select
      prd_id
    , count(*)
from silver.crm_prd_info
group by prd_id
having count(*) > 1
    or prd_id is null;

-- 2.2  Extra spaces in product name (should return nothing)
select
      prd_nm
from silver.crm_prd_info
where prd_nm != trim(prd_nm);

-- 2.3  Cost that is empty or below zero (should return nothing)
select
      prd_cost
from silver.crm_prd_info
where prd_cost < 0
   or prd_cost is null;

-- 2.4  Review product line values
select distinct
      prd_line
from silver.crm_prd_info;

-- 2.5  End date earlier than start date (should return nothing)
select
      *
from silver.crm_prd_info
where prd_end_dt < prd_start_dt;


/* ----- 3. silver.crm_sales_details --------------------- */

-- 3.1  Bad due dates (should return nothing)
--      Reads bronze, since silver already holds real dates
select
      nullif(sls_due_dt, 0) as sls_due_dt
from bronze.crm_sales_details
where sls_due_dt <= 0
   or len(sls_due_dt) != 8
   or sls_due_dt > 20500101
   or sls_due_dt < 19000101;

-- 3.2  Order placed after shipping or due date (should return nothing)
select
      *
from silver.crm_sales_details
where sls_order_dt > sls_ship_dt
   or sls_order_dt > sls_due_dt;

-- 3.3  Sales must equal quantity x price (should return nothing)
select distinct
      sls_sales
    , sls_quantity
    , sls_price
from silver.crm_sales_details
where sls_sales != sls_quantity * sls_price
   or sls_sales    is null
   or sls_quantity is null
   or sls_price    is null
   or sls_sales    <= 0
   or sls_quantity <= 0
   or sls_price    <= 0
order by
      sls_sales
    , sls_quantity
    , sls_price;


/* ########################################################
   SOURCE SYSTEM: ERP
   ######################################################## */

/* ----- 4. silver.erp_cust_az12 ------------------------- */

-- 4.1  Birth dates before 1924 or in the future
select distinct
      bdate
from silver.erp_cust_az12
where bdate < '1924-01-01'
   or bdate > getdate();

-- 4.2  Review gender values
select distinct
      gen
from silver.erp_cust_az12;


/* ----- 5. silver.erp_loc_a101 -------------------------- */

-- 5.1  Review country values
select distinct
      cntry
from silver.erp_loc_a101
order by cntry;


/* ----- 6. silver.erp_px_cat_g1v2 ----------------------- */

-- 6.1  Extra spaces in text columns (should return nothing)
select
      *
from silver.erp_px_cat_g1v2
where cat         != trim(cat)
   or subcat      != trim(subcat)
   or maintenance != trim(maintenance);

-- 6.2  Review maintenance values
select distinct
      maintenance
from silver.erp_px_cat_g1v2;
