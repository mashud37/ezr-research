# How to weight survey data to population targets in R

Samples do not very often match the populations that they represent.
People from one region answer more often than others, people who
identify with one gender less than others. Weighting a survey makes each
respondent count for more or less within our calculations until the
sample has the shares the real population is known to have.
[`set_weights()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/set_weights.md)
from the ezrsurvey package takes those target shares once, and every
later table is weighted.

``` r

install.packages("ezrsurvey")
```

``` r

library(ezrsurvey)
```

``` r

use_dataset(podracing_survey)

set_weights(
  c(variable = "demo_gender",
               "Male" = 0.49,
               "Female" = 0.49,
               "Non-binary" = 0.02),
  c(variable = "region",
               "Asia" = 0.30,
               "Europe" = 0.25,
               "Latin America" = 0.15,
               "North America" = 0.25,
               "Oceania" = 0.05))
#> Weighting on 2 variable(s): demo_gender, region. Design effect 2.24, effective n = 446 of 1000.

calc_percentage(podracing_survey, region)
#> # A tibble: 5 × 4
#>   region            n   pct  wpct
#>   <chr>         <int> <dbl> <dbl>
#> 1 Asia             59     6    30
#> 2 Europe          314    31    25
#> 3 Latin America    82     8    15
#> 4 North America   503    50    25
#> 5 Oceania          42     4     5
```

`podracing_survey` is a practice dataset that comes with the package. It
holds the answers of 1,000 simulated fans of a racing series, with one
row for each respondent. Half of these respondents are from North
America. Let us suppose that the fans are in fact spread across the
regions as the targets say. `pct` is the share of each region in the
sample. `wpct` is the weighted share, and it now equals the target.

## What the call does

Each target names a column (`variable`) and the share that every answer
in that column should have. With one column, the weight of a respondent
is the target share of their answer divided by the share of that answer
in the sample. With several columns, no single division fits all of
them. The weights are then adjusted for one column after the other,
round after round, until every column matches its targets. This method
is called raking. It is also known as rim weighting or iterative
proportional fitting.

[`use_dataset()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/use_dataset.md)
names the table that we work on during the session. Once it is set,
[`set_weights()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/set_weights.md)
reports straight away what the weighting costs us in precision (see
below).

Every answer that occurs in the column needs a share, and a missing
share is an error. Respondents who left a weighting column blank keep
their weight unadjusted for that column.

## Every later table is weighted

Tables of percentages gain the `wpct` column.

``` r

calc_percentage(podracing_survey, satis_return,
                levels = c("Very unlikely",
                           "Unlikely",
                           "Not sure",
                           "Likely",
                           "Very likely"))
#> # A tibble: 5 × 4
#>   satis_return      n   pct  wpct
#>   <ord>         <int> <dbl> <dbl>
#> 1 Very unlikely    75     8     7
#> 2 Unlikely        162    16    14
#> 3 Not sure        238    24    24
#> 4 Likely          270    27    27
#> 5 Very likely     255    26    28
```

Other results are weighted in place. The Net Promoter Score is 12 with
the weights. `weights = FALSE` leaves the weights out for one call, and
the score is then 7.

``` r

calc_nps(podracing_survey, nps_value)
#> # A tibble: 1 × 8
#>       n   nps pct_detractors pct_passives pct_promoters detractors passives promoters
#>   <int> <dbl>          <dbl>        <dbl>         <dbl>      <int>    <int>     <int>
#> 1  1000    12             23           42            35        252      426       322

calc_nps(podracing_survey, nps_value, weights = FALSE)
#> # A tibble: 1 × 8
#>       n   nps pct_detractors pct_passives pct_promoters detractors passives promoters
#>   <int> <dbl>          <dbl>        <dbl>         <dbl>      <int>    <int>     <int>
#> 1  1000     7             25           43            32        252      426       322
```

[`calc_summary()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/calc_summary.md)
and
[`crosstab()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/crosstab.md)
follow the weights in the same way.

## What the weighting costs

Weighted respondents no longer count equally, and that makes every
result less precise than it was before. The message from
[`set_weights()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/set_weights.md)
puts a number on this loss. It reports a design effect of 2.24 and an
effective sample size of 446. This means that our 1,000 weighted
respondents are worth as much as 446 unweighted respondents. Targets
that are far from the shares in the sample cost the most. Here people
from Asia make up 6% of the sample and 30% of the target.

