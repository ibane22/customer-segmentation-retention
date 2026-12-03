# ============================================================
# Part 3: Logistic Regression for Customer Retention
# ============================================================

source("01_data_preparation_pca_clustering.R")

library(tidyverse)
library(tidymodels)
library(yardstick)
library(rsample)
library(car)


# ============================================================
# 1. Prepare modeling data
# ============================================================

model_data <- customer_pca |>
  mutate(
    retained = factor(
      retained,
      levels = c(0, 1),
      labels = c("no", "yes")
    ),
    cluster = factor(cluster)
  )


# ============================================================
# 2. Split into training and testing data
# ============================================================

set.seed(123)

data_split <- initial_split(
  model_data,
  prop = 0.80,
  strata = retained
)

training_data <- training(data_split)
testing_data <- testing(data_split)


# ============================================================
# 3. Fit comparison models
# ============================================================

# Model 1: Original behavioral variables
model_behavior <- glm(
  retained ~ log1p(recency) +
    log1p(frequency) +
    log1p(monetary) +
    log1p(avg_basket) +
    log1p(product_diversity) +
    log1p(category_count),
  data = training_data,
  family = binomial
)

# Model 2: PCA scores
model_pca <- glm(
  retained ~ PC1 + PC2 + PC3,
  data = training_data,
  family = binomial
)

# Model 3: PCA scores plus clusters
model_pca_cluster <- glm(
  retained ~ PC1 + PC2 + PC3 + cluster,
  data = training_data,
  family = binomial
)

# Use PCA plus clusters as the final model
model_final <- model_pca_cluster


# ============================================================
# 4. Model summaries
# ============================================================

summary(model_behavior)
summary(model_pca)
summary(model_final)


# ============================================================
# 5. Create predictions
# ============================================================

behavior_predictions <- testing_data |>
  mutate(
    predicted_probability = predict(
      model_behavior,
      newdata = testing_data,
      type = "response"
    ),
    predicted_class = factor(
      if_else(
        predicted_probability >= 0.50,
        "yes",
        "no"
      ),
      levels = c("no", "yes")
    )
  )

pca_predictions <- testing_data |>
  mutate(
    predicted_probability = predict(
      model_pca,
      newdata = testing_data,
      type = "response"
    ),
    predicted_class = factor(
      if_else(
        predicted_probability >= 0.50,
        "yes",
        "no"
      ),
      levels = c("no", "yes")
    )
  )

testing_predictions <- testing_data |>
  mutate(
    predicted_probability = predict(
      model_final,
      newdata = testing_data,
      type = "response"
    ),
    predicted_class = factor(
      if_else(
        predicted_probability >= 0.50,
        "yes",
        "no"
      ),
      levels = c("no", "yes")
    )
  )


# ============================================================
# 6. Compare ROC-AUC
# ============================================================

model_auc_results <- tibble(
  model = c(
    "Behavioral variables",
    "PCA scores",
    "PCA scores plus clusters"
  ),
  roc_auc = c(
    roc_auc(
      behavior_predictions,
      truth = retained,
      predicted_probability,
      event_level = "second"
    )$.estimate,
    
    roc_auc(
      pca_predictions,
      truth = retained,
      predicted_probability,
      event_level = "second"
    )$.estimate,
    
    roc_auc(
      testing_predictions,
      truth = retained,
      predicted_probability,
      event_level = "second"
    )$.estimate
  )
)

print(model_auc_results)


# ============================================================
# 7. Evaluate the final model
# ============================================================

print(
  conf_mat(
    testing_predictions,
    truth = retained,
    estimate = predicted_class
  )
)

print(
  sens(
    testing_predictions,
    truth = retained,
    estimate = predicted_class,
    event_level = "second"
  )
)

print(
  spec(
    testing_predictions,
    truth = retained,
    estimate = predicted_class,
    event_level = "second"
  )
)

print(
  ppv(
    testing_predictions,
    truth = retained,
    estimate = predicted_class,
    event_level = "second"
  )
)

print(
  roc_auc(
    testing_predictions,
    truth = retained,
    predicted_probability,
    event_level = "second"
  )
)


# ============================================================
# 8. ROC curve
# ============================================================

roc_plot <- testing_predictions |>
  roc_curve(
    truth = retained,
    predicted_probability,
    event_level = "second"
  ) |>
  autoplot() +
  labs(
    title = "ROC Curve for Customer Retention Model"
  ) +
  theme_minimal()

print(roc_plot)


# ============================================================
# 9. Calibration plot
# ============================================================

calibration_data <- testing_predictions |>
  mutate(
    probability_group = ntile(predicted_probability, 10)
  ) |>
  group_by(probability_group) |>
  summarise(
    mean_predicted = mean(predicted_probability),
    actual_return_rate = mean(retained == "yes"),
    customers = n(),
    .groups = "drop"
  )

print(calibration_data)

calibration_plot <- calibration_data |>
  ggplot(
    aes(
      x = mean_predicted,
      y = actual_return_rate
    )
  ) +
  geom_point(size = 3) +
  geom_line() +
  geom_abline(
    slope = 1,
    intercept = 0,
    linetype = "dashed"
  ) +
  labs(
    title = "Calibration Plot for Customer Retention",
    x = "Mean Predicted Probability",
    y = "Actual Return Rate"
  ) +
  theme_minimal()

print(calibration_plot)


# ============================================================
# 10. Evaluate model by segment
# ============================================================

segment_results <- testing_predictions |>
  group_by(cluster) |>
  summarise(
    customers = n(),
    actual_return_rate = mean(retained == "yes"),
    average_predicted_probability = mean(predicted_probability),
    .groups = "drop"
  )

print(segment_results, width = Inf)


# ============================================================
# 11. Check multicollinearity
# ============================================================

# Original behavioral model
behavior_vif <- car::vif(model_behavior)

print("VIF values for original behavioral model:")
print(behavior_vif)

# Final PCA-plus-cluster model
final_gvif <- car::vif(model_final)

print("GVIF values for final PCA-plus-cluster model:")
print(final_gvif)


# ============================================================
# 12. Compare probability cutoffs
# ============================================================

cutoffs <- c(0.50, 0.60, 0.70, 0.80, 0.90)

cutoff_results <- purrr::map_dfr(
  cutoffs,
  function(cutoff_value) {
    
    cutoff_predictions <- testing_predictions |>
      mutate(
        predicted_class = factor(
          if_else(
            predicted_probability >= cutoff_value,
            "yes",
            "no"
          ),
          levels = c("no", "yes")
        )
      )
    
    tibble(
      cutoff = cutoff_value,
      
      predicted_yes = sum(
        cutoff_predictions$predicted_class == "yes"
      ),
      
      accuracy = accuracy(
        cutoff_predictions,
        truth = retained,
        estimate = predicted_class
      )$.estimate,
      
      sensitivity = sens(
        cutoff_predictions,
        truth = retained,
        estimate = predicted_class,
        event_level = "second"
      )$.estimate,
      
      specificity = spec(
        cutoff_predictions,
        truth = retained,
        estimate = predicted_class,
        event_level = "second"
      )$.estimate,
      
      precision = ppv(
        cutoff_predictions,
        truth = retained,
        estimate = predicted_class,
        event_level = "second"
      )$.estimate
    )
  }
)

print(cutoff_results, width = Inf)