# How to analyse check-all-that-apply survey questions in R

A check-all-that-apply question lets each respondent tick as many
options as they like, so one person can appear under several answers. It
is also called a multiple response, multi-select, or “select all that
apply” question.
[`calc_percentage_multi()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/calc_percentage_multi.md)
from the ezrsurvey package counts such a question in one line. For each
option, it gives the number of respondents who ticked it and their share
of everyone who ticked anything.

``` r

install.packages("ezrsurvey")
```

``` r

library(ezrsurvey)
```

``` r

calc_percentage_multi(podracing_survey, "motivations_", sort = "desc")
#> # A tibble: 5 × 3
#>   option        n   pct
#>   <fct>     <int> <dbl>
#> 1 speed       772    79
#> 2 drivers     533    54
#> 3 social      437    45
#> 4 tradition   349    36
#> 5 betting     295    30
```

`podracing_survey` is a practice dataset that comes with the package. It
holds the answers of 1,000 simulated fans of a racing series, with one
row for each respondent. The fans were asked why they follow the races,
and they could tick any of five reasons. `n` is the number of
respondents who ticked the option, and `pct` is their share in percent.
The percentages add up to more than 100, because most people ticked more
than one reason.

## How the data has to look

Most survey tools export such a question as a block of columns, with one
column for each option, and the names of these columns start in the same
way. A cell holds text where the respondent ticked the option, and it is
empty where they did not tick it.

``` r

podracing_survey %>%
  select(starts_with("motivations_")) %>%
  head(4)
#> # A tibble: 4 × 5
#>   motivations_speed   motivations_drivers motivations_betting motivations_social
#>   <chr>               <chr>               <chr>               <chr>             
#> 1 "For the speed and… ""                  ""                  ""                
#> 2 "For the speed and… ""                  ""                  "A day out with f…
#> 3 "For the speed and… "To support a favo… ""                  "A day out with f…
#> 4 ""                  "To support a favo… ""                  "A day out with f…
#> # ℹ 1 more variable: motivations_tradition <chr>
```

The second argument, `"motivations_"`, is that shared start of the
names. Every column that starts with it is taken as one option, and the
rest of the name becomes the label in the table. It does not matter what
the filled cells say (text, “Yes”, or 1). It only matters that the other
cells are empty.

## What the percentage is out of

Each percentage is out of the respondents who ticked at least one
option. In the practice data, these are 978 of the 1,000 respondents.
The other 22 people ticked nothing, and we treat them as not having
answered the question. So “speed” is 772 of 978, or 79%.

Two other sums are easy to make by mistake. If we divide by all 1,000
rows, we count the people who skipped the question as if they had said
no to every option, and we get 77%. If we divide by the 2,386 ticks, we
get 32%, which is the share of ticks and not the share of people.

## Answers packed into one cell

Google Forms and many spreadsheet exports put everything that a
respondent ticked into a single cell, separated by semicolons or commas.
We name that one column, and the answers are split apart before the
counting.

``` r

answers = data.frame(
  reasons = c("Price; Quality",
              "Price",
              "",
              "Service; Price"))

calc_percentage_multi(answers, "reasons", sort = "desc")
#> # A tibble: 3 × 3
#>   option      n   pct
#>   <fct>   <int> <dbl>
#> 1 Price       3   100
#> 2 Quality     1    33
#> 3 Service     1    33
```

Three people answered, all three of them named the price, and the empty
row is left out. The function finds the separator by itself. It tries
`;`, then `|`, and then `,`. When an answer contains a comma of its own,
we name the separator with `split = ";"`.

[`split_multi()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/split_multi.md)
does the splitting only. It adds one column for each answer to the
table, which we can use in later steps.

``` r

split_multi(answers, reasons)
#> # A tibble: 4 × 4
#>   reasons          reasons_Price reasons_Quality reasons_Service
#>   <chr>            <chr>         <chr>           <chr>          
#> 1 "Price; Quality" "Price"       "Quality"       ""             
#> 2 "Price"          "Price"       ""              ""             
#> 3 ""               ""            ""              ""             
#> 4 "Service; Price" "Price"       ""              "Service"
```

## With your own data

We read the file first, and then we name the table and the start of the
column names (or the one packed column).

``` r

answers = read.csv("my-survey.csv")

calc_percentage_multi(answers, "reasons_", sort = "desc")
```

The table needs one row for each respondent. If a respondent can take up
several rows, `id` names the column that identifies them, so that each
person is counted once.

``` r

calc_percentage_multi(answers, "reasons_", id = respondent_id)
```

## Decimal places

Percentages are rounded to whole numbers. `digits` sets the number of
decimal places.

``` r

calc_percentage_multi(podracing_survey, "motivations_",
                      sort = "desc",
                      digits = 1)
#> # A tibble: 5 × 3
#>   option        n   pct
#>   <fct>     <int> <dbl>
#> 1 speed       772  78.9
#> 2 drivers     533  54.5
#> 3 social      437  44.7
#> 4 tradition   349  35.7
#> 5 betting     295  30.2
```

