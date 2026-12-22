# How to make a crosstab or banner table from survey data in R

A banner table is a crosstab of many questions at once. It has every
question down the side, every way of splitting the sample across the
top, and one column for the sample as a whole.
[`crosstab_banner()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/crosstab_banner.md)
from the ezrsurvey package writes it in one call. We name the questions
as `rows` and the splits as `cols`.

``` r

install.packages("ezrsurvey")
```

``` r

library(ezrsurvey)
#> Loading required package: dplyr
#> 
#> Attaching package: 'dplyr'
#> The following objects are masked from 'package:stats':
#> 
#>     filter, lag
#> The following objects are masked from 'package:base':
#> 
#>     intersect, setdiff, setequal, union
#> Loading required package: ggplot2
#> Loading required package: tidyr
#> Loading required package: tibble
#> Loading required package: readr
#> Loading required package: stringr
#> Loading required package: purrr
```

``` r

crosstab_banner(podracing_survey,
                rows = c(satis_return, demo_edu),
                cols = c(demo_gender, region))
#> # A tibble: 12 × 11
#>    variable item  Overall Female  Male `Non-binary`  Asia Europe `Latin America`
#>    <chr>    <chr>   <dbl>  <dbl> <dbl>        <dbl> <dbl>  <dbl>           <dbl>
#>  1 demo_edu Bach…      25     26    25           22    23     28              15
#>  2 demo_edu Doct…       4      3     4            4     4      3               5
#>  3 demo_edu Lowe…      11     12    11           15    12     10              10
#>  4 demo_edu Mast…      13     12    13           19    11     15               9
#>  5 demo_edu Prim…       4      3     5            7     7      6               4
#>  6 demo_edu Shor…      13     14    12            4    19     11              17
#>  7 demo_edu Uppe…      30     30    31           30    25     26              41
#>  8 satis_r… Like…      27     28    27           15    24     28              30
#>  9 satis_r… Not …      24     25    22           33    25     25              21
#> 10 satis_r… Unli…      16     14    17           26    12     16              11
#> 11 satis_r… Very…      26     24    26           26    34     25              28
#> 12 satis_r… Very…       8      9     7            0     5      6              10
#> # ℹ 2 more variables: `North America` <dbl>, Oceania <dbl>
```

`podracing_survey` is a practice dataset that comes with the package. It
holds the answers of 1,000 simulated fans of a racing series, with one
row for each respondent.

The banner is the table that a client actually works from. It is the
first deliverable of most projects. It is also the one that takes
longest to build by hand, because it is the same cross-tab written out
dozens of times.

## The shape of it

Three things are worth noticing in that output. Every question keeps its
own answers as rows, so questions with different scales stack in one
table. The `Overall` column is the whole sample, and a reader compares
each group against it. And the percentages are column percentages. They
run down each group, so they answer the question “what does this group
look like”. They do not answer the question “where do the respondents
who gave this answer come from”.

`tidyselect` helpers work, and that is how a block of rating questions
goes in.

``` r

crosstab_banner(podracing_survey,
                rows = starts_with("ratings_"),
                cols = demo_gender)
#> # A tibble: 30 × 6
#>    variable           item      Overall Female  Male `Non-binary`
#>    <chr>              <chr>       <dbl>  <dbl> <dbl>        <dbl>
#>  1 ratings_atmosphere Bad            14     13    15            7
#>  2 ratings_atmosphere Good           30     29    32           15
#>  3 ratings_atmosphere Ok             25     28    21           48
#>  4 ratings_atmosphere Very bad        5      5     6            0
#>  5 ratings_atmosphere Very good      26     25    26           30
#>  6 ratings_commentary Bad            33     33    33           33
#>  7 ratings_commentary Good           15     15    16           11
#>  8 ratings_commentary Ok             32     33    32           37
#>  9 ratings_commentary Very bad       16     15    17           15
#> 10 ratings_commentary Very good       4      4     3            4
#> # ℹ 20 more rows
```

## Numbers and categories in one table

A numeric question has no answers to count. Counting it would produce
one row for each distinct value. When the banner is handed a numeric
question, it switches to a block of statistics instead, and it says so
in the labels of the rows.

``` r

crosstab_banner(podracing_survey,
                rows = c(nps_value, demo_age),
                cols = demo_gender)
#> # A tibble: 10 × 6
#>    variable  item   Overall Female  Male `Non-binary`
#>    <chr>     <chr>    <dbl>  <dbl> <dbl>        <dbl>
#>  1 demo_age  mean     32.6   32.9  32.3         31.2 
#>  2 demo_age  median   32     33    32           31   
#>  3 demo_age  sd       11.2   11.4  11.1         11.1 
#>  4 demo_age  p25      24     25    24           23.5 
#>  5 demo_age  p75      40     40    40           37   
#>  6 nps_value mean      7.56   7.51  7.61         7.56
#>  7 nps_value median    8      8     8            8   
#>  8 nps_value sd        1.76   1.81  1.72         1.69
#>  9 nps_value p25       6      6     7            7   
#> 10 nps_value p75       9      9     9            8
```

`cell` overrides that choice when we want something specific. It takes
`"pct"`, `"count"`, `"mean"`, or `"diff"`. `"diff"` gives the distance
of each group from `Overall`. It is the version to read when we are
looking for what makes a group different from the others.

``` r

crosstab_banner(podracing_survey,
                rows = satis_return,
                cols = demo_gender,
                cell = "diff")
#> # A tibble: 5 × 6
#>   variable     item          Overall Female  Male `Non-binary`
#>   <chr>        <chr>           <dbl>  <dbl> <dbl>        <dbl>
#> 1 satis_return Likely             27      1     0          -12
#> 2 satis_return Not sure           24      1    -2            9
#> 3 satis_return Unlikely           16     -2     1           10
#> 4 satis_return Very likely        26     -2     0            0
#> 5 satis_return Very unlikely       8      1    -1           -8
```

## Weighting

A banner that is built on a weighted sample has to be weighted in every
cell, and it cannot be corrected afterwards. We set the weights once,
and they apply throughout.

``` r

set_weights(c(variable = "demo_gender",
                         "Male" = 0.49,
                         "Female" = 0.50,
                         "Non-binary" = 0.01))
#> Weighting scheme stored for: demo_gender. It applies once a dataset is in play.

crosstab_banner(podracing_survey,
                rows = satis_return,
                cols = region)
#> # A tibble: 5 × 8
#>   variable    item  Overall  Asia Europe `Latin America` `North America` Oceania
#>   <chr>       <chr>   <dbl> <dbl>  <dbl>           <dbl>           <dbl>   <dbl>
#> 1 satis_retu… Like…      27    23     28              29              27      31
#> 2 satis_retu… Not …      24    26     25              23              24      13
#> 3 satis_retu… Unli…      16    12     15              11              17      25
#> 4 satis_retu… Very…      25    33     25              28              24      21
#> 5 satis_retu… Very…       8     6      7               9               8      10

clear_weights()
```

The weights are worked out once for each dataset and each set of
targets, and they are then reused. The raking therefore does not run
again for every cell.
[`clear_weights_cache()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/clear_weights_cache.md)
empties that store if we need to force a recalculation.

