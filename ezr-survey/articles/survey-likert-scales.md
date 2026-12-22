# How to plot Likert scale survey data in R

A Likert scale question asks people for a rating on an ordered scale of
words, such as “Very bad” to “Very good”. Surveys usually ask a whole
block of these questions, with one question for each feature.
[`plot_rating_grid()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/plot_rating_grid.md)
from the ezrsurvey package draws such a block as stacked bars in one
line.

``` r

install.packages("ezrsurvey")
```

``` r

library(ezrsurvey)
```

``` r

plot_rating_grid(podracing_survey, "ratings_")
```

![Stacked bar chart of six rated features in the practice survey, best
first: atmosphere 3.57, speed 3.48, venue 3.08, safety 2.88, value 2.86,
commentary 2.58. Each bar is split into the shares answering very good,
good, ok, bad, and very
bad.](survey-likert-scales_files/figure-html/unnamed-chunk-3-1.png)

`podracing_survey` is a practice dataset that comes with the package. It
holds the answers of 1,000 simulated fans of a racing series, with one
row for each respondent. The fans rated six features of the races from
“Very bad” to “Very good”. Each bar is one feature, and each segment is
the share of respondents who gave that answer. The number after the name
is the mean rating on a scale from 1 to 5, and the feature with the
highest mean is at the top.

## How the data has to look

The block is a set of columns, with one column for each feature, and the
names of these columns start in the same way. Each cell holds the answer
in words.

``` r

podracing_survey %>%
  select(starts_with("ratings_")) %>%
  head(3)
#> # A tibble: 3 × 6
#>   ratings_atmosphere ratings_commentary ratings_safety ratings_speed
#>   <chr>              <chr>              <chr>          <chr>        
#> 1 Very good          Ok                 Ok             Very good    
#> 2 Bad                Very bad           Bad            Bad          
#> 3 Very good          Good               Very good      Very good    
#> # ℹ 2 more variables: ratings_value <chr>, ratings_venue <chr>
```

The second argument, `"ratings_"`, is that shared start of the names.
The rest of each name becomes the label on the chart.

## A different scale

Unless we say otherwise, the scale is “Very bad”, “Bad”, “Ok”, “Good”,
“Very good”. For any other wording, `levels` lists the answers from
worst to best.

``` r

plot_rating_grid(podracing_survey, "partner_likeability_",
                 levels = c("Very unlikeable",
                            "Unlikeable",
                            "Likeable",
                            "Very likeable"))
```

![Stacked bar chart of how likeable three partner brands are on a
four-point scale: JawaJuice 2.84, BanthaBrew 2.82, PodTech
2.76.](survey-likert-scales_files/figure-html/unnamed-chunk-5-1.png)

An answer that is not on the scale is reported to us, and it is not
dropped without notice. To set a scale once and have every later chart
and table use it, see
[`register_order()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/register_order.md).

## The percentages behind one bar

[`calc_percentage()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/calc_percentage.md)
gives the numbers for one question. `levels` puts the answers in the
order of the scale.

``` r

scale = c("Very bad",
          "Bad",
          "Ok",
          "Good",
          "Very good")

calc_percentage(podracing_survey, ratings_venue, levels = scale)
#> # A tibble: 5 × 3
#>   ratings_venue     n   pct
#>   <ord>         <int> <dbl>
#> 1 Very bad         92     9
#> 2 Bad             230    23
#> 3 Ok              296    30
#> 4 Good            271    27
#> 5 Very good       111    11
```

## Top 2 box

The top 2 box score is the share of respondents who gave one of the two
best answers, which are “Good” and “Very good” here.
[`recode_likert()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/recode_likert.md)
turns the words into the numbers 1 to 5, so the two best answers are the
scores of 4 and above.

``` r

scored = podracing_survey %>%
  mutate(venue_score = recode_likert(ratings_venue))

round(100 * mean(scored$venue_score >= 4, na.rm = TRUE))
#> [1] 38
```

38% of the respondents rated the venue good or very good. That is the
sum of the 27% and the 11% in the table above.

For the whole block, the same two steps run across every column that
starts with `ratings_`.

``` r

podracing_survey %>%
  mutate(across(starts_with("ratings_"), recode_likert)) %>%
  summarise(across(starts_with("ratings_"),
                   ~ round(100 * mean(.x >= 4, na.rm = TRUE))))
#> # A tibble: 1 × 6
#>   ratings_atmosphere ratings_commentary ratings_safety ratings_speed
#>                <dbl>              <dbl>          <dbl>         <dbl>
#> 1                 56                 19             29            52
#> # ℹ 2 more variables: ratings_value <dbl>, ratings_venue <dbl>
```

For a bottom 2 box score, we replace `>= 4` with `<= 2`.

## Mean rating

[`calc_summary()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/calc_summary.md)
gives the mean, the median, and the standard deviation of the scores.

``` r

calc_summary(scored, venue_score)
#> # A tibble: 1 × 4
#>       n  mean median    sd
#>   <int> <dbl>  <dbl> <dbl>
#> 1  1000  3.08      3  1.14
```

The mean of 3.08 is the number beside “venue” on the chart.

## Answers worded differently

Different survey tools do not very often word a scale in the same way in
their exports.
[`recode_likert()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/recode_likert.md)
ignores capital letters and reads numbered answers such as “4 - Good”.
An answer that it cannot place becomes `NA`.

``` r

recode_likert(c("4 - Good", "very good", "Excellent"))
#> [1]  4  5 NA
```

`synonyms` maps other wordings onto the scale.

``` r

recode_likert(c("Dissatisfied", "Satisfied"),
              synonyms = list(Bad = "Dissatisfied",
                              Good = "Satisfied"))
#> [1] 2 4
```

## The same table by hand

A hand-written
[`count()`](https://dplyr.tidyverse.org/reference/count.html) and
[`mutate()`](https://dplyr.tidyverse.org/reference/mutate.html) gives us
the same percentages, with the answers in alphabetical order.

``` r

podracing_survey %>%
  count(ratings_venue) %>%
  mutate(pct = round(100 * n / sum(n)))
#> # A tibble: 5 × 3
#>   ratings_venue     n   pct
#>   <chr>         <int> <dbl>
#> 1 Bad             230    23
#> 2 Good            271    27
#> 3 Ok              296    30
#> 4 Very bad         92     9
#> 5 Very good       111    11
```

## Checking the result

Three things show us whether we can trust the numbers. The percentages
of one question add up to 100 (99 or 101 can happen through rounding).
The top 2 box score is the sum of the two best rows. And no answer was
left without a score.

``` r

result = calc_percentage(podracing_survey, ratings_venue, levels = scale)

sum(result$pct)
#> [1] 100
sum(result$pct[4:5])
#> [1] 38
sum(is.na(scored$venue_score))
#> [1] 0
```

## Where to next

- Percentages for any question: [How to calculate percentages for a
  survey question in
  R](https://mashud37.github.io/ezr-research/ezr-survey/articles/survey-percentages.md).
- The 0 to 10 recommendation question: [How to calculate the Net
  Promoter Score in
  R](https://mashud37.github.io/ezr-research/ezr-survey/articles/net-promoter-score.md).
- Which rated features matter most: [How to run a key driver analysis in
  R with relative
  weights](https://mashud37.github.io/ezr-research/ezr-survey/articles/key-driver-analysis.md).
- The same steps in Python: [How to calculate top 2 box scores for
  Likert scale data in
  Python](https://mashud37.github.io/ezr-survey-py/articles/survey-likert-scales.html).
