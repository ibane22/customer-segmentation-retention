# ============================================================
# Part 4: Marketing Budget Allocation
# ============================================================

# Load the completed analysis
source("~/customer-segmentation-retention/03_logistic_regression.R")


# ============================================================
# 1. Fit the final model using all households
# ============================================================

final_model_all <- glm(
  retained ~ PC1 + PC2 + PC3 + cluster,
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
# 3. Summarize each customer segment
# ============================================================

allocation_summary <- allocation_data |>
  group_by(cluster) |>
  summarise(
    customers = n(),
    percentage = 100 * n() / nrow(allocation_data),
    average_predicted_return =
      mean(predicted_return_probability),
    median_monetary = median(monetary),
    median_frequency = median(frequency),
    median_recency = median(recency),
    median_avg_basket = median(avg_basket),
    median_product_diversity = median(product_diversity),
    actual_return_rate = mean(retained),
    .groups = "drop"
  )

print(allocation_summary, width = Inf)


# ============================================================
# 4. Create the $1 million marketing allocation table
# ============================================================

budget_table <- allocation_summary |>
  mutate(
    segment = case_when(
      as.character(cluster) == "1" ~
        "High-value loyal customers",
      
      as.character(cluster) == "2" ~
        "Lapsed low-value customers",
      
      as.character(cluster) == "3" ~
        "Growth-potential customers"
    ),
    
    value_measure = case_when(
      as.character(cluster) == "1" ~
        "$1,961 median spending",
      
      as.character(cluster) == "2" ~
        "$77.80 median spending",
      
      as.character(cluster) == "3" ~
        "$460 median spending"
    ),
    
    marketing_action = case_when(
      as.character(cluster) == "1" ~
        "Loyalty rewards and personalized offers",
      
      as.character(cluster) == "2" ~
        "Low-cost reminders and limited win-back tests",
      
      as.character(cluster) == "3" ~
        "Promotions, recommendations, and cross-selling"
    ),
    
    allocation = case_when(
      as.character(cluster) == "1" ~ 350000,
      as.character(cluster) == "2" ~ 100000,
      as.character(cluster) == "3" ~ 550000
    ),
    
    percent_budget = allocation / 1000000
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

print(budget_table, width = Inf)