[`weight_vector()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/weight_vector.md)
returns the weight of each respondent, which we can look at or keep as a
column.

``` r

weights = weight_vector(podracing_survey)

summary(weights)
#>    Min. 1st Qu.  Median    Mean 3rd Qu.    Max. 
#>  0.2981  0.4365  0.5844  1.0000  0.9461  6.0755
```

The mean weight is always 1. The largest weight here is about 6, which
means that one such respondent counts as six people. A few very large
weights are a sign that too few people from a target group are in the
sample to carry the share of that group.

The effective sample size is the squared sum of the weights divided by
the sum of their squares.

``` r

sum(weights)^2 / sum(weights^2)
#> [1] 446.1459
```

## Weights for one call only

Any of the tables takes a target in `weights` and uses it for that call
alone, whatever weights the session holds.

``` r

calc_percentage(podracing_survey, demo_gender,
                weights = c(variable = "demo_gender",
                                       "Male" = 0.49,
                                       "Female" = 0.49,
                                       "Non-binary" = 0.02))
#> # A tibble: 3 × 4
#>   demo_gender     n   pct  wpct
#>   <chr>       <int> <dbl> <dbl>
#> 1 Female        399    42    49
#> 2 Male          525    55    49
#> 3 Non-binary     27     3     2
```

## Switching the weights off

[`clear_weights()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/weights_scheme.md)
removes the weights from the session, and
[`has_weights()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/weights_scheme.md)
says whether any weights are set.

``` r

clear_weights()

has_weights()
#> [1] FALSE
```

## The same weights by hand

For one column, the weight is the target share divided by the share in
the sample. The package returns the same numbers as our calculation by
hand.

``` r

targets = c("Asia" = 0.30,
            "Europe" = 0.25,
            "Latin America" = 0.15,
            "North America" = 0.25,
            "Oceania" = 0.05)
in_sample = prop.table(table(podracing_survey$region))

round(targets / in_sample[names(targets)], 2)
#> 
#>          Asia        Europe Latin America North America       Oceania 
#>          5.08          0.80          1.83          0.50          1.19

by_package = weight_vector(podracing_survey, c(variable = "region", targets))

round(tapply(by_package, podracing_survey$region, unique), 2)
#>          Asia        Europe Latin America North America       Oceania 
#>          5.08          0.80          1.83          0.50          1.19
```

## Checking the result

Two things show us whether the weighting worked. First, the weighted
shares of each weighting column equal its targets, as in the first
table. Second, the weights have a mean of 1, so the weighted number of
respondents is the number of rows.

``` r

mean(weights)
#> [1] 1
sum(weights)
#> [1] 1000
nrow(podracing_survey)
#> [1] 1000
```

The weights correct the shares of the columns that are named in the
targets, and they correct nothing else. A sample that was drawn in
strata or clusters needs a design-based analysis, and the survey package
is the tool for that.

## Where to next

- The margin of error, where the effective sample size takes the place
  of `n`: [How to calculate the margin of error for a survey percentage
  in
  R](https://mashud37.github.io/ezr-research/ezr-survey/articles/survey-margin-of-error.md).
- The tables that follow the weights: [How to calculate percentages for
  a survey question in
  R](https://mashud37.github.io/ezr-research/ezr-survey/articles/survey-percentages.md)
  and [How to calculate the Net Promoter Score in
  R](https://mashud37.github.io/ezr-research/ezr-survey/articles/net-promoter-score.md).
- The same steps in Python: [How to weight survey data in Python by rim
  weighting](https://mashud37.github.io/ezr-survey-py/articles/survey-weighting-raking.html).
