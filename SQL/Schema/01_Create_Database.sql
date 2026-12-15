-- Project: E-Commerce Sales & Customer Analytics
-- Phase: Database Development
-- Purpose: Create the project database

CREATE DATABASE IF NOT EXISTS ecommerce_analytics
CHARACTER SET utf8mb4
COLLATE utf8mb4_0900_ai_ci;

USE ecommerce_analytics;

SELECT DATABASE() AS active_database;