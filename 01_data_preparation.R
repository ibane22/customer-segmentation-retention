# ============================================================
# Part 1: Data Preparation and Customer Feature Construction
# ============================================================

library(completejourney)
library(tidyverse)
library(tidymodels)

# ============================================================
# 1. Load data
# ============================================================

data(demographics)
data(products)

transactions <- get_transactions()


# ============================================================
# 2. Create transaction dates
# ============================================================

transactions <- transactions |>
  mutate(
    transaction_date = as.Date(transaction_timestamp)
  )


# ============================================================
# 3. Define feature and holdout periods
# ============================================================

# Feature period: January 1 through September 30, 2017
feature_transactions <- transactions |>
  filter(
    transaction_date >= as.Date("2017-01-01"),
    transaction_date < as.Date("2017-10-01")
  )

# Holdout period: October 1 through December 31, 2017
holdout_transactions <- transactions |>
  filter(
    transaction_date >= as.Date("2017-10-01"),
    transaction_date <= as.Date("2017-12-31")
  )


# ============================================================
# 4. Create retention outcome
# ============================================================

retention <- holdout_transactions |>
  distinct(household_id) |>
  mutate(
    retained = 1
  )

customer_outcomes <- transactions |>
  distinct(household_id) |>
  left_join(
    retention,
    by = "household_id"
  ) |>
  mutate(
    retained = replace_na(retained, 0)
  )

print(table(customer_outcomes$retained))


# ============================================================
# 5. Create basket-level summaries
# ============================================================

basket_summary <- feature_transactions |>
  group_by(
    household_id,
    basket_id
  ) |>
  summarise(
    basket_total = sum(
      sales_value,
      na.rm = TRUE
    ),
    .groups = "drop"
  )


# ============================================================
# 6. Create household-level features
# ============================================================

customer_features <- feature_transactions |>
  left_join(
    products,
    by = "product_id"
  ) |>
  group_by(household_id) |>
  summarise(
    last_purchase = max(transaction_date),
    
    frequency = n_distinct(basket_id),
    
    monetary = sum(
      sales_value,
      na.rm = TRUE
    ),
    
    product_diversity = n_distinct(product_id),
    
    category_count = n_distinct(
      department,
      na.rm = TRUE
    ),
    
    .groups = "drop"
  ) |>
  mutate(
    recency = as.numeric(
      as.Date("2017-09-30") -
        last_purchase
    )
  ) |>
  left_join(
    basket_summary |>
      group_by(household_id) |>
      summarise(
        avg_basket = mean(
          basket_total,
          na.rm = TRUE
        ),
        .groups = "drop"
      ),
    by = "household_id"
  ) |>
  left_join(
    demographics,
    by = "household_id"
  ) |>
  left_join(
    customer_outcomes,
    by = "household_id"
  ) |>
  mutate(
    family_size = readr::parse_number(
      as.character(household_size)
    )
  )


# ============================================================
# 7. Create behavioral feature table
# ============================================================

behavioral_features <- customer_features |>
  select(
    household_id,
    recency,
    frequency,
    monetary,
    avg_basket,
    product_diversity,
    category_count,
    retained
  )


# ============================================================
# 8. Check the prepared data
# ============================================================

print(dim(customer_features))
print(dim(behavioral_features))

print(
  summary(
    behavioral_features |>
      select(
        recency,
        frequency,
        monetary,
        avg_basket,
        product_diversity,
        category_count,
        retained
      )
  )
)

print(
  colSums(
    is.na(
      behavioral_features
    )
  )
)