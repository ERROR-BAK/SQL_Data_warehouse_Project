-- =====================================================
-- Create Database and Schemas
-- =====================================================
-- Purpose:
-- This script creates a new database named DataWarehouse
-- and sets up three schemas for the Medallion Architecture:
--
-- Bronze: Stores raw data from source systems.
-- Silver: Stores cleaned and transformed data.
-- Gold: Stores business-ready data for analytics and reporting.
-- =====================================================

-- Step 1: Create the Data Warehouse Database
USE master;
GO

CREATE DATABASE DataWarehouse;
GO

-- Step 2: Switch to the DataWarehouse Database
USE DataWarehouse;
GO

-- Step 3: Create Bronze Schema (Raw Data Layer)
CREATE SCHEMA bronze;
GO

-- Step 4: Create Silver Schema (Cleaned Data Layer)
CREATE SCHEMA silver;
GO

-- Step 5: Create Gold Schema (Analytics Layer)
CREATE SCHEMA gold;
GO
