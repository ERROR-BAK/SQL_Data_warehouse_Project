/* ============================================================
   Procedure : silver.load_silver
   Purpose   : Reload all silver tables from the bronze layer
   Usage     : exec silver.load_silver;
   ============================================================ */
create or alter procedure silver.load_silver
as
begin
    declare @start_time       datetime
          , @end_time         datetime
          , @batch_start_time datetime
          , @batch_end_time   datetime;

    begin try
        set @batch_start_time = getdate();

        print '************************************************';
        print '              SILVER LAYER LOAD';
        print '************************************************';


        /* ########################################################
           SOURCE SYSTEM: CRM
           ######################################################## */
        print '';
        print '############### CRM Tables ###############';


        /* ----- 1. Customer information ------------------------- */
        set @start_time = getdate();

        print '-> Clearing : silver.crm_cust_info';
        truncate table silver.crm_cust_info;

        print '-> Loading  : silver.crm_cust_info';
        insert into silver.crm_cust_info
        (
              cst_id
            , cst_key
            , cst_firstname
            , cst_lastname
            , cst_marital_status
            , cst_gndr
            , cst_create_date
        )
        select
              cst_id
            , cst_key
            , trim(cst_firstname) as cst_firstname
            , trim(cst_lastname)  as cst_lastname
              -- Readable marital status
            , case
                  when upper(trim(cst_marital_status)) = 'S' then 'Single'
                  when upper(trim(cst_marital_status)) = 'M' then 'Married'
                  else 'n/a'
              end as cst_marital_status
              -- Readable gender
            , case
                  when upper(trim(cst_gndr)) = 'F' then 'Female'
                  when upper(trim(cst_gndr)) = 'M' then 'Male'
                  else 'n/a'
              end as cst_gndr
            , cst_create_date
        from
        (
            select
                  *
                , row_number() over (
                      partition by cst_id
                      order by cst_create_date desc
                  ) as flag_last
            from bronze.crm_cust_info
            where cst_id is not null
        ) t
        where flag_last = 1;   -- keep only the latest row for each customer

        set @end_time = getdate();
        print '   Time taken: ' + cast(datediff(second, @start_time, @end_time) as nvarchar) + ' sec';
        print '';


        /* ----- 2. Product information -------------------------- */
        set @start_time = getdate();

        print '-> Clearing : silver.crm_prd_info';
        truncate table silver.crm_prd_info;

        print '-> Loading  : silver.crm_prd_info';
        insert into silver.crm_prd_info
        (
              prd_id
            , cat_id
            , prd_key
            , prd_nm
            , prd_cost
            , prd_line
            , prd_start_dt
            , prd_end_dt
        )
        select
              prd_id
            , replace(substring(prd_key, 1, 5), '-', '_') as cat_id     -- category part of the key
            , substring(prd_key, 7, len(prd_key))         as prd_key    -- product part of the key
            , prd_nm
            , isnull(prd_cost, 0)                         as prd_cost
              -- Line codes to full names
            , case
                  when upper(trim(prd_line)) = 'M' then 'Mountain'
                  when upper(trim(prd_line)) = 'R' then 'Road'
                  when upper(trim(prd_line)) = 'S' then 'Other Sales'
                  when upper(trim(prd_line)) = 'T' then 'Touring'
                  else 'n/a'
              end as prd_line
            , cast(prd_start_dt as date) as prd_start_dt
              -- Ends the day before the next version starts
            , cast(
                  lead(prd_start_dt) over (
                      partition by prd_key
                      order by prd_start_dt
                  ) - 1
              as date) as prd_end_dt
        from bronze.crm_prd_info;

        set @end_time = getdate();
        print '   Time taken: ' + cast(datediff(second, @start_time, @end_time) as nvarchar) + ' sec';
        print '';


        /* ----- 3. Sales details -------------------------------- */
        set @start_time = getdate();

        print '-> Clearing : silver.crm_sales_details';
        truncate table silver.crm_sales_details;

        print '-> Loading  : silver.crm_sales_details';
        insert into silver.crm_sales_details
        (
              sls_ord_num
            , sls_prd_key
            , sls_cust_id
            , sls_order_dt
            , sls_ship_dt
            , sls_due_dt
            , sls_sales
            , sls_quantity
            , sls_price
        )
        select
              sls_ord_num
            , sls_prd_key
            , sls_cust_id
              -- Integer dates to real dates (bad values become null)
            , case
                  when sls_order_dt = 0 or len(sls_order_dt) != 8 then null
                  else cast(cast(sls_order_dt as varchar) as date)
              end as sls_order_dt
            , case
                  when sls_ship_dt = 0 or len(sls_ship_dt) != 8 then null
                  else cast(cast(sls_ship_dt as varchar) as date)
              end as sls_ship_dt
            , case
                  when sls_due_dt = 0 or len(sls_due_dt) != 8 then null
                  else cast(cast(sls_due_dt as varchar) as date)
              end as sls_due_dt
              -- Fix missing or wrong sales amounts
            , case
                  when sls_sales is null
                    or sls_sales <= 0
                    or sls_sales != sls_quantity * abs(sls_price)
                      then sls_quantity * abs(sls_price)
                  else sls_sales
              end as sls_sales
            , sls_quantity
              -- Work out price when it is invalid
            , case
                  when sls_price is null or sls_price <= 0
                      then sls_sales / nullif(sls_quantity, 0)
                  else sls_price
              end as sls_price
        from bronze.crm_sales_details;

        set @end_time = getdate();
        print '   Time taken: ' + cast(datediff(second, @start_time, @end_time) as nvarchar) + ' sec';
        print '';


        /* ########################################################
           SOURCE SYSTEM: ERP
           ######################################################## */
        print '';
        print '############### ERP Tables ###############';


        /* ----- 4. Customer demographics ------------------------ */
        set @start_time = getdate();

        print '-> Clearing : silver.erp_cust_az12';
        truncate table silver.erp_cust_az12;

        print '-> Loading  : silver.erp_cust_az12';
        insert into silver.erp_cust_az12
        (
              cid
            , bdate
            , gen
        )
        select
              -- Drop the 'NAS' prefix
              case
                  when cid like 'NAS%' then substring(cid, 4, len(cid))
                  else cid
              end as cid
              -- Future birth dates are not valid
            , case
                  when bdate > getdate() then null
                  else bdate
              end as bdate
              -- Standard gender values
            , case
                  when upper(trim(gen)) in ('F', 'FEMALE') then 'Female'
                  when upper(trim(gen)) in ('M', 'MALE')   then 'Male'
                  else 'n/a'
              end as gen
        from bronze.erp_cust_az12;

        set @end_time = getdate();
        print '   Time taken: ' + cast(datediff(second, @start_time, @end_time) as nvarchar) + ' sec';
        print '';


        /* ----- 5. Customer location ---------------------------- */
        set @start_time = getdate();

        print '-> Clearing : silver.erp_loc_a101';
        truncate table silver.erp_loc_a101;

        print '-> Loading  : silver.erp_loc_a101';
        insert into silver.erp_loc_a101
        (
              cid
            , cntry
        )
        select
              replace(cid, '-', '') as cid
              -- Country codes to names, blanks to 'n/a'
            , case
                  when trim(cntry) = 'DE'                   then 'Germany'
                  when trim(cntry) in ('US', 'USA')         then 'United States'
                  when trim(cntry) = '' or cntry is null    then 'n/a'
                  else trim(cntry)
              end as cntry
        from bronze.erp_loc_a101;

        set @end_time = getdate();
        print '   Time taken: ' + cast(datediff(second, @start_time, @end_time) as nvarchar) + ' sec';
        print '';


        /* ----- 6. Product categories --------------------------- */
        set @start_time = getdate();

        print '-> Clearing : silver.erp_px_cat_g1v2';
        truncate table silver.erp_px_cat_g1v2;

        print '-> Loading  : silver.erp_px_cat_g1v2';
        insert into silver.erp_px_cat_g1v2
        (
              id
            , cat
            , subcat
            , maintenance
        )
        select
              id
            , cat
            , subcat
            , maintenance
        from bronze.erp_px_cat_g1v2;

        set @end_time = getdate();
        print '   Time taken: ' + cast(datediff(second, @start_time, @end_time) as nvarchar) + ' sec';
        print '';


        /* ----- Summary ----------------------------------------- */
        set @batch_end_time = getdate();

        print '************************************************';
        print 'Silver layer loaded successfully';
        print 'Total time: ' + cast(datediff(second, @batch_start_time, @batch_end_time) as nvarchar) + ' sec';
        print '************************************************';
    end try

    begin catch
        print '!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!';
        print 'Silver layer load failed';
        print 'Message : ' + error_message();
        print 'Number  : ' + cast(error_number() as nvarchar);
        print 'State   : ' + cast(error_state() as nvarchar);
        print '!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!';
    end catch
end
go

exec silver.load_silver;
