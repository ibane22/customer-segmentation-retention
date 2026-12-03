# ============================================================
# Part 2: PCA, Train/Test Transformation, and Clustering
# ============================================================

library(tidyverse)
library(tidymodels)
library(factoextra)
library(cluster)

# Load prepared customer data
source("01_data_preparation.R")


# ============================================================
# 1. Split households into training and testing sets
# ============================================================

behavioral_features <- behavioral_features |>
  mutate(
    recency_group = ntile(recency, 5),
    
    split_stratum = interaction(
      factor(retained),
      recency_group,
      drop = TRUE
    )
  )

set.seed(123)

data_split <- initial_split(
  behavioral_features,
  prop = 0.80,
  strata = split_stratum
)

training_data <- training(data_split) |>
  select(
    -recency_group,
    -split_stratum
  )

testing_data <- testing(data_split) |>
  select(
    -recency_group,
    -split_stratum
  )

print(nrow(training_data))
print(nrow(testing_data))

# ============================================================
# 2. Select PCA variables
# ============================================================

pca_variables <- c(
  "recency",
  "frequency",
  "monetary",
  "avg_basket",
  "product_diversity",
  "category_count"
)


# ============================================================
# 3. Log-transform training and testing variables
# ============================================================

training_log <- training_data |>
  select(all_of(pca_variables)) |>
  mutate(
    across(everything(), log1p)
  )

testing_log <- testing_data |>
  select(all_of(pca_variables)) |>
  mutate(
    across(everything(), log1p)
  )


# ============================================================
# 4. Standardize using training data only
# ============================================================

pca_centers <- sapply(
  training_log,
  mean
)

pca_scales <- sapply(
  training_log,
  sd
)

training_scaled <- sweep(
  as.matrix(training_log),
  2,
  pca_centers,
  FUN = "-"
)

training_scaled <- sweep(
  training_scaled,
  2,
  pca_scales,
  FUN = "/"
)

testing_scaled <- sweep(
  as.matrix(testing_log),
  2,
  pca_centers,
  FUN = "-"
)

testing_scaled <- sweep(
  testing_scaled,
  2,
  pca_scales,
  FUN = "/"
)


# ============================================================
# 5. Fit PCA using training data only
# ============================================================

pca_result <- prcomp(
  training_scaled,
  center = FALSE,
  scale. = FALSE
)

print(summary(pca_result))

pca_loadings <- round(
  pca_result$rotation[, 1:3],
  3
)

print(pca_loadings)


# ============================================================
# 6. Create PCA scores
# ============================================================

training_pca_scores <- as.data.frame(
  predict(
    pca_result,
    newdata = training_scaled
  )[, 1:3, drop = FALSE]
)

training_pca_scores$household_id <-
  training_data$household_id


testing_pca_scores <- as.data.frame(
  predict(
    pca_result,
    newdata = testing_scaled
  )[, 1:3, drop = FALSE]
)

testing_pca_scores$household_id <-
  testing_data$household_id


# ============================================================
# 7. Prepare training clustering data
# ============================================================

cluster_data <- training_pca_scores |>
  select(
    PC1,
    PC2,
    PC3
  )


# ============================================================
# 8. K-means diagnostic plots
# ============================================================

set.seed(123)

elbow_plot <- fviz_nbclust(
  cluster_data,
  kmeans,
  method = "wss",
  k.max = 6
)

print(elbow_plot)


set.seed(123)

silhouette_plot <- fviz_nbclust(
  cluster_data,
  kmeans,
  method = "silhouette",
  k.max = 6
)

print(silhouette_plot)


# ============================================================
# 9. Test stability of the three-cluster solution
# ============================================================

cluster_distances <- dist(cluster_data)

seed_values <- c(
  1,
  42,
  123,
  2024,
  999,
  777
)

seed_results <- purrr::map_dfr(
  seed_values,
  function(seed_value) {
    
    set.seed(seed_value)
    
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
      seed = seed_value,
      total_withinss = fit$tot.withinss,
      silhouette = mean(
        silhouette_values[, 3]
      ),
      smallest_cluster = cluster_sizes[1],
      middle_cluster = cluster_sizes[2],
      largest_cluster = cluster_sizes[3]
    )
  }
)

print(seed_results, width = Inf)


# ============================================================
# 10. Fit final k = 3 model using training data only
# ============================================================

set.seed(123)

kmeans_3_final <- kmeans(
  cluster_data,
  centers = 3,
  nstart = 100
)

print(table(kmeans_3_final$cluster))


# ============================================================
# 11. Assign clusters to training households
# ============================================================

training_clusters <- tibble(
  household_id = training_data$household_id,
  cluster = factor(
    kmeans_3_final$cluster,
    levels = 1:3
  )
)


# ============================================================
# 12. Assign test households to nearest training cluster
# ============================================================

assign_nearest_cluster <- function(
    scores,
    cluster_centers
) {
  
  apply(
    scores,
    1,
    function(customer_point) {
      
      distances <- rowSums(
        (
          cluster_centers -
            customer_point
        )^2
      )
      
      which.min(distances)
    }
  )
}

testing_cluster_numbers <- assign_nearest_cluster(
  testing_pca_scores |>
    select(
      PC1,
      PC2,
      PC3
    ) |>
    as.matrix(),
  kmeans_3_final$centers
)

testing_clusters <- tibble(
  household_id = testing_data$household_id,
  cluster = factor(
    testing_cluster_numbers,
    levels = 1:3
  )
)


# ============================================================
# 13. Add PCA scores and clusters to training data
# ============================================================

training_data <- training_data |>
  left_join(
    training_pca_scores,
    by = "household_id"
  ) |>
  left_join(
    training_clusters,
    by = "household_id"
  )


# ============================================================
# 14. Add PCA scores and clusters to testing data
# ============================================================

testing_data <- testing_data |>
  left_join(
    testing_pca_scores,
    by = "household_id"
  ) |>
  left_join(
    testing_clusters,
    by = "household_id"
  )


# ============================================================
# 15. Combine scored households
# ============================================================

customer_pca <- bind_rows(
  training_data,
  testing_data
)


# ============================================================
# 16. Profile final clusters
# ============================================================

test_cluster_counts <- testing_data |>
  count(
    cluster,
    name = "test_customers"
  )

cluster_profile_final <- customer_pca |>
  group_by(cluster) |>
  summarise(
    customers = n(),
    percentage =
      100 * n() / nrow(customer_pca),
    median_recency = median(recency),
    median_frequency = median(frequency),
    median_monetary = median(monetary),
    median_avg_basket = median(avg_basket),
    median_product_diversity =
      median(product_diversity),
    median_category_count =
      median(category_count),
    return_rate = mean(retained),
    .groups = "drop"
  ) |>
  left_join(
    test_cluster_counts,
    by = "cluster"
  ) |>
  mutate(
    test_customers = replace_na(
      test_customers,
      0
    ),
    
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
  cluster_profile_final,
  width = Inf
)