# How to calculate percentages for a survey question in R

The first thing that we want to know about any survey question is what
share of the respondents gave each answer.
[`calc_percentage()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/calc_percentage.md)
from the ezrsurvey package answers that in one line. It counts each
answer and leaves out blanks and “Prefer not to answer”. It returns a
frequency table, which shows the counts beside the percentages.

``` r

install.packages("ezrsurvey")
```

``` r

library(ezrsurvey)
```

``` r

calc_percentage(podracing_survey, demo_gender)
#> # A tibble: 3 × 3
#>   demo_gender     n   pct
#>   <chr>       <int> <dbl>
#> 1 Female        399    42
#> 2 Male          525    55
#> 3 Non-binary     27     3
```

`podracing_survey` is a practice dataset that comes with the package. It
holds the answers of 1,000 simulated fans of a racing series, with one
row for each respondent. `n` is the number of respondents who gave each
answer. `pct` is their share, in percent, of everyone who answered the
question.

## With your own data

Any table that has one row for each respondent works. We read the file
first, and then we name the table and the column that holds the
question.

``` r

answers = read.csv("my-survey.csv")

calc_percentage(answers, gender)
```

## Largest answer first

`sort = "desc"` puts the most common answer at the top of the table, and
`sort = "asc"` puts it at the bottom.

``` r

calc_percentage(podracing_survey, demo_job, sort = "desc")
#> # A tibble: 5 × 3
#>   demo_job                n   pct
#>   <fct>               <int> <dbl>
#> 1 Employed full-time    447    46
#> 2 Student               218    23
#> 3 Employed part-time    129    13
#> 4 Not in labour force   113    12
#> 5 Unemployed             59     6
```

## Answers in the order of the scale

Answers that are stored as text come out in alphabetical order, and that
puts “Very likely” after “Unlikely”. `levels` gives the order in which
the answers should appear.

``` r

scale = c("Very unlikely",
          "Unlikely",
          "Not sure",
          "Likely",
          "Very likely")

calc_percentage(podracing_survey, satis_return, levels = scale)
#> # A tibble: 5 × 3
#>   satis_return      n   pct
#>   <ord>         <int> <dbl>
#> 1 Very unlikely    75     8
#> 2 Unlikely        162    16
#> 3 Not sure        238    24
#> 4 Likely          270    27
#> 5 Very likely     255    26
```

To set an order once and have every later table use it, see
[`register_order()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/register_order.md).

## Leaving an answer out

`drop` removes an answer before the counting. The percentages are then
worked out again on the respondents who remain, so they still add up to
100. This is called re-basing.

``` r

calc_percentage(podracing_survey, demo_job, drop = "Unemployed")
#> # A tibble: 4 × 3
#>   demo_job                n   pct
#>   <chr>               <int> <dbl>
#> 1 Employed full-time    447    49
#> 2 Employed part-time    129    14
#> 3 Not in labour force   113    12
#> 4 Student               218    24
```

## Blanks and “Prefer not to answer”

Empty cells and non-answers such as “Prefer not to answer” are left out
unless we ask for them. In the practice data, 49 of the 1,000
respondents gave no gender, and that is why the first table counts 951
people. `na_rm = FALSE` keeps these respondents in the table.

``` r

calc_percentage(podracing_survey, demo_gender, na_rm = FALSE)
#> # A tibble: 5 × 3
#>   demo_gender                n   pct
#>   <chr>                  <int> <dbl>
#> 1 ""                        32     3
#> 2 "Female"                 399    40
#> 3 "Male"                   525    52
#> 4 "Non-binary"              27     3
#> 5 "Prefer not to answer"    17     2
```

This is also the table that a hand-written
[`count()`](https://dplyr.tidyverse.org/reference/count.html) and
[`mutate()`](https://dplyr.tidyverse.org/reference/mutate.html) gives
us, because those functions count a blank as an answer of its own.
“Male” then reads 52%, while the share among the people who answered is
55%.

## Decimal places

Percentages are rounded to whole numbers. `digits` sets the number of
decimal places.

``` r

calc_percentage(podracing_survey, demo_gender, digits = 1)
#> # A tibble: 3 × 3
#>   demo_gender     n   pct
#>   <chr>       <int> <dbl>
#> 1 Female        399  42  
#> 2 Male          525  55.2
#> 3 Non-binary     27   2.8
```

## Percentages within groups

`by` splits the respondents into groups and works out the percentages
inside each group, so that every group adds up to 100. With
`wide = TRUE` the result has one row for each group and one column for
each answer, which is the shape of a table on a slide.

``` r

calc_percentage(podracing_survey, satis_return,
                by = region,
                wide = TRUE,
                levels = scale)
#> # A tibble: 5 × 6
#>   region        `Very unlikely` Unlikely `Not sure` Likely `Very likely`
#>   <chr>                   <dbl>    <dbl>      <dbl>  <dbl>         <dbl>
#> 1 Asia                        5       12         25     24            34
#> 2 Europe                      6       16         25     28            25
#> 3 Latin America              10       11         21     30            28
#> 4 North America               8       17         24     26            24
#> 5 Oceania                    10       24         12     31            24
```

## Percentages for part of the sample

To look at only some of the respondents, we
[`filter()`](https://dplyr.tidyverse.org/reference/filter.html) them
first and pass the result on with the pipe (`%>%`).
[`library(ezrsurvey)`](https://mashud37.github.io/ezr-research/ezr-survey/)
loads dplyr, so
[`filter()`](https://dplyr.tidyverse.org/reference/filter.html) is ready
to use.

``` r

podracing_survey %>%
  filter(region == "Europe") %>%
  calc_percentage(demo_job, sort = "desc")
#> # A tibble: 5 × 3
#>   demo_job                n   pct
#>   <fct>               <int> <dbl>
#> 1 Employed full-time    139    46
#> 2 Student                69    23
#> 3 Employed part-time     39    13
#> 4 Not in labour force    29    10
#> 5 Unemployed             25     8
```

Several conditions go into the same
[`filter()`](https://dplyr.tidyverse.org/reference/filter.html),
separated by commas.

``` r

podracing_survey %>%
  filter(region == "Europe", demo_gender == "Female") %>%
  calc_percentage(demo_job, sort = "desc")
#> # A tibble: 5 × 3
#>   demo_job                n   pct
#>   <fct>               <int> <dbl>
#> 1 Employed full-time     56    48
#> 2 Student                21    18
#> 3 Employed part-time     13    11
#> 4 Not in labour force    13    11
#> 5 Unemployed             13    11
```

The `n` column shows how many respondents are left. In a small group,
each percentage rests on only a few people. Here 13 respondents make
11%.

## Weighted percentages

When the sample does not match the population, we can weight the
answers. Half of the respondents in the practice data are from North
America. Let us suppose that the fans are in fact spread across the
regions as below. `weights` takes those target shares. The table gains a
`wpct` column, which holds the weighted percentage beside the plain one.

``` r

calc_percentage(podracing_survey, satis_return,
                levels = scale,
                weights = c(variable = "region",
                                       "Asia" = 0.30,
                                       "Europe" = 0.25,
                                       "Latin America" = 0.15,
                                       "North America" = 0.25,
                                       "Oceania" = 0.05))
#> # A tibble: 5 × 4
#>   satis_return      n   pct  wpct
#>   <ord>         <int> <dbl> <dbl>
#> 1 Very unlikely    75     8     7
#> 2 Unlikely        162    16    15
#> 3 Not sure        238    24    24
#> 4 Likely          270    27    27
#> 5 Very likely     255    26    28
```

“Very likely” rises from 26% to 28%. Respondents from Asia are few in
the sample and are keener to return than others, and they now count for
more.
[`set_weights()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/set_weights.md)
stores the shares once, so that every later table is weighted.

## Several questions at once

[`calc_percentage_batch()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/calc_percentage_batch.md)
takes any number of questions and stacks their tables, with a column
that says which question each row belongs to.

``` r

calc_percentage_batch(podracing_survey, demo_gender, demo_job)
#> # A tibble: 8 × 4
#>   variable    answer                  n   pct
#>   <chr>       <chr>               <int> <dbl>
#> 1 demo_gender Female                399    42
#> 2 demo_gender Male                  525    55
#> 3 demo_gender Non-binary             27     3
#> 4 demo_job    Employed full-time    447    46
#> 5 demo_job    Employed part-time    129    13
#> 6 demo_job    Not in labour force   113    12
#> 7 demo_job    Student               218    23
#> 8 demo_job    Unemployed             59     6
```

## As a chart

The table goes straight into
[`plot_bars()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/plot_bars.md),
which chooses the direction of the bars and wraps long labels.

``` r

calc_percentage(podracing_survey, demo_job, sort = "desc") %>%
  plot_bars()
```

![Horizontal bar chart of employment status in the practice survey,
largest group first: employed full-time 46%, student 23%, employed
part-time 13%, not in labour force 12%, unemployed
6%.](survey-percentages_files/figure-html/unnamed-chunk-15-1.png)

## Saving the table

[`save_data()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/save_data.md)
writes the table to the file that we name. The ending of the file name
sets the format. `.xlsx` gives an Excel file (this needs the writexl
package), and `.csv` gives a plain text table.

``` r

calc_percentage(podracing_survey, demo_gender) %>%
  save_data("gender.xlsx")
```

## Checking the result

Two sums show us whether we can trust a table. The percentages add up to
100 (99 or 101 can happen through rounding). The counts add up to the
number of respondents who answered, and that number is never more than
the number of rows.

``` r

result = calc_percentage(podracing_survey, demo_gender)

sum(result$pct)
#> [1] 100
sum(result$n)
#> [1] 951
nrow(podracing_survey)
#> [1] 1000
```

## Where to next

- A question where respondents tick several answers needs a different
  base: [How to analyse check-all-that-apply survey questions in
  R](https://mashud37.github.io/ezr-research/ezr-survey/articles/survey-check-all-that-apply.md).
- Two questions against each other:
  [`crosstab()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/crosstab.md),
  and
  [`vignette("banner-tables")`](https://mashud37.github.io/ezr-research/ezr-survey/articles/banner-tables.md)
  for a full table of questions by groups.
- A sample that does not match the population:
  [`set_weights()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/set_weights.md).
- How far a percentage can be trusted:
  [`margin_of_error()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/margin_of_error.md)
  and
  [`diagnose()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/diagnose.md).
- The same steps in Python: [How to calculate percentages for a survey
  question in
  Python](https://mashud37.github.io/ezr-survey-py/articles/survey-percentages.html).
