# How to analyse European Social Survey data in R

The European Social Survey asks people in about thirty European
countries the same questions every two years. It asks about trust,
politics, wellbeing, and many other topics, and anyone may download the
data for free. Three steps take us from the downloaded file to a result
that we can publish. We read the file with its labels, we weight it with
the analysis weight that the survey ships, and we check one figure
against a published report.

``` r

install.packages(c("ezrsurvey", "haven"))
```

``` r

library(ezrsurvey)

ess = read_labelled("ESS11e04_2.sav")

austria = ess %>%
  filter(cntry == "Austria")

set_weights("anweight")

calc_summary(austria, trstprl, by = gndr)
#> # A tibble: 2 × 5
#>   gndr       n  mean median    sd
#>   <fct>  <int> <dbl>  <dbl> <dbl>
#> 1 Male     982  5.26      6  2.45
#> 2 Female  1346  5.25      5  2.48
```

These are the people in Austria who answered round 11 of the survey in
2023. `trstprl` is the question “How much do you personally trust the
Austrian parliament?”, answered on a scale from 0 (no trust at all) to
10 (complete trust). Men and women in Austria trust their parliament to
almost the same degree, a little above 5 on average.

## Getting the data

We register for free on the [ESS Data Portal](https://ess.sikt.no) and
download the integrated file of a round in SPSS format (`.sav`). The
file name carries the round and the edition. `ESS11e04_2.sav` is round
11, edition 4.2, and a later edition will have another name. The survey
releases its data under the Creative Commons licence CC BY-NC-SA 4.0.
This licence allows any use that is not commercial, as long as we name
the source. ezrsurvey may be used for any purpose, commercial work
included. This is why the data does not come with the package and why we
each download our own copy.

## Reading the file with its labels

[`read_labelled()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/read_labelled.md)
reads SPSS and Stata files. It needs the haven package. The European
Social Survey stores every answer as a number and keeps the words in
labels.
[`read_labelled()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/read_labelled.md)
turns a column into a factor when its labels are words, and it keeps a
column as numbers when only the ends of a scale are labelled.

``` r

class(ess$gndr)
#> [1] "factor"
levels(ess$gndr)
#> [1] "Male"   "Female"

class(ess$trstprl)
#> [1] "numeric"
```

The survey also marks some codes as missing, such as 77 for “Refusal”,
88 for “Don’t know”, and 99 for “No answer”.
[`read_labelled()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/read_labelled.md)
turns these codes into `NA`, so that they cannot enter a mean by
mistake.

``` r

summary(austria$trstprl)
#>    Min. 1st Qu.  Median    Mean 3rd Qu.    Max.     NAs 
#>   0.000   3.000   5.000   5.086   7.000  10.000      26
```

The 26 people with `NA` refused, did not know, or gave no answer.

## Reproducing a published table

The Austrian team of the European Social Survey publishes a report on
each round. Its report on round 11 (Fink, Grand, and Cvitic, 2026)
prints the shares of people in Austria who trust their parliament very
little, a little, to a middle degree, quite a lot, and very much (Table
7). The report groups the 11 points of the scale into five bands. We
group them in the same way.

``` r

austria = austria %>%
  mutate(trust_band = cut(trstprl,
                          breaks = c(-1, 1, 3, 6, 8, 10),
                          labels = c("0-1",
                                     "2-3",
                                     "4-6",
                                     "7-8",
                                     "9-10")))

calc_percentage(austria, trust_band, digits = 1, weights = FALSE)
#> # A tibble: 5 × 3
#>   trust_band     n   pct
#>   <ord>      <int> <dbl>
#> 1 0-1          217   9.3
#> 2 2-3          379  16.3
#> 3 4-6         1034  44.4
#> 4 7-8          530  22.8
#> 5 9-10         168   7.2

calc_summary(austria, trstprl, weights = FALSE)
#> # A tibble: 1 × 4
#>       n  mean median    sd
#>   <int> <dbl>  <dbl> <dbl>
#> 1  2328  5.09      5  2.45
```

The report prints 9.3, 16.3, 44.4, 22.8, and 7.2 percent and a mean of
5.1. These are our numbers to the last digit. The counts agree as well.
The report names 2,328 people who answered the question, and `n` is
2,328 here. The report did not weight this table, so we turned the
weights off with `weights = FALSE` for these two calls.

## Weighting with anweight

The European Social Survey ships several weights with its data and
recommends the analysis weight `anweight` for all analyses. The analysis
weight corrects for the chance that each person had of being selected.
It also brings the sample in line with the population by age, gender,
education, and region, and it gives each country its share of the
European population.
[`set_weights()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/set_weights.md)
takes the name of the column, and every later table is weighted with it.

``` r

set_weights("anweight")
#> Weighting scheme stored for: anweight. It applies once a dataset is in play.

calc_percentage(austria, trust_band, digits = 1)
#> # A tibble: 5 × 4
#>   trust_band     n   pct  wpct
#>   <ord>      <int> <dbl> <dbl>
#> 1 0-1          217   9.3   7.9
#> 2 2-3          379  16.3  17.1
#> 3 4-6         1034  44.4  40.9
#> 4 7-8          530  22.8  26.4
#> 5 9-10         168   7.2   7.8
```

`pct` is the share among the people who answered. `wpct` is the share
once the weights have been applied. With the weights, 26.4% rather than
22.8% of people in Austria trust their parliament quite a lot (7 or 8 on
the scale). Weighting moves a figure by a few points here. This is the
reason why a published figure should always say whether it was weighted,
and with which weight.

[`set_weights()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/set_weights.md)
scales the column to a mean of 1, so the weighted number of people
equals the number of rows.

## What the weighting costs

Weighted respondents no longer count equally, and that makes every
result less precise than it was before.
[`diagnose()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/diagnose.md)
reports the effective sample size, `n_eff`, next to the number of people
who answered.

``` r

use_dataset(austria)

diagnose(trstprl)
#> # A tibble: 1 × 10
#>   variable type  unit       n n_eff estimate    se   rse   moe precision     
#>   <chr>    <chr> <chr>  <int> <dbl>    <dbl> <dbl> <dbl> <dbl> <chr>         
#> 1 trstprl  mean  points  2328 1205.     5.25  0.07  1.35  0.14 high precision
```

This means that our 2,328 weighted respondents are worth as much as
1,205 unweighted respondents. The margin of error of a weighted result
is based on `n_eff`, not on `n`.

## Comparing countries

[`calc_summary()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/calc_summary.md)
with `by = cntry` gives the weighted mean for each country.

``` r

calc_summary(ess, trstprl, by = cntry) %>%
  arrange(desc(mean)) %>%
  print(n = Inf)
#> # A tibble: 30 × 5
#>    cntry              n  mean median    sd
#>    <fct>          <int> <dbl>  <dbl> <dbl>
#>  1 Norway          1331  6.47      7  2.37
#>  2 Switzerland     1326  6.42      7  1.97
#>  3 Finland         1559  6.39      7  2.16
#>  4 Sweden          1223  6.28      7  2.23
#>  5 Iceland          834  5.41      6  2.32
#>  6 Netherlands     1675  5.31      6  2.14
#>  7 Austria         2328  5.25      5  2.46
#>  8 Ireland         1935  5.04      5  2.48
#>  9 Germany         2402  4.73      5  2.71
#> 10 Belgium         1565  4.63      5  2.41
#> 11 Hungary         2083  4.57      5  2.90
#> 12 Estonia         1271  4.53      5  2.60
#> 13 Portugal        1337  4.31      5  2.58
#> 14 Italy           2809  4.30      5  2.41
#> 15 Spain           1795  4.29      5  2.61
#> 16 Slovenia        1225  4.16      4  2.41
#> 17 Serbia          1456  4.11      4  3.09
#> 18 France          1727  4.10      5  2.48
#> 19 Slovakia        1432  4.07      4  2.77
#> 20 Montenegro      1555  3.95      4  2.47
#> 21 Poland          1403  3.91      4  2.66
#> 22 Israel           872  3.86      4  2.73
#> 23 Cyprus           676  3.86      4  2.43
#> 24 United Kingdom  1642  3.81      4  2.52
#> 25 Lithuania       1354  3.79      4  2.53
#> 26 Greece          2739  3.22      3  2.14
#> 27 Latvia          1222  3.15      3  2.50
#> 28 Croatia         1525  3.01      3  2.51
#> 29 Bulgaria        2216  2.43      2  2.18
#> 30 Ukraine         2601  2.14      1  2.53
```

People in Norway, Switzerland, and Finland trust their parliaments the
most, and people in Bulgaria and Ukraine trust theirs the least. Within
one country, the part of the analysis weight that represents the size of
the population is the same for everyone. It matters when we pool the
countries, because each country then counts with its share of the
European population.

``` r

calc_summary(ess, trstprl)
#> # A tibble: 1 × 4
#>       n  mean median    sd
#>   <int> <dbl>  <dbl> <dbl>
#> 1 49118  4.21      5  2.68
```

## The same result by hand

A weighted mean is the sum of each answer times its weight, divided by
the sum of the weights. The package returns the same number as our
calculation by hand.

``` r

answered = austria %>%
  filter(!is.na(trstprl))

sum(answered$trstprl * answered$anweight) / sum(answered$anweight)
#> [1] 5.254721

calc_summary(austria, trstprl)$mean
#> [1] 5.254721
```

## Checking the result

Two things show us that the file was read and weighted as intended.
First, the unweighted table reproduces the published report. Second, the
weighted mean equals our sum by hand.

The weights correct for selection and for the make-up of the population,
and they correct nothing else. The European Social Survey also ships the
strata and clusters (`stratum` and `psu`) of its samples. Standard
errors that allow for these need a design-based analysis, and the survey
package is the tool for that.

## Where to next

- The weighting itself, with our own targets: [How to weight survey data
  to population targets in
  R](https://mashud37.github.io/ezr-research/ezr-survey/articles/survey-weighting-raking.md).
- The margin of error with weights: [How to calculate the margin of
  error for a survey percentage in
  R](https://mashud37.github.io/ezr-research/ezr-survey/articles/survey-margin-of-error.md).
- The same steps in Python: [How to analyse European Social Survey data
  in
  Python](https://mashud37.github.io/ezr-survey-py/articles/survey-european-social-survey.html).

## Source

Fink, M., Grand, P., and Cvitic, J. (2026). *Ergebnis-Bericht der Welle
11 des European Social Survey (ESS)*. Vienna, Federal Ministry of Social
Affairs. Table 7.

European Social Survey European Research Infrastructure (ESS ERIC)
(2026). *ESS11 integrated file, edition 4.2*. Sikt, Norwegian Agency for
Shared Services in Education and Research. <doi:10.21338/ess11e04_2>.
