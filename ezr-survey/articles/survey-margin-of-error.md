# How to calculate the margin of error for a survey percentage in R

A survey asks a sample of people and not everyone. Each percentage would
therefore come out a little differently if we asked another sample. The
margin of error tells us by how much.
[`diagnose()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/diagnose.md)
from the ezrsurvey package works it out in one line.

``` r

install.packages("ezrsurvey")
```

``` r

library(ezrsurvey)
```

``` r

diagnose(podracing_survey, demo_gender)
#> # A tibble: 1 × 10
#>   variable    type  unit      n n_eff estimate    se   rse   moe precision     
#>   <chr>       <chr> <chr> <int> <dbl>    <dbl> <dbl> <dbl> <dbl> <chr>         
#> 1 demo_gender prop  ppt     951   951     55.2  1.61  2.92  3.16 high precision
```

`podracing_survey` is a practice dataset that comes with the package. It
holds the answers of 1,000 simulated fans of a racing series, with one
row for each respondent. The row reads as follows. Of the 951
respondents who gave their gender (`n`), 55.2% gave the most common
answer (`estimate`). The margin of error (`moe`) is 3.16 percentage
points. With 95% confidence, the share among all fans lies between 52.0%
and 58.4%.

`se` is the standard error, which is the margin before it is multiplied
by 1.96. `rse` is the relative standard error, which is the standard
error in percent of the estimate. `precision` puts the relative standard
error into words.

For a question with answers in words, the estimate is always the share
of the most common answer.

## From a percentage and a sample size

For a percentage that we take from a report, two numbers are enough. We
need the percentage and the number of respondents behind it.
[`se_prop()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/se_prop.md)
gives the standard error, and
[`margin_of_error()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/margin_of_error.md)
turns it into the margin. `pctp = TRUE` asks for percentage points.

``` r

margin_of_error(se_prop(0.55, 951, pctp = TRUE))
#> [1] 3.161938
```

The next call does the same for a share of 26% among 1,000 respondents.

``` r

margin_of_error(se_prop(0.26, 1000, pctp = TRUE))
#> [1] 2.718683
```

## Another confidence level

The margin is the standard error multiplied by `z`. The usual value of
1.96 gives 95% confidence, and 2.58 gives 99%.

``` r

margin_of_error(se_prop(0.55, 951, pctp = TRUE), z = 2.58)
#> [1] 4.162143
```

[`diagnose()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/diagnose.md)
takes the same `z`.

## The margin of a mean

For a column of numbers, the estimate is the mean, and the margin is in
the units of the question. People answer the recommendation question on
a scale from 0 to 10.

``` r

diagnose(podracing_survey, nps_value)
#> # A tibble: 1 × 10
#>   variable  type  unit       n n_eff estimate    se   rse   moe precision     
#>   <chr>     <chr> <chr>  <int> <dbl>    <dbl> <dbl> <dbl> <dbl> <chr>         
#> 1 nps_value mean  points  1000  1000     7.56  0.06  0.74  0.11 high precision
```

The mean answer is 7.56, give or take 0.11 points.

## Several questions at once

[`diagnose()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/diagnose.md)
takes any number of columns, by name or by the start of their names.

``` r

diagnose(podracing_survey, starts_with("ratings_"))
#> # A tibble: 6 × 10
#>   variable           type  unit      n n_eff estimate    se   rse   moe precision     
#>   <chr>              <chr> <chr> <int> <dbl>    <dbl> <dbl> <dbl> <dbl> <chr>         
#> 1 ratings_atmosphere prop  ppt    1000  1000     30.1  1.45  4.82  2.84 high precision
#> 2 ratings_commentary prop  ppt    1000  1000     33    1.49  4.51  2.91 high precision
#> 3 ratings_safety     prop  ppt    1000  1000     34.9  1.51  4.32  2.95 high precision
#> 4 ratings_speed      prop  ppt    1000  1000     29.6  1.44  4.88  2.83 high precision
#> 5 ratings_value      prop  ppt    1000  1000     28    1.42  5.07  2.78 precise       
#> 6 ratings_venue      prop  ppt    1000  1000     29.6  1.44  4.88  2.83 high precision
```

## Within groups

`by` works out the margin inside each group.

``` r

diagnose(podracing_survey, demo_gender, by = region)
#> # A tibble: 5 × 11
#>   region        variable    type  unit      n n_eff estimate    se   rse   moe precision     
#>   <chr>         <chr>       <chr> <chr> <int> <dbl>    <dbl> <dbl> <dbl> <dbl> <chr>         
#> 1 Asia          demo_gender prop  ppt      57    57     54.4  6.6  12.1  12.9  satisfactory  
#> 2 Europe        demo_gender prop  ppt     304   304     58.2  2.83  4.86  5.54 high precision
#> 3 Latin America demo_gender prop  ppt      75    75     56    5.73 10.2  11.2  satisfactory  
#> 4 North America demo_gender prop  ppt     475   475     53.3  2.29  4.3   4.49 high precision
#> 5 Oceania       demo_gender prop  ppt      40    40     55    7.87 14.3  15.4  satisfactory
```

The margin grows as the group gets smaller. For the 40 respondents from
Oceania the margin is 15.4 points, so their 55% could be anything from
40% to 70%.

## Relative standard error

[`rse()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/rse.md)
divides a standard error by its estimate. This makes a percentage and a
rating comparable, and it is the number behind the `precision` column.

``` r

rse(55.2, se_prop(0.552, 951, pctp = TRUE))
#> [1] 2.921321
```

## The whole survey in a few lines

[`precision_summary()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/precision_summary.md)
looks at every suitable column and writes the result as sentences that
can go into the notes of a report.

``` r

precision_summary(podracing_survey)
#> Survey precision summary
#> - Based on 1,000 total responses (per-question base of 776 to 1,000).
#> - Point ratings carry a sampling margin of about +/-0.40 points (up to +/-0.69) at 95% confidence.
#> - Percentages carry a sampling margin of about +/-3.0 percentage points (worst case +/-3.1 at a 50/50 split).
#> - Overall relative standard error of about 4.2% -- high precision.
```

## The same margin by hand

The standard error of a share `p` among `n` respondents is the square
root of `p * (1 - p) / n`. We multiply it by 1.96, and by 100 for
percentage points, and we get the margin of the first table.

``` r

p = 0.552
n = 951

round(100 * 1.96 * sqrt(p * (1 - p) / n), 2)
#> [1] 3.16
```

## Checking the result

No percentage has a wider margin than a share of 50% has on the same
number of respondents. For the full sample of 1,000 that ceiling is 3.1
points, and every margin that is worked out on all respondents has to be
below it.

``` r

margin_of_error(se_prop(0.5, 1000, pctp = TRUE))
#> [1] 3.099032
```

These formulas are for a simple random sample. For weighted data, we
pass the effective sample size as `n`. The weighting article shows where
to read it.

## Where to next

- Weights and the effective sample size: [How to weight survey data to
  population targets in
  R](https://mashud37.github.io/ezr-research/ezr-survey/articles/survey-weighting-raking.md).
- The percentages themselves: [How to calculate percentages for a survey
  question in
  R](https://mashud37.github.io/ezr-research/ezr-survey/articles/survey-percentages.md).
- The same steps in Python: [How to calculate the margin of error and
  relative standard error of a survey estimate in
  Python](https://mashud37.github.io/ezr-survey-py/articles/survey-margin-of-error.html).
