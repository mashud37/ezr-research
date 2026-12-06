# How to run a key driver analysis in R with relative weights

A key driver analysis asks which of the rated features matter most to
people for an overall result, such as their willingness to recommend.
[`calc_importance()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/calc_importance.md)
from the ezrsurvey package answers that in one line. It uses relative
weights analysis, and for that the rwa package has to be installed too.

``` r

install.packages(c("ezrsurvey", "rwa"))
```

``` r

library(ezrsurvey)
```

``` r

calc_importance(podracing_survey, nps_value, starts_with("ratings_"))
#> # A tibble: 6 × 2
#>   feature            importance
#>   <chr>                   <dbl>
#> 1 ratings_value           24.9 
#> 2 ratings_atmosphere      23.8 
#> 3 ratings_speed           18.0 
#> 4 ratings_safety          14.1 
#> 5 ratings_venue           12.2 
#> 6 ratings_commentary       6.99
```

`podracing_survey` is a practice dataset that comes with the package. It
holds the answers of 1,000 simulated fans of a racing series, with one
row for each respondent. `nps_value` is their answer from 0 to 10 to
“How likely are you to recommend the races?”. The six `ratings_` columns
are their ratings of single features from “Very bad” to “Very good”.

`importance` adds up to 100 across the features. Value for money
accounts for 25% of what the ratings explain about the recommendation,
and the commentary accounts for 7%.

## Why relative weights

Ratings in one survey move together. Someone who liked the atmosphere
tends to rate the venue well too. An ordinary regression splits such
shared influence unevenly between the features. Relative weights
analysis shares it out, so that each feature gets its part of what the
ratings explain together.

## The call, piece by piece

The first column that we name is the outcome, which is one number for
each respondent. The features follow, by name or by the start of their
names. Ratings in words are turned into the numbers 1 to 5 before the
analysis. For a scale that is worded differently, `likert_levels` lists
the answers from worst to best. Only the respondents who answered every
question that we named are used.

``` r

answers = read.csv("my-survey.csv")

calc_importance(answers, recommend, starts_with("rating_"))
```

## Importance against performance

An improvement pays most where a feature matters to people and is rated
badly.
[`ipm_model()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/ipm_model.md)
puts the mean rating of each feature (`performance`, from 1 to 5) beside
its importance.

``` r

model = ipm_model(podracing_survey, nps_value, "ratings_")

model
#> # A tibble: 6 × 4
#>   feature    importance performance perf_class
#>   <chr>           <dbl>       <dbl> <fct>     
#> 1 value           24.9         2.86 2         
#> 2 atmosphere      23.8         3.57 3         
#> 3 speed           18.0         3.48 3         
#> 4 safety          14.1         2.88 2         
#> 5 venue           12.2         3.08 3         
#> 6 commentary       6.99        2.58 2
```

[`plot_ipm()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/plot_ipm.md)
draws the two against each other.

``` r

plot_ipm(model)
```

![Scatter chart of six features with mean rating from 1 to 5 across and
importance in percent upwards. Value sits highest at 25% with a rating
below 3, in the band marked bad. Atmosphere is almost as important at
24% with a rating of 3.6. Commentary is lowest on
both.](key-driver-analysis_files/figure-html/unnamed-chunk-6-1.png)

Features high up matter most, and features to the left are rated worst.
Value for money is the most important feature and among the worst rated,
so it comes first. The atmosphere matters almost as much and is rated
best, so it is a strength to keep. The commentary is rated worst and
matters least.

## A second opinion

`method` changes how importance is measured. `"correlation"` takes the
correlation of each feature with the outcome by itself, and it needs no
further package. It ignores that the ratings move together, so the
features come out closer to each other.

``` r

calc_importance(podracing_survey, nps_value, starts_with("ratings_"),
                method = "correlation")
#> # A tibble: 6 × 2
#>   feature            importance
#>   <chr>                   <dbl>
#> 1 ratings_value            19.6
#> 2 ratings_atmosphere       19.2
#> 3 ratings_speed            17.5
#> 4 ratings_safety           15.7
#> 5 ratings_venue            15.7
#> 6 ratings_commentary       12.2
```

The order is the same as with relative weights, and that speaks for the
result. `method = "forest"` uses a random forest (the randomForest
package), which also sees effects that are not straight lines.

## The same numbers by hand

This is the correlation method written out. We turn the ratings into
numbers, correlate each of them with the outcome, and scale the results
so that they add up to 100.

``` r

ratings = podracing_survey %>%
  select(starts_with("ratings_")) %>%
  mutate(across(everything(), recode_likert))

correlations = cor(ratings, podracing_survey$nps_value,
                   use = "complete.obs")
strength = abs(correlations[, 1])

round(100 * strength / sum(strength), 1)
#> ratings_atmosphere ratings_commentary     ratings_safety      ratings_speed 
#>               19.2               12.2               15.7               17.5 
#>      ratings_value      ratings_venue 
#>               19.6               15.7
```

## Checking the result

Two things show us whether we can trust the table. The importance adds
up to 100. And the performance of a feature is its mean rating, which is
worked out here for the venue.

``` r

sum(model$importance)
#> [1] 100

mean(recode_likert(podracing_survey$ratings_venue), na.rm = TRUE)
#> [1] 3.079
```

Importance here means that a rating and the outcome go together. It does
not prove that raising the rating raises the outcome. Both functions
count every respondent equally, even when weights are set for the
session.

## Where to next

- The ratings themselves: [How to plot Likert scale survey data in
  R](https://mashud37.github.io/ezr-research/ezr-survey/articles/survey-likert-scales.md).
- The outcome used here: [How to calculate the Net Promoter Score in
  R](https://mashud37.github.io/ezr-research/ezr-survey/articles/net-promoter-score.md).
- The same steps in Python: [How to run a key driver and
  importance-performance analysis of survey data in
  Python](https://mashud37.github.io/ezr-survey-py/articles/key-driver-analysis.html).
