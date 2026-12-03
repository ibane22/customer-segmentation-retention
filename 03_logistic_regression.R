# ============================================================
# Part 3: Logistic Regression for Customer Retention
# ============================================================

library(tidyverse)
library(tidymodels)
library(yardstick)
library(car)

# Load the prepared training and testing data
source("~/customer-segmentation-retention/02_pca_and_clustering.R")


# ============================================================
# 1. Prepare modeling data
# ============================================================

training_model_data <- training_data |>
  mutate(
    retained = factor(
      retained,
      levels = c(0, 1),
      labels = c("no", "yes")
    ),
    cluster = factor(cluster)
  )

testing_model_data <- testing_data |>
  mutate(
    retained = factor(
      retained,
      levels = c(0, 1),
      labels = c("no", "yes")
    ),
    cluster = factor(cluster)
  )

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
# 2. Fit logistic regression models
# ============================================================

# Model 1: Original behavioral variables
model_behavior <- glm(
  retained ~ log1p(recency) +
    log1p(frequency) +
    log1p(monetary) +
    log1p(avg_basket) +
    log1p(product_diversity) +
    log1p(category_count),
  data = training_model_data,
  family = binomial
)

# Model 2: PCA scores
model_pca <- glm(
  retained ~ PC1 + PC2 + PC3,
  data = training_model_data,
  family = binomial
)

# Model 3: PCA scores plus clusters
model_pca_cluster <- glm(
  retained ~ PC1 + PC2 + PC3 + cluster,
  data = training_model_data,
  family = binomial
)

# Final model: PCA-only model
model_final <- model_pca


# ============================================================
# 3. View model summaries
# ============================================================

summary(model_behavior)
summary(model_pca)
summary(model_pca_cluster)


# ============================================================
# 4. Create test-set predictions
# ============================================================

behavior_predictions <- testing_model_data |>
  mutate(
    predicted_probability = predict(
      model_behavior,
      newdata = testing_model_data,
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

pca_predictions <- testing_model_data |>
  mutate(
    predicted_probability = predict(
      model_pca,
      newdata = testing_model_data,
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

pca_cluster_predictions <- testing_model_data |>
  mutate(
    predicted_probability = predict(
      model_pca_cluster,
      newdata = testing_model_data,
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

# Predictions from the selected final PCA-only model
testing_predictions <- testing_model_data |>
  mutate(
    predicted_probability = predict(
      model_final,
      newdata = testing_model_data,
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
# 5. Compare ROC-AUC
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
      pca_cluster_predictions,
      truth = retained,
      predicted_probability,
      event_level = "second"
    )$.estimate
  )
)

print(model_auc_results)


# ============================================================
# 6. Evaluate the final PCA model
# ============================================================

final_confusion_matrix <- conf_mat(
  testing_predictions,
  truth = retained,
  estimate = predicted_class
)

print(final_confusion_matrix)

final_sensitivity <- sens(
  testing_predictions,
  truth = retained,
  estimate = predicted_class,
  event_level = "second"
)

final_specificity <- spec(
  testing_predictions,
  truth = retained,
  estimate = predicted_class,
  event_level = "second"
)

final_precision <- ppv(
  testing_predictions,
  truth = retained,
  estimate = predicted_class,
  event_level = "second"
)

final_auc <- roc_auc(
  testing_predictions,
  truth = retained,
  predicted_probability,
  event_level = "second"
)

print(final_sensitivity)
print(final_specificity)
print(final_precision)
print(final_auc)


# ============================================================
# 7. ROC curve
# ============================================================

roc_plot <- testing_predictions |>
  roc_curve(
    truth = retained,
    predicted_probability,
    event_level = "second"
  ) |>
  autoplot() +
  labs(
    title = "ROC Curve for PCA Retention Model"
  ) +
  theme_minimal()

print(roc_plot)


# ============================================================
# 8. Calibration plot
# ============================================================

calibration_data <- testing_predictions |>
  mutate(
    probability_group = ntile(
      predicted_probability,
      10
    )
  ) |>
  group_by(probability_group) |>
  summarise(
    mean_predicted = mean(
      predicted_probability
    ),
    actual_return_rate = mean(
      retained == "yes"
    ),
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
    title = "Calibration Plot for PCA Retention Model",
    x = "Mean Predicted Probability",
    y = "Actual Return Rate"
  ) +
  theme_minimal()

print(calibration_plot)


# ============================================================
# 9. Evaluate predictions by marketing segment
# ============================================================

segment_results <- testing_predictions |>
  group_by(cluster) |>
  summarise(
    customers = n(),
    actual_return_rate = mean(
      retained == "yes"
    ),
    average_predicted_probability =
      mean(predicted_probability),
    .groups = "drop"
  )

print(segment_results, width = Inf)


# ============================================================
# 10. Check multicollinearity
# ============================================================

behavior_vif <- car::vif(
  model_behavior
)

final_vif <- car::vif(
  model_final
)

print("VIF values for original behavioral model:")
print(behavior_vif)

print("VIF values for final PCA model:")
print(final_vif)


# ============================================================
# 11. Compare probability cutoffs
# ============================================================

cutoffs <- c(
  0.50,
  0.60,
  0.70,
  0.80,
  0.90
)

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