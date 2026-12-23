/*
===============================================================================
Stored Procedure: bronze.load_bronze
===============================================================================
Purpose:
    Loads raw data from CRM and ERP CSV files into the bronze layer.

What it does:
    1. Truncates each bronze table.
    2. Loads fresh data using BULK INSERT.
    3. Prints the load time for each table and for the whole batch.
    4. Prints error details if the load fails.

Parameters:
    None.

Usage:
    EXEC bronze.load_bronze;

Warning:
    This deletes all existing data in the bronze tables before loading.

Note:
    Update the file paths to match your machine before running.
===============================================================================
*/

create or alter procedure bronze.load_bronze as
begin
    declare @start_time datetime, @end_time datetime ,@batch_start_time DATETIME,@batch_end_time DATETIME;

    begin try
        set @batch_start_time=GETDATE();
        print '======================================================';
        print 'loading bronze layer';
        print '======================================================';

        print '-----------------------------------------------';
        print 'loading crm tables';
        print '-----------------------------------------------';

        set @start_time = getdate();
        print '>> truncating table: bronze.crm_cust_info';
        truncate table bronze.crm_cust_info;

        print '>> inserting data into: bronze.crm_cust_info';
        bulk insert bronze.crm_cust_info
        from 'C:\Users\bilal\Downloads\sql-data-warehouse-project-main\01_datasets\source_crm\cust_info.csv'
        with (
            firstrow = 2,
            fieldterminator = ',',
            tablock
        );
        set @end_time = getdate();
        print '>> load duration: ' + cast(datediff(second, @start_time, @end_time) as nvarchar) + ' seconds';
        print '>> ---------------------------';

        set @start_time = getdate();
        print '>> truncating table: bronze.crm_prd_info';
        truncate table bronze.crm_prd_info;

        print '>> inserting data into: bronze.crm_prd_info';
        bulk insert bronze.crm_prd_info
        from 'C:\Users\bilal\Downloads\sql-data-warehouse-project-main\01_datasets\source_crm\prd_info.csv'
        with (
            firstrow = 2,
            fieldterminator = ',',
            tablock
        );
        set @end_time = getdate();
        print '>> load duration: ' + cast(datediff(second, @start_time, @end_time) as nvarchar) + ' seconds';
        print '>> ---------------------------';

        set @start_time = getdate();
        print '>> truncating table: bronze.crm_sales_details';
        truncate table bronze.crm_sales_details;

        print '>> inserting data into: bronze.crm_sales_details';
        bulk insert bronze.crm_sales_details
        from 'C:\Users\bilal\Downloads\sql-data-warehouse-project-main\01_datasets\source_crm\sales_details.csv'
        with (
            firstrow = 2,
            fieldterminator = ',',
            tablock
        );
        set @end_time = getdate();
        print '>> load duration: ' + cast(datediff(second, @start_time, @end_time) as nvarchar) + ' seconds';
        print '>> ---------------------------';

        print '-----------------------------------------------';
        print 'loading erp tables';
        print '-----------------------------------------------';

        set @start_time = getdate();
        print '>> truncating table: bronze.erp_loc_a101';
        truncate table bronze.erp_loc_a101;

        print '>> inserting data into: bronze.erp_loc_a101';
        bulk insert bronze.erp_loc_a101
        from 'C:\Users\bilal\Downloads\sql-data-warehouse-project-main\01_datasets\source_erp\loc_a101.csv'
        with (
            firstrow = 2,
            fieldterminator = ',',
            tablock
        );
        set @end_time = getdate();
        print '>> load duration: ' + cast(datediff(second, @start_time, @end_time) as nvarchar) + ' seconds';
        print '>> ---------------------------';

        set @start_time = getdate();
        print '>> truncating table: bronze.erp_cust_az12';
        truncate table bronze.erp_cust_az12;

        print '>> inserting data into: bronze.erp_cust_az12';
        bulk insert bronze.erp_cust_az12
        from 'C:\Users\bilal\Downloads\sql-data-warehouse-project-main\01_datasets\source_erp\cust_az12.csv'
        with (
            firstrow = 2,
            fieldterminator = ',',
            tablock
        );
        set @end_time = getdate();
        print '>> load duration: ' + cast(datediff(second, @start_time, @end_time) as nvarchar) + ' seconds';
        print '>> ---------------------------';

        set @start_time = getdate();
        print '>> truncating table: bronze.erp_px_cat_g1v2';
        truncate table bronze.erp_px_cat_g1v2;

        print '>> inserting data into: bronze.erp_px_cat_g1v2';
        bulk insert bronze.erp_px_cat_g1v2
        from 'C:\Users\bilal\Downloads\sql-data-warehouse-project-main\01_datasets\source_erp\px_cat_g1v2.csv'
        with (
            firstrow = 2,
            fieldterminator = ',',
            tablock
        );
        set @end_time = getdate();
        print '>> load duration: ' + cast(datediff(second, @start_time, @end_time) as nvarchar) + ' seconds';
        print '>> ---------------------------';

        set @batch_end_time = GETDATE();
        print'==============================='
        print'loading bronze layer is completed';
        print '-total load duration: '+cast(datediff(second,@batch_start_time,@batch_end_time) as nvarchar)+'seconds';
        print'==============================='

    end try
    begin catch
        print '======================================';
        print 'error occurred during loading bronze layer';
        print 'Error Message: ' + error_message();
        print 'Error Number: ' + cast(error_number() as varchar);
        print 'Error State: ' + cast(error_state() as varchar);
        print '======================================';
    end catch
end
GO

exec bronze.load_bronze;
