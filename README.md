# Customer Segmentation, Retention Modeling, and Marketing Allocation

## Project Overview

This project analyzes household shopping behavior using the Complete Journey grocery dataset.

The purpose of the project is to identify:

- High-value loyal customers
- Customers with growth potential
- Customers for whom expensive marketing may not be worthwhile

The analysis recommends how to allocate a fixed \$1,000,000 marketing budget.

## Business Question

Given information available at the end of the feature period, what is the probability that a household will make at least one purchase during the holdout period?

The unit of analysis is one household.

## Observation Periods

- Feature period: January 1–September 30, 2017
- Holdout period: October 1–December 31, 2017
- Outcome: Whether a household returned during the holdout period

A household is coded as:

- `retained = 1`: purchased during the holdout period
- `retained = 0`: did not purchase during the holdout period

## Data

The project uses the Complete Journey R package and includes:

- Transaction data
- Product data
- Demographic data

Customer-level features include:

- Recency
- Frequency
- Total spending
- Average basket size
- Product diversity
- Category count
- Household demographic information when available

## Project Structure

```         
customer-segmentation-retention/
├── customer_segmentation_report.qmd
├── 01_data_preparation_pca_clustering.R
├── 03_logistic_regression.R
├── 04_budget_allocation.R
├── README.md
└── figures/
```

## File Descriptions

### `01_data_preparation_pca_clustering.R`

This script:

- Loads the Complete Journey data
- Creates the transaction date
- Divides transactions into feature and holdout periods
- Creates customer-level features
- Calculates the retention outcome
- Performs principal component analysis
- Performs k-means clustering
- Creates cluster profiles

### `03_logistic_regression.R`

This script:

- Prepares the modeling data
- Splits households into training and testing data
- Fits three logistic regression models
- Compares behavioral variables with PCA models
- Calculates ROC-AUC
- Creates a confusion matrix
- Calculates sensitivity, specificity, and precision
- Creates an ROC curve
- Creates a calibration plot
- Compares probability cutoffs
- Evaluates performance by customer segment
- Checks multicollinearity

### `04_budget_allocation.R`

This script:

- Fits the final PCA-plus-cluster model using all households
- Predicts return probabilities
- Summarizes the customer segments
- Creates the \$1,000,000 marketing allocation table

### `customer_segmentation_report.qmd`

This Quarto document contains the complete written analysis, tables, figures, results, and business recommendations. It is rendered to an HTML report.

## Required R Packages

Install the required packages using:

```         
install.packages(c(
  "tidyverse",
  "tidymodels",
  "factoextra",
  "cluster",
  "car",
  "knitr",
  "scales"
))
```

Install the Complete Journey package if necessary:

```         
install.packages("completejourney")
```

## How to Reproduce the Analysis

Open R or RStudio in the project folder and run the scripts in this order:

```         
source("01_data_preparation_pca_clustering.R")
source("03_logistic_regression.R")
source("04_budget_allocation.R")
```

The logistic regression script uses the data objects created by the first script. The budget allocation script uses the completed segmentation and modeling results.

## How to Render the Report

Open `customer_segmentation_report.qmd` in RStudio and click the **Render** button.

The report can also be rendered from the terminal using:

```         
quarto render customer_segmentation_report.qmd
```

This creates an HTML report containing the final analysis.

## Main Results

### PCA Results

The first three principal components explain approximately 96.2% of the total variation:

- PC1 explains approximately 70.5%
- PC2 explains approximately 17.7%
- PC3 explains approximately 8.0%

PC1 primarily represents overall customer engagement and value. PC2 represents shopping style, especially the relationship between shopping frequency and basket size. PC3 is mainly related to customer recency.

### K-Means Results

The final analysis uses three customer clusters.

The three-cluster solution was selected because:

- The elbow plot supported a small number of clusters.
- The silhouette results showed useful separation.
- The clusters remained stable across multiple random seeds.
- The three groups were useful for creating different marketing strategies.

### Customer Segments

The three segments are:

1.  High-value loyal customers
2.  Lapsed low-value customers
3.  Moderate-value growth customers

The high-value loyal group purchases frequently, spends the most, and has a very high return rate.

The lapsed low-value group has the lowest spending, lowest frequency, and longest time since the last purchase.

The moderate-value growth group has meaningful engagement but has more opportunity to increase spending and purchase frequency.

### Logistic Regression Results

Three models were compared:

1.  Original behavioral variables
2.  PCA scores
3.  PCA scores plus cluster membership

The ROC-AUC results were approximately:

- Behavioral variables: 0.875
- PCA scores: 0.876
- PCA scores plus clusters: 0.876

The PCA-plus-cluster model was selected as the final model.

The original behavioral model had severe multicollinearity because frequency, monetary spending, average basket size, and product diversity measured overlapping forms of customer activity.

PCA reduced the multicollinearity problem. The adjusted GVIF values for the final model were approximately between 1.04 and 2.10.

The final model was also reasonably calibrated across probability groups.

### Marketing Allocation

The recommended \$1,000,000 budget allocation is:

| Segment                         |      Allocation |
|---------------------------------|----------------:|
| High-value loyal customers      |       \$350,000 |
| Moderate-value growth customers |       \$550,000 |
| Lapsed low-value customers      |       \$100,000 |
| **Total**                       | **\$1,000,000** |

The moderate-value growth segment receives the largest allocation because it has meaningful historical value and room for increased engagement.

High-value loyal customers receive a substantial allocation to protect profitable relationships, but they do not receive the largest amount because they are already very likely to return.

Lapsed low-value customers receive the smallest allocation because expensive marketing may not be profitable for this group. Low-cost reminders and limited win-back tests are more appropriate.

## Limitations

The historical data can describe customer behavior and predict future returns, but it cannot prove that marketing caused additional purchases.

The budget allocation is therefore an evidence-based recommendation, not a proven optimal solution.

To test whether the marketing strategy works, customers should be randomly divided within each segment into treatment and control groups.

- The treatment group receives the assigned marketing campaign.
- The control group receives no additional campaign.
- Purchase rates, spending, revenue, and profit are compared after the campaign.

The incremental effect of marketing can be estimated as:

```         
Treatment purchase rate - Control purchase rate
```

This experiment would show whether the marketing caused additional purchases.

## Git Structure

The project is organized into separate files based on the analysis stages:

- `01_data_preparation_pca_clustering.R` contains data preparation, feature creation, PCA, and clustering.
- `03_logistic_regression.R` contains predictive modeling and model evaluation.
- `04_budget_allocation.R` contains customer segment budgeting and marketing recommendations.
- `customer_segmentation_report.qmd` contains the written report.
- `README.md` contains project documentation and reproduction instructions.

The scripts are run in numerical order so that each stage creates the objects needed by the next stage.
