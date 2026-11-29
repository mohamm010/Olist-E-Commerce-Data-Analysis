# Olist E-Commerce Data Analysis

## Project Overview

An end-to-end data analysis project focused on exploring the Brazilian E-Commerce Public Dataset by Olist. The project uses Python and PostgreSQL to prepare, validate, and analyze e-commerce data, uncovering insights into business performance, sales activity, payment behavior, product performance, delivery operations, and customer purchasing patterns.

## Business Objectives

The project aims to:

- Examine order trends and purchasing patterns.
- Evaluate sales performance and payment behavior.
- Identify high-performing products and product categories.
- Assess delivery performance and its relationship with customer satisfaction.
- Analyze customer purchasing frequency and segment customers based on their order behavior.
- Assess data quality and ensure consistency across related datasets.

## Technology Stack

| Technology | Purpose |
|---|---|
| Python | Data cleaning and preparation |
| Pandas | Data manipulation and validation |
| Jupyter Notebook | Exploratory Data Analysis |
| PostgreSQL | Relational data storage and querying |
| SQL | Business and operational analysis |
| Git & GitHub | Version control |

## Data Source

**Brazilian E-Commerce Public Dataset by Olist**

Source: [Kaggle – Brazilian E-Commerce Public Dataset](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce)

The dataset contains information about customers, orders, products, sellers, payments, reviews, and geolocation.

The original and processed datasets are excluded from this repository. Users can obtain the data directly from the original Kaggle source.

## Methodology

### 1. Exploratory Data Analysis

Initial data exploration was conducted using Python, Pandas, and Jupyter Notebook to examine dataset structures, distributions, missing values, and potential quality issues.

### 2. Data Cleaning and Preparation

The preparation process included:

- Removing exact duplicate records from the geolocation dataset.
- Handling whitespace-only review comments.
- Converting date columns into appropriate datetime formats.
- Preparing the datasets for relational database loading.

### 3. Data Quality Validation

Data quality checks were performed to assess:

- Missing values in primary key candidates.
- Duplicate values in primary key candidates.
- Referential integrity between related datasets.
- Invalid foreign key references.

### 4. Database Development

PostgreSQL was used to establish a relational database consisting of nine interconnected tables covering the main business entities and transactions.

The database schema reflects the relationships between customers, orders, products, sellers, payments, reviews, and geolocation data.

### 5. SQL Analysis

The analytical phase consists of **39 SQL queries** organized into five business-focused areas:

| Analysis Area | Focus |
|---|---|
| Orders Analysis | Order status distribution, monthly trends, growth, and geographic distribution |
| Sales & Payments Analysis | Payment methods, payment trends, installment behavior, and order payment values |
| Products Analysis | Product performance, category contribution, sales trends, and freight impact |
| Delivery & Reviews Analysis | Delivery duration, on-time performance, delivery delays, and customer reviews |
| Customer Analysis | Purchase frequency, customer segmentation, repeat purchasing, and historical payment behavior |

The analysis applies SQL techniques including Common Table Expressions (CTEs), window functions, aggregate functions, conditional expressions, ranking functions, date operations, and statistical functions.

## Project Status

The initial version of the project has been published. Further query execution, result validation, and documentation refinements are ongoing.

## Author

**Mohammed Abdelsattar**

[GitHub Profile](https://github.com/mohamm010)