## Letting it choose the variables

When we call the banner with no `rows` or `cols`, it picks them itself.
It takes every column that looks like a question and crosses it with
every variable that looks like a split. That choice decides the entire
table, so in an interactive session the banner shows the choice and
waits for our answer.

    Banner variables chosen automatically: 34 question(s) across 12 grouping variable(s).
      Questions (34): satis_return, demo_gender, ...
      Grouping variables (12): demo_gender, region, ...
      Skipped (11): respondent_id, start_date, nps_com, ...
      Name `rows` / `cols` yourself, or raise `max_levels` (now 20), to change this.
    Continue? [Y/n]

Identifier columns, free text, and any column with more distinct answers
than `max_levels` are left out. When we name the variables ourselves,
that is our own decision, and it is never questioned. The prompt only
appears when someone is there to answer it, so an unattended script
cannot stall on it. `ezrsurvey_options(confirm = FALSE)` removes the
prompt, and `TRUE` forces it.

## Runs long enough to worry about

A full banner of every variable on a wide survey takes minutes. While it
runs, it says where it is. Its estimate of the time that is left is
built from the speed that was measured so far, and it is not a guess.

    Banner table: 34 question(s) across 12 grouping variable(s)
    [7/34] satis_return  (about 2m left)

Progress is reported in an interactive session, and it stays silent in
scripts, vignettes, and `R CMD check`.
`ezrsurvey_options(progress = FALSE)` turns it off everywhere.

For a table that is long enough that losing it would hurt, we ask for a
checkpoint. `checkpoint = TRUE` lets the package manage the file. A path
chooses the location of the file ourselves.

``` r

crosstab_banner(survey, checkpoint = TRUE)
crosstab_banner(survey, checkpoint = "banner.rds")
```

Each question is saved as it finishes. When we run the identical call
again after a crash, it carries on from where it stopped. The managed
file is named after a fingerprint of the run. A call therefore finds its
own interrupted run, and it never sees a run that belongs to different
data or different arguments. A stale file cannot quietly corrupt a
table. A finished run deletes the file that `checkpoint = TRUE` made for
it, and
[`clear_checkpoints()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/clear_checkpoints.md)
clears anything that was left behind by a run that was never repeated. A
path that we chose ourselves is our file. The package leaves it in place
when the run finishes, so we delete it when we no longer need it.

## Getting it out

A banner is usually delivered as a spreadsheet. `long = TRUE` gives the
tidy form, which we can pivot or join, in place of the printed form.

``` r

banner = crosstab_banner(survey, rows = ..., cols = ...)

export_xlsx("Banner" = banner, path = "banner.xlsx")
save_data(banner, "banner.csv")
```

`flextable = TRUE` returns a formatted table that is ready to go on a
slide or into a Word document through
[`report_add_table()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/report_add_table.md).