## Leaving an option out

`drop` removes an option before the counting. Respondents who ticked
nothing else then no longer count as having answered, so the other
percentages can rise a little.

``` r

calc_percentage_multi(podracing_survey, "motivations_",
                      sort = "desc",
                      drop = "betting")
#> # A tibble: 4 × 3
#>   option        n   pct
#>   <fct>     <int> <dbl>
#> 1 speed       772    80
#> 2 drivers     533    55
#> 3 social      437    45
#> 4 tradition   349    36
```

## Percentages within groups

`by` splits the respondents into groups. Each percentage is then out of
the respondents in that group who ticked at least one option.

``` r

calc_percentage_multi(podracing_survey, "motivations_", by = region) %>%
  print(n = 25)
#> # A tibble: 25 × 4
#>    region        option        n   pct
#>    <chr>         <chr>     <int> <dbl>
#>  1 Asia          betting      25    44
#>  2 Asia          drivers      27    47
#>  3 Asia          social       28    49
#>  4 Asia          speed        45    79
#>  5 Asia          tradition    22    39
#>  6 Europe        betting      92    30
#>  7 Europe        drivers     168    55
#>  8 Europe        social      141    46
#>  9 Europe        speed       244    79
#> 10 Europe        tradition    96    31
#> 11 Latin America betting      26    32
#> 12 Latin America drivers      46    57
#> 13 Latin America social       38    48
#> 14 Latin America speed        70    88
#> 15 Latin America tradition    23    29
#> 16 North America betting     139    28
#> 17 North America drivers     263    53
#> 18 North America social      216    44
#> 19 North America speed       387    78
#> 20 North America tradition   190    39
#> 21 Oceania       betting      13    32
#> 22 Oceania       drivers      29    71
#> 23 Oceania       social       14    34
#> 24 Oceania       speed        26    63
#> 25 Oceania       tradition    18    44
```

## Percentages for part of the sample

To look at only some of the respondents, we
[`filter()`](https://dplyr.tidyverse.org/reference/filter.html) them
first and pass the result on with the pipe (`%>%`).

``` r

podracing_survey %>%
  filter(region == "Europe") %>%
  calc_percentage_multi("motivations_", sort = "desc")
#> # A tibble: 5 × 3
#>   option        n   pct
#>   <fct>     <int> <dbl>
#> 1 speed       244    79
#> 2 drivers     168    55
#> 3 social      141    46
#> 4 tradition    96    31
#> 5 betting      92    30
```

## As a chart

The table goes straight into
[`plot_bars()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/plot_bars.md).

``` r

calc_percentage_multi(podracing_survey, "motivations_", sort = "desc") %>%
  plot_bars()
```

![Horizontal bar chart of the reasons for following the races in the
practice survey, largest first: speed 79%, drivers 54%, social 45%,
tradition 36%, betting
30%.](survey-check-all-that-apply_files/figure-html/unnamed-chunk-13-1.png)

## The same table by hand

These are the steps behind the one line, written out with dplyr and
tidyr. We put every cell of the block on a row of its own and keep the
cells that are ticked. Then we count them by option and divide by the
number of different respondents who are left.

``` r

ticks = podracing_survey %>%
  select(respondent_id, starts_with("motivations_")) %>%
  pivot_longer(starts_with("motivations_"),
               names_to = "option",
               values_to = "answer") %>%
  filter(answer != "")

answered = n_distinct(ticks$respondent_id)
answered
#> [1] 978

ticks %>%
  count(option) %>%
  mutate(pct = round(100 * n / answered))
#> # A tibble: 5 × 3
#>   option                    n   pct
#>   <chr>                 <int> <dbl>
#> 1 motivations_betting     295    30
#> 2 motivations_drivers     533    54
#> 3 motivations_social      437    45
#> 4 motivations_speed       772    79
#> 5 motivations_tradition   349    36
```

## Checking the result

Three things show us whether we can trust the table. The percentages add
up to more than 100. No count is larger than the number of respondents
who answered. And that number is never more than the number of rows.

``` r

result = calc_percentage_multi(podracing_survey, "motivations_")

sum(result$pct)
#> [1] 244
max(result$n)
#> [1] 772
answered
#> [1] 978
nrow(podracing_survey)
#> [1] 1000
```

## Where to next

- A question with one answer per respondent: [How to calculate
  percentages for a survey question in
  R](https://mashud37.github.io/ezr-research/ezr-survey/articles/survey-percentages.md).
- A check-all-that-apply question against groups in one full table:
  [`vignette("banner-tables")`](https://mashud37.github.io/ezr-research/ezr-survey/articles/banner-tables.md).
- Putting the answers in a fixed order:
  [`register_order()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/register_order.md).
- The same steps in Python: [How to count multiple-response survey
  answers in
  Python](https://mashud37.github.io/ezr-survey-py/articles/survey-check-all-that-apply.html).
