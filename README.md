# Customer Segmentation, Retention Modeling, and Marketing Allocation

## Project Overview

This project analyzes household shopping behavior using the Complete Journey grocery dataset.

The goal is to identify:

- Lapsed low-value customers
- Growth-potential customers
- High-value loyal customers

The analysis also predicts whether a household will return during a future holdout period and recommends how to allocate a $1,000,000 marketing budget.

## Business Question

Given customer behavior observed during the feature period, what is the probability that a household will make at least one purchase during the holdout period?

The unit of analysis is one household.

## Observation Periods

- Feature period: January 1–September 30, 2017
- Holdout period: October 1–December 31, 2017
- Outcome: Whether the household returned during the holdout period

The outcome is coded as:

- `retained = 1`: household purchased during the holdout period
- `retained = 0`: household did not purchase during the holdout period

## Data

The project uses the `completejourney` R package, including:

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

    customer-segmentation-retention/
    ├── 01_data_preparation.R
    ├── 02_pca_and_clustering.R
    ├── 03_logistic_regression.R
    ├── 04_budget_allocation.R
    ├── customer-segmentation-retention.qmd
    ├── customer-segmentation-retention.html
    ├── customer-segmentation-retention_files/
    ├── customer-segmentation-retention.Rproj
    └── README.md

## File Descriptions

### `01_data_preparation.R`

This script:

- Loads the Complete Journey data
- Creates transaction dates
- Defines the feature and holdout periods
- Creates the retention outcome
- Creates household-level behavioral features
- Creates the `behavioral_features` dataset

### `02_pca_and_clustering.R`

This script:

- Splits households into training and testing sets
- Preserves retention and recency distributions during the split
- Fits scaling parameters using training data only
- Fits PCA using training data only
- Evaluates the number of clusters
- Tests clustering stability across random seeds
- Fits a three-cluster k-means model using training data
- Assigns test households to the nearest training cluster
- Creates customer segment profiles

### `03_logistic_regression.R`

This script:

- Fits logistic regression models using the training data
- Compares behavioral-variable and PCA models
- Evaluates predictions on the held-out test data
- Calculates ROC-AUC
- Creates a confusion matrix
- Calculates sensitivity, specificity, and precision
- Creates ROC and calibration plots
- Compares probability cutoffs
- Checks multicollinearity

The final predictive model uses the first three principal components:

    retained ~ PC1 + PC2 + PC3

Clusters are used for marketing segmentation rather than as final prediction variables.

### `04_budget_allocation.R`

This script:

- Fits the final PCA model using all households
- Predicts return probabilities
- Profiles the customer segments
- Creates the $1,000,000 marketing allocation table
- Verifies that the total budget equals $1,000,000

### `customer-segmentation-retention.qmd`

This Quarto document contains the complete written analysis, tables, figures, model results, limitations, and marketing recommendations.

### `customer-segmentation-retention.html`

This is the rendered HTML version of the Quarto report.

## Required R Packages

Install the required packages using:

    install.packages(c(
      "tidyverse",
      "tidymodels",
      "factoextra",
      "cluster",
      "car",
      "knitr",
      "scales"
    ))

Install the Complete Journey package if necessary:

    install.packages("completejourney")

## How to Reproduce the Analysis

Open RStudio in the project folder and run the scripts in this order:

    source("01_data_preparation.R")
    source("02_pca_and_clustering.R")
    source("03_logistic_regression.R")
    source("04_budget_allocation.R")

The scripts are organized sequentially. Each script creates objects used by the next script.

To render the Quarto report, open:

    customer-segmentation-retention.qmd

Then click the **Render** button in RStudio.

The report can also be rendered from the terminal:

    quarto render customer-segmentation-retention.qmd

## Main Results

### Training and Testing Split

The project uses:

- Training set: 1,955 households
- Testing set: 491 households
- Total: 2,446 households

The split preserves both retention status and recency patterns.

The testing set was not used to fit the PCA transformation, cluster centers, or logistic regression model.

### PCA Results

The first three principal components explain approximately 96.2% of the variation in the training data:

- PC1 explains approximately 70.3%
- PC2 explains approximately 17.9%
- PC3 explains approximately 8.0%

PC1 primarily represents overall customer engagement and value.

PC2 represents shopping style, especially the relationship between basket size and purchase frequency.

PC3 is primarily associated with recency.

### K-Means Results

A three-cluster solution was selected because:

- The elbow plot supported a small number of clusters.
- The silhouette plot showed useful separation.
- The solution was stable across multiple random seeds.
- The clusters produced useful marketing groups.

The average silhouette score for the three-cluster solution was approximately 0.313.

The final clusters were stable across all tested random seeds, with the same within-cluster sum of squares and cluster sizes.

### Customer Segments

The final customer segments were:

| Segment | Customers | Percent | Median recency | Median frequency | Median spending | Return rate |
|---|---:|---:|---:|---:|---:|---:|
| Lapsed low-value customers | 296 | 12.1% | 46.5 days | 5 | $101 | 76.0% |
| Growth-potential customers | 1,081 | 44.2% | 8 days | 22 | $555 | 95.0% |
| High-value loyal customers | 1,069 | 43.7% | 2 days | 62 | $1,923 | 98.4% |

### Logistic Regression Results

The ROC-AUC results were:

| Model | ROC-AUC |
|---|---:|
| Behavioral variables | 0.924 |
| PCA scores | 0.921 |
| PCA scores plus clusters | 0.923 |

The PCA model was selected as the final predictive model because it performed almost as well as the behavioral model while avoiding severe multicollinearity.

The final PCA model test results were:

- ROC-AUC: 0.921
- Accuracy: 93.7%
- Sensitivity: 99.3%
- Specificity: 15.2%
- Precision: 94.2%

The confusion matrix was:

    Truth
    Prediction  no  yes
           no    5    3
           yes  28  455

Because most households returned during the holdout period, the model predicts “yes” for many households. At a probability cutoff of 0.90, the model achieved:

- Sensitivity: 88.4%
- Specificity: 66.7%
- Precision: 97.4%

The 0.90 cutoff is more selective and may be useful when marketing resources are limited.

### Multicollinearity

The original behavioral-variable model had severe multicollinearity. The largest VIF values were:

- Frequency: approximately 167
- Monetary spending: approximately 262
- Average basket: approximately 67
- Product diversity: approximately 13

These variables measure overlapping forms of customer engagement and spending.

The final PCA model had acceptable VIF values:

- PC1: 1.09
- PC2: 1.07
- PC3: 1.02

PCA reduced the multicollinearity problem while retaining approximately 96.2% of the variation in the first three components.

### Calibration

The calibration plot showed that predicted probabilities were generally close to observed return rates, especially among high-probability households.

The model slightly overpredicted return rates in some of the lower-probability groups. Therefore, the predicted probabilities should be interpreted as estimates rather than exact individual probabilities.

## Marketing Allocation

The recommended $1,000,000 budget allocation is:

| Segment | Marketing action | Allocation | Percent of budget |
|---|---|---:|---:|
| Lapsed low-value customers | Low-cost reminders and limited win-back tests | $100,000 | 10% |
| Growth-potential customers | Promotions, recommendations, and cross-selling | $550,000 | 55% |
| High-value loyal customers | Loyalty rewards and personalized offers | $350,000 | 35% |
| **Total** | — | **$1,000,000** | **100%** |

### Lapsed Low-Value Customers

This group has the lowest spending, lowest frequency, highest recency, and lowest return rate. It receives the smallest allocation because expensive marketing may not be profitable.

The recommended actions are:

- Automated reminders
- Low-cost email or mobile offers
- Limited win-back experiments

### Growth-Potential Customers

This group has meaningful spending and engagement but has more room to increase purchase frequency, basket size, and product diversity.

It receives the largest allocation because it represents the main growth opportunity.

The recommended actions are:

- Personalized promotions
- Product recommendations
- Cross-selling
- Offers designed to increase purchase frequency

### High-Value Loyal Customers

This group shops frequently, spends the most, and has the highest return rate.

It receives a substantial allocation to protect profitable relationships, but it does not receive the largest allocation because these customers are already very likely to return.

The recommended actions are:

- Loyalty rewards
- Personalized offers
- Relevant product recommendations
- Early access to promotions

## Limitations

The historical data can predict future customer return, but it cannot prove that the marketing allocation causes additional purchases.

The budget recommendation is therefore an evidence-based strategy rather than a proven optimal allocation.

The lapsed segment had only two test households assigned to it after test households were mapped to the training cluster centers. Therefore, segment-specific predictive performance for that group is inconclusive. However, the full customer profile of the lapsed segment supports assigning it the smallest marketing budget.

A future campaign should randomly divide customers within each segment into treatment and control groups:

- The treatment group receives the assigned marketing campaign.
- The control group receives no additional campaign.
- Purchase rates, spending, revenue, and profit are compared after the campaign.

The incremental purchase effect can be estimated as:

    Treatment purchase rate - Control purchase rate

The campaign should be considered successful if the additional profit from the treatment group exceeds the marketing cost.

## Git Structure

The project uses separate files for each stage of the analysis:

- `01_data_preparation.R` contains data preparation and feature construction.
- `02_pca_and_clustering.R` contains train/test preparation, PCA, and k-means clustering.
- `03_logistic_regression.R` contains model fitting and held-out evaluation.
- `04_budget_allocation.R` contains final scoring and budget allocation.
- `customer-segmentation-retention.qmd` contains the written report.
- `customer-segmentation-retention.html` is the rendered report.
- `README.md` contains project documentation and reproduction instructions.

The scripts are run in numerical order so that each stage creates the objects required by the next stage.