# How to calculate the Net Promoter Score in R

The Net Promoter Score (NPS) comes from a single question, “How likely
are you to recommend us?”, which people answer on a scale from 0 to 10.
[`calc_nps()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/calc_nps.md)
from the ezrsurvey package works out the score in one line, together
with the three groups behind it.

``` r

install.packages("ezrsurvey")
```

``` r

library(ezrsurvey)
```

``` r

calc_nps(podracing_survey, nps_value)
#> # A tibble: 1 × 8
#>       n   nps pct_detractors pct_passives pct_promoters detractors passives promoters
#>   <int> <dbl>          <dbl>        <dbl>         <dbl>      <int>    <int>     <int>
#> 1  1000     7             25           43            32        252      426       322
```

`podracing_survey` is a practice dataset that comes with the package. It
holds the answers of 1,000 simulated fans of a racing series, with one
row for each respondent. `nps_value` holds their answers from 0 to 10.

## How the score is made

Respondents who answer 9 or 10 are called promoters. Those who answer 7
or 8 are called passives, and those who answer 0 to 6 are called
detractors. The score is the percentage of promoters minus the
percentage of detractors, so it runs from -100 to 100. Here 32%
promoters minus 25% detractors gives a score of 7.

`n` is the number of valid answers. The three `pct_` columns are the
shares of the three groups, and the last three columns are the counts
behind them. The shares are part of the result because one score can
hide different pictures. A score of 7 that comes from 32% and 25% is not
the same as a score of 7 that comes from 12% and 5%.

## With your own data

Any table that has one row for each respondent works. We read the file
first, and then we name the table and the column that holds the answers
from 0 to 10.

``` r

answers = read.csv("my-survey.csv")

calc_nps(answers, recommend)
```

Answers that are stored as text, such as “9 - very likely”, are read as
their number. Blanks and values outside 0 to 10 are left out.

## Score by group

`by` gives one score for each group.

``` r

calc_nps(podracing_survey, nps_value, by = region)
#> # A tibble: 5 × 9
#>   region            n   nps pct_detractors pct_passives pct_promoters detractors passives promoters
#>   <chr>         <int> <dbl>          <dbl>        <dbl>         <dbl>      <int>    <int>     <int>
#> 1 Asia             59    25             19           37            44         11       22        26
#> 2 Europe          314     7             23           46            30         73      146        95
#> 3 Latin America    82    12             21           46            33         17       38        27
#> 4 North America   503     4             28           40            32        141      202       160
#> 5 Oceania          42    10             24           43            33         10       18        14
```

The `n` column shows how many respondents each score rests on. The score
of 25 for Asia comes from 59 people, so a few answers can move it a long
way.

## Score for part of the sample

To look at only some of the respondents, we
[`filter()`](https://dplyr.tidyverse.org/reference/filter.html) them
first and pass the result on with the pipe (`%>%`).

``` r

podracing_survey %>%
  filter(region == "Europe") %>%
  calc_nps(nps_value)
#> # A tibble: 1 × 8
#>       n   nps pct_detractors pct_passives pct_promoters detractors passives promoters
#>   <int> <dbl>          <dbl>        <dbl>         <dbl>      <int>    <int>     <int>
#> 1   314     7             23           46            30         73      146        95
```

## As a chart

[`plot_nps()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/plot_nps.md)
draws the share of respondents at each answer from 0 to 10, coloured by
group, with the score in the title.

``` r

plot_nps(podracing_survey, nps_value)
```

![Bar chart of the answers from 0 to 10 to the recommendation question,
with detractors in red, passives in yellow, and promoters in green. The
most common answers are 8 with 22% and 7 with 20%. The title reads Net
Promoter Score of
7.](net-promoter-score_files/figure-html/unnamed-chunk-7-1.png)

[`plot_nps_gauge()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/plot_nps_gauge.md)
takes the score alone and marks it on a scale from -100 to 100.

``` r

score = calc_nps(podracing_survey, nps_value)$nps

plot_nps_gauge(score)
```

![Gauge from -100 to 100 in four bands: needs work below 0, good up to
30, great up to 70, excellent above. A marker sits at 7, in the good
band.](net-promoter-score_files/figure-html/unnamed-chunk-8-1.png)

## Which group a respondent is in

[`nps_group()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/nps_group.md)
sorts single answers into the three groups. With `labels = TRUE` it
returns the names of the groups. We can keep these names as a column of
their own and count them like any other question.

``` r

podracing_survey %>%
  mutate(group = nps_group(nps_value, labels = TRUE)) %>%
  calc_percentage(group, levels = c("Detractor", "Passive", "Promoter"))
#> # A tibble: 3 × 3
#>   group         n   pct
#>   <ord>     <int> <dbl>
#> 1 Detractor   252    25
#> 2 Passive     426    43
#> 3 Promoter    322    32
```

## The same score by hand

Without `labels`,
[`nps_group()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/nps_group.md)
returns -1 for a detractor, 0 for a passive, and 1 for a promoter. The
mean of those numbers, multiplied by 100, is the score.

``` r

nps_group(c(0, 6, 7, 8, 9, 10))
#> [1] -1 -1  0  0  1  1

round(100 * mean(nps_group(podracing_survey$nps_value), na.rm = TRUE))
#> [1] 7
```

## Checking the result

Three sums show us whether we can trust the result. The three shares add
up to 100 (99 or 101 can happen through rounding). The three counts add
up to `n`. And promoters minus detractors is the score, or one point
away from it, because each number is rounded by itself.

``` r

result = calc_nps(podracing_survey, nps_value)

result$pct_detractors + result$pct_passives + result$pct_promoters
#> [1] 100
result$detractors + result$passives + result$promoters
#> [1] 1000
result$pct_promoters - result$pct_detractors
#> [1] 7
```

## Where to next

- How far a score or a percentage can be trusted: [How to calculate the
  margin of error for a survey percentage in
  R](https://mashud37.github.io/ezr-research/ezr-survey/articles/survey-margin-of-error.md).
- A sample that does not match the population: [How to weight survey
  data to population targets in
  R](https://mashud37.github.io/ezr-research/ezr-survey/articles/survey-weighting-raking.md).
- What drives the answers to the recommendation question: [How to run a
  key driver analysis in R with relative
  weights](https://mashud37.github.io/ezr-research/ezr-survey/articles/key-driver-analysis.md).
- The same steps in Python: [How to calculate the Net Promoter Score in
  Python](https://mashud37.github.io/ezr-survey-py/articles/net-promoter-score.html).
