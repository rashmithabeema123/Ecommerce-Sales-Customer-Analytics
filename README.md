# E-Commerce Sales & Customer Analytics

## Project Overview

An end-to-end data analytics project using the Brazilian Olist
e-commerce dataset to analyze sales performance, customer behavior,
product performance, delivery efficiency and payment trends.

The project follows a structured data analytics workflow, from
business requirements and data preparation to interactive dashboard
development, testing and business recommendations.

## Business Objectives

- Analyze sales performance and monthly trends.
- Identify top-performing products and geographical regions.
- Understand customer purchasing behavior.
- Perform RFM-based customer segmentation.
- Evaluate delivery performance and customer satisfaction.
- Analyze seller performance and payment preferences.
- Provide data-driven business recommendations.

## Tools and Technologies

| Tool | Purpose |
|---|---|
| Python | Data cleaning, ETL, EDA and customer segmentation |
| Pandas & NumPy | Data manipulation and analysis |
| Matplotlib & Seaborn | Data visualization |
| MySQL | Database development and business analysis |
| SQL | Data extraction, joins, aggregation and validation |
| Power BI | Data modeling, DAX and interactive dashboards |
| Microsoft Excel | Reporting and documentation |
| Jupyter Notebook | Python development and analysis |

## Dataset

Brazilian E-Commerce Public Dataset by Olist.

- Source datasets: 9
- Original records: 1,550,922
- Cleaned records: 1,289,094
- Total orders: 99,441
- Historical e-commerce data from 2016 to 2018

Dataset source:
https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce

## Project Workflow

1. Business Requirements
2. Project Planning
3. Data Collection
4. Data Understanding
5. Data Profiling
6. Data Cleaning
7. ETL Development
8. Database Development
9. Data Modeling
10. Exploratory Data Analysis
11. SQL Business Analysis
12. Customer Segmentation
13. Dashboard Development
14. Testing and Validation
15. Business Recommendations
16. Project Documentation

## Data Model

The analytical database uses a fact constellation schema
with four fact tables and four core dimension tables.

### Fact Tables

- Fact Sales
- Fact Orders
- Fact Payments
- Fact Reviews

### Dimension Tables

- Dimension Customer
- Dimension Product
- Dimension Seller
- Dimension Date

An additional RFM customer segmentation table is used in Power BI.

## Key Performance Indicators

| KPI | Result |
|---|---:|
| Total GMV | R$13,221,498.11 |
| Total Orders | 99,441 |
| Total Customers | 96,096 |
| Delivered Orders | 96,478 |
| Average Order Value | R$137.04 |
| Repeat Purchase Rate | 3.00% |
| Cancellation Rate | 0.63% |
| On-Time Delivery Rate | 93.15% |
| Average Delivery Time | 12.62 days |
| Average Review Score | 4.09 / 5 |
| Segmented Customers | 93,358 |

GMV represents delivered merchandise value excluding freight.
It does not represent business profit.

## Power BI Dashboard

The interactive dashboard consists of five analytical pages.

### 1. Executive Overview

![Executive Overview](Screenshots/01_Executive_Overview.png)

### 2. Sales & Product Analysis

![Sales and Product Analysis](Screenshots/02_Sales_Product_Analysis.png)

### 3. Customer & RFM Analysis

![Customer RFM Analysis](Screenshots/03_Customer_RFM_Analysis.png)

### 4. Delivery & Customer Satisfaction

![Delivery Analysis](Screenshots/04_Delivery_Customer_Satisfaction.png)

### 5. Seller & Payment Analysis

![Seller Payment Analysis](Screenshots/05_Seller_Payment_Analysis.png)

## Key Business Insights

- The platform generated approximately R$13.22 million in
  delivered merchandise value.
- The repeat purchase rate was only 3%, indicating an
  opportunity to improve customer retention.
- Approximately 93.15% of eligible deliveries were on time.
- Credit cards were the dominant payment method.
- Delivery performance varied across geographical regions.
- RFM segmentation helped identify different customer groups
  based on purchasing behavior.

## Business Recommendations

- Introduce targeted customer retention campaigns.
- Develop loyalty programs for repeat customers.
- Improve logistics in regions with longer delivery times.
- Monitor product category and seller performance.
- Investigate negative customer reviews.
- Use customer segmentation to support personalized marketing.

## Repository Structure

- Python/ - Jupyter notebooks and ETL pipeline
- SQL/ - Database scripts and business analysis queries
- Documentation/ - Project documentation and analytical reports
- Data_Model/ - Analytical data model resources
- Reports/ - EDA and customer segmentation visualizations
- PowerBI/ - Power BI dashboard resources
- Screenshots/ - Dashboard previews

## How to Reproduce the Project

1. Download the original dataset from Kaggle.
2. Install the required Python libraries.
3. Configure the local project paths.
4. Execute the Python notebooks in numerical order.
5. Configure MySQL and execute the relevant database scripts.
6. Configure Power BI data sources and refresh the dashboard.

Local file paths and database connection settings must be
updated for each environment.

## Project Limitations

- The analysis is based on historical data.
- Product costs and profit information are not available.
- RFM segmentation represents a historical customer snapshot.
- Business recommendations are analytical suggestions,
  not measured business outcomes.

## Skills Demonstrated

- Data Cleaning and Transformation
- Exploratory Data Analysis
- ETL Pipeline Development
- SQL Business Analysis
- Relational Database Design
- Dimensional Data Modeling
- RFM Customer Segmentation
- DAX and KPI Reporting
- Interactive Dashboard Development
- Data Validation
- Business Insights and Reporting

## Author

**Kuna Rashmitha**

Computer Science Graduate | Aspiring Data Analyst

GitHub: https://github.com/rashmithabeema123

LinkedIn: https://www.linkedin.com/in/rashmitha-kuna-4b9452313
