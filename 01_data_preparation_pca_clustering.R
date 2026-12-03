library(completejourney)
library(tidyverse)
library(tidymodels)
library(factoextra)
library(cluster)

data(demographics)
data(products)

# Load the full transaction dataset
transactions <- get_transactions()

# Create transaction dates
transactions <- transactions |>
  mutate(
    transaction_date = as.Date(transaction_timestamp)
  )

# Feature period: January 1 through September 30
feature_transactions <- transactions |>
  filter(
    transaction_date >= as.Date("2017-01-01"),
    transaction_date < as.Date("2017-10-01")
  )

# Holdout period: October 1 through December 31
holdout_transactions <- transactions |>
  filter(
    transaction_date >= as.Date("2017-10-01"),
    transaction_date <= as.Date("2017-12-31")
  )

# Create retention outcome
retention <- holdout_transactions |>
  distinct(household_id) |>
  mutate(retained = 1)

customer_outcomes <- transactions |>
  distinct(household_id) |>
  left_join(retention, by = "household_id") |>
  mutate(
    retained = replace_na(retained, 0)
  )

print(table(customer_outcomes$retained))


# Create basket summaries
basket_summary <- feature_transactions |>
  group_by(household_id, basket_id) |>
  summarise(
    basket_total = sum(sales_value, na.rm = TRUE),
    .groups = "drop"
  )


# Create customer-level features
customer_features <- feature_transactions |>
  left_join(products, by = "product_id") |>
  group_by(household_id) |>
  summarise(
    last_purchase = max(transaction_date),
    frequency = n_distinct(basket_id),
    monetary = sum(sales_value, na.rm = TRUE),
    product_diversity = n_distinct(product_id),
    category_count = n_distinct(department, na.rm = TRUE),
    .groups = "drop"
  ) |>
  mutate(
    recency = as.numeric(
      as.Date("2017-09-30") - last_purchase
    )
  ) |>
  left_join(
    basket_summary |>
      group_by(household_id) |>
      summarise(
        avg_basket = mean(basket_total),
        .groups = "drop"
      ),
    by = "household_id"
  ) |>
  left_join(demographics, by = "household_id") |>
  left_join(customer_outcomes, by = "household_id") |>
  mutate(
    family_size = parse_number(as.character(household_size))
  )


# Select behavioral features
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


# Prepare PCA data
pca_data <- behavioral_features |>
  select(
    recency,
    frequency,
    monetary,
    avg_basket,
    product_diversity,
    category_count
  ) |>
  mutate(
    across(everything(), log1p)
  ) |>
  scale()


# Run PCA
pca_result <- prcomp(
  pca_data,
  center = FALSE,
  scale. = FALSE
)

print(summary(pca_result))
print(round(pca_result$rotation[, 1:3], 3))


# Add PCA scores to households
pca_scores <- as.data.frame(
  pca_result$x[, 1:3]
)

pca_scores$household_id <- behavioral_features$household_id

customer_pca <- behavioral_features |>
  left_join(pca_scores, by = "household_id")


# Prepare clustering data
cluster_data <- customer_pca |>
  select(PC1, PC2, PC3)


# Elbow plot
set.seed(123)

elbow_plot <- fviz_nbclust(
  cluster_data,
  kmeans,
  method = "wss",
  k.max = 6
)

print(elbow_plot)


# Silhouette plot
set.seed(123)

silhouette_plot <- fviz_nbclust(
  cluster_data,
  kmeans,
  method = "silhouette",
  k.max = 6
)

print(silhouette_plot)


# Test stability of k = 3
cluster_distances <- dist(cluster_data)

seed_values <- c(1, 42, 123, 2024, 999, 777)

seed_results <- map_dfr(seed_values, function(s) {
  
  set.seed(s)
  
  fit <- kmeans(
    cluster_data,
    centers = 3,
    nstart = 50
  )
  
  silhouette_values <- silhouette(
    fit$cluster,
    cluster_distances
  )
  
  cluster_sizes <- sort(
    as.integer(table(fit$cluster))
  )
  
  tibble(
    seed = s,
    total_withinss = fit$tot.withinss,
    silhouette = mean(silhouette_values[, 3]),
    smallest_cluster = cluster_sizes[1],
    middle_cluster = cluster_sizes[2],
    largest_cluster = cluster_sizes[3]
  )
})

print(seed_results, width = Inf)


# Fit final k = 3 model
set.seed(123)

kmeans_3_final <- kmeans(
  cluster_data,
  centers = 3,
  nstart = 100
)

print(table(kmeans_3_final$cluster))


# Add final cluster assignments
customer_pca <- customer_pca |>
  mutate(
    cluster = factor(kmeans_3_final$cluster)
  )


# Profile final clusters
cluster_profile_final <- customer_pca |>
  group_by(cluster) |>
  summarise(
    customers = n(),
    percentage = 100 * n() / nrow(customer_pca),
    median_recency = median(recency),
    median_frequency = median(frequency),
    median_monetary = median(monetary),
    median_avg_basket = median(avg_basket),
    median_product_diversity = median(product_diversity),
    median_category_count = median(category_count),
    return_rate = mean(retained),
    .groups = "drop"
  )

print(cluster_profile_final, width = Inf)