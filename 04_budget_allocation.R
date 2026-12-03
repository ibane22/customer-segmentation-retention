# ============================================================
# Part 4: Marketing Budget Allocation
# ============================================================

library(tidyverse)
library(scales)

# Load the completed analysis
source("~/customer-segmentation-retention/03_logistic_regression.R")


# ============================================================
# 1. Fit final PCA-only model using all households
# ============================================================

final_model_all <- glm(
  retained ~ PC1 + PC2 + PC3,
  data = model_data,
  family = binomial
)


# ============================================================
# 2. Predict return probabilities for all households
# ============================================================

allocation_data <- customer_pca |>
  mutate(
    predicted_return_probability = predict(
      final_model_all,
      newdata = model_data,
      type = "response"
    )
  )


# ============================================================
# 3. Summarize customer segments
# ============================================================

allocation_summary <- allocation_data |>
  group_by(cluster) |>
  summarise(
    customers = n(),
    
    percentage =
      100 * n() / nrow(allocation_data),
    
    average_predicted_return =
      mean(predicted_return_probability),
    
    median_monetary =
      median(monetary),
    
    median_frequency =
      median(frequency),
    
    median_recency =
      median(recency),
    
    median_avg_basket =
      median(avg_basket),
    
    median_product_diversity =
      median(product_diversity),
    
    median_category_count =
      median(category_count),
    
    actual_return_rate =
      mean(retained),
    
    .groups = "drop"
  ) |>
  mutate(
    segment = case_when(
      
      as.character(cluster) == "1" ~
        "Lapsed low-value customers",
      
      as.character(cluster) == "2" ~
        "Growth-potential customers",
      
      as.character(cluster) == "3" ~
        "High-value loyal customers"
    )
  )

print(
  allocation_summary,
  width = Inf
)


# ============================================================
# 4. Allocate the $1 million marketing budget
# ============================================================

budget_table <- allocation_summary |>
  mutate(
    
    value_measure = case_when(
      
      as.character(cluster) == "1" ~
        "$101 median spending",
      
      as.character(cluster) == "2" ~
        "$555 median spending",
      
      as.character(cluster) == "3" ~
        "$1,923 median spending"
    ),
    
    marketing_action = case_when(
      
      as.character(cluster) == "1" ~
        "Low-cost reminders and limited win-back tests",
      
      as.character(cluster) == "2" ~
        "Promotions, recommendations, and cross-selling",
      
      as.character(cluster) == "3" ~
        "Loyalty rewards and personalized offers"
    ),
    
    allocation = case_when(
      
      as.character(cluster) == "1" ~
        100000,
      
      as.character(cluster) == "2" ~
        550000,
      
      as.character(cluster) == "3" ~
        350000
    ),
    
    percent_budget =
      allocation / 1000000
  ) |>
  select(
    segment,
    customers,
    average_predicted_return,
    value_measure,
    marketing_action,
    allocation,
    percent_budget
  )

print(
  budget_table,
  width = Inf
)


# ============================================================
# 5. Verify the total budget
# ============================================================

total_budget <- sum(
  budget_table$allocation
)

print(
  paste(
    "Total budget allocated:",
    dollar(total_budget)
  )
)