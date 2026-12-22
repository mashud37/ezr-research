# Getting started with ezrsurvey

`ezrsurvey` turns the tasks that analysts of consumer surveys do over
and over again into helpers of a single line. This vignette walks
through a typical analysis of the `podracing_survey` dataset, which
comes with the package. We go from the raw answers to percentages,
models, diagnostics, and a chart that could go on a slide.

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

## The data

`podracing_survey` holds the answers of 1,000 simulated respondents. It
has demographics, a recommendation question that people answer from 0 to
10, ratings of features in words, a check-all-that-apply question about
motivations, questions about brands, and comments in open text.

``` r

podracing_survey[, c("respondent_id", "demo_gender", "demo_age", "nps_value")]
#> # A tibble: 1,000 × 4
#>    respondent_id demo_gender demo_age nps_value
#>    <chr>         <chr>          <int>     <int>
#>  1 R00001        Male              35        10
#>  2 R00002        Male              29         6
#>  3 R00003        Male              16        10
#>  4 R00004        Male              16        10
#>  5 R00005        Male              16         9
#>  6 R00006        Male              36         9
#>  7 R00007        Male              30        10
#>  8 R00008        Female            23         9
#>  9 R00009        Female            23        10
#> 10 R00010        Male              39         9
#> # ℹ 990 more rows
```

## Percentages without `count()`, `mutate()`, and `pivot_wider()`

[`calc_percentage()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/calc_percentage.md)
is the function that we use most. It gives the counts, the percentages,
and the order of the answers in one call.

``` r

calc_percentage(podracing_survey, demo_gender, sort = "desc")
#> # A tibble: 3 × 3
#>   demo_gender     n   pct
#>   <fct>       <int> <dbl>
#> 1 Male          525    55
#> 2 Female        399    42
#> 3 Non-binary     27     3
```

`by` splits the respondents into groups, and `wide = TRUE` turns the
result into a wide cross-tab.

``` r

calc_percentage(podracing_survey, satis_return, by = region, wide = TRUE)
#> # A tibble: 5 × 6
#>   region        Likely `Not sure` Unlikely `Very likely` `Very unlikely`
#>   <chr>          <dbl>      <dbl>    <dbl>         <dbl>           <dbl>
#> 1 Asia              24         25       12            34               5
#> 2 Europe            28         25       16            25               6
#> 3 Latin America     30         21       11            28              10
#> 4 North America     26         24       17            24               8
#> 5 Oceania           31         12       24            24              10
```

A check-all-that-apply question lives in a block of columns, and the
names of these columns start in the same way.
[`calc_percentage_multi()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/calc_percentage_multi.md)
works out each percentage on the respondents who ticked at least one
option, so we do not have to do that ourselves.

``` r

calc_percentage_multi(podracing_survey, "motivations_",
                      id = respondent_id,
                      sort = "desc")
#> # A tibble: 5 × 3
#>   option        n   pct
#>   <fct>     <int> <dbl>
#> 1 speed       772    79
#> 2 drivers     533    54
#> 3 social      437    45
#> 4 tradition   349    36
#> 5 betting     295    30
```

Spreadsheet exports, with Google Forms among them, put every answer that
a respondent ticked into a single cell instead. The same function
recognises that shape and separates the answers, so we do not have to
reshape anything first.

``` r

packed = data.frame(respondent = 1:4,
                    motivations = c("Speed; Drivers",
                                    "Speed",
                                    "",
                                    "Betting; Speed"))

calc_percentage_multi(packed, "motivations",
                      id = respondent,
                      sort = "desc")
#> # A tibble: 3 × 3
#>   option      n   pct
#>   <fct>   <int> <dbl>
#> 1 Speed       3   100
#> 2 Betting     1    33
#> 3 Drivers     1    33
```

Note what the percentages are out of. Three respondents ticked
something, so “Speed” is 3 of 3. Sometimes we need those answers as
columns and not as a table, for example for a crosstab or a filter.
[`split_multi()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/split_multi.md)
then turns them into columns.

``` r

split_multi(packed, motivations)
#> # A tibble: 4 × 5
#>   respondent motivations      motivations_Speed motivations_Betting
#>        <int> <chr>            <chr>             <chr>              
#> 1          1 "Speed; Drivers" "Speed"           ""                 
#> 2          2 "Speed"          "Speed"           ""                 
#> 3          3 ""               ""                ""                 
#> 4          4 "Betting; Speed" "Speed"           "Betting"          
#> # ℹ 1 more variable: motivations_Drivers <chr>
```

## Reusable level orders

We do not have to retype `levels = c(...)` every time. We register an
order once and link it to a variable, and
[`calc_percentage()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/calc_percentage.md)
then applies that order by itself.

``` r

register_order("education",
               levels = c("Primary or less",
                          "Lower secondary",
                          "Upper secondary",
                          "Short-cycle tertiary",
                          "Bachelor or equivalent",
                          "Master or equivalent",
                          "Doctoral or equivalent"),
               vars = "demo_edu")

calc_percentage(podracing_survey, demo_edu)
#> # A tibble: 7 × 3
#>   demo_edu                   n   pct
#>   <ord>                  <int> <dbl>
#> 1 Primary or less           42     4
#> 2 Lower secondary          111    11
#> 3 Upper secondary          295    30
#> 4 Short-cycle tertiary     123    13
#> 5 Bachelor or equivalent   244    25
#> 6 Master or equivalent     122    13
#> 7 Doctoral or equivalent    35     4
```

## Net Promoter Score

[`calc_nps()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/calc_nps.md)
works out the Net Promoter Score from the recommendation question, and
[`plot_nps()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/plot_nps.md)
draws it.

``` r

calc_nps(podracing_survey, nps_value)
#> # A tibble: 1 × 8
#>       n   nps pct_detractors pct_passives pct_promoters detractors passives
#>   <int> <dbl>          <dbl>        <dbl>         <dbl>      <int>    <int>
#> 1  1000     7             25           43            32        252      426
#> # ℹ 1 more variable: promoters <int>
```

``` r

plot_nps(podracing_survey, nps_value)
```

![](ezrsurvey_files/figure-html/unnamed-chunk-10-1.png)

## Importance and performance

[`ipm_model()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/ipm_model.md)
combines how important each feature is with how well people rate it.
Unless we say otherwise, the importance comes from relative weights
against the recommendation score.
[`plot_ipm()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/plot_ipm.md)
draws the two against each other. `method = "forest"` runs a random
forest as a second check. A random forest also sees effects that are not
straight lines, which relative weights cannot see.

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

## Comparing two events

In event surveys we often compare this wave with the last one.
[`compare_values()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/compare_values.md)
works out the differences, and
[`plot_diff()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/plot_diff.md)
draws the chart of the changes.

``` r

changes = c(0.3, -0.1, 0.2, 0, 0.1, 0.3)
previous = transform(model, performance = performance - changes)

compare_values(model, previous) %>%
  plot_diff()
```

![](ezrsurvey_files/figure-html/unnamed-chunk-12-1.png)

## How precise is it?

[`diagnose()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/diagnose.md)
reports the standard error, the relative standard error, and the margin
of error for any column. For a column of numbers it reports them for the
mean. For a column of answers in words it reports them for a share.

``` r

diagnose(podracing_survey, demo_gender, nps_value)
#> # A tibble: 2 × 10
#>   variable    type  unit       n n_eff estimate    se   rse   moe precision     
#>   <chr>       <chr> <chr>  <int> <dbl>    <dbl> <dbl> <dbl> <dbl> <chr>         
#> 1 demo_gender prop  ppt      951   951    55.2   1.61  2.92  3.16 high precision
#> 2 nps_value   mean  points  1000  1000     7.56  0.06  0.74  0.11 high precision
```

[`precision_summary()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/precision_summary.md)
gives us a reading of the whole study in plain language in one call. It
picks the rating variables and the share variables by itself. It writes
the bullet points that we would otherwise write by hand for the appendix
of a report.

``` r

precision_summary(podracing_survey)
#> Survey precision summary
#> - Based on 1,000 total responses (per-question base of 776 to 1,000).
#> - Point ratings carry a sampling margin of about +/-0.40 points (up to +/-0.69) at 95% confidence.
#> - Percentages carry a sampling margin of about +/-3.0 percentage points (worst case +/-3.1 at a 50/50 split).
#> - Overall relative standard error of about 4.2% -- high precision.
```

### Why relative standard error?

A standard error by itself is hard to judge. Whether `±0.05` is good
depends on the scale. The **relative standard error** (RSE) divides the
standard error by the estimate, and this makes precision comparable
between a rating from 1 to 5 and a percentage. National statistical
agencies rate estimates by their RSE to decide whether a number is solid
enough to publish. The [Australian Bureau of
Statistics](https://www.abs.gov.au/statistics/microdata-tablebuilder/tablebuilder/confidentiality-and-relative-standard-error),
for example, treats an RSE of 25% or more as not reliable for most
purposes. It marks estimates between 25% and 50% with an asterisk as
ones to use with caution, and it suppresses anything above 50%.
ezrsurvey keeps that boundary of 25% and adds tighter bands below it. In
consumer survey work the question is usually which of several adequately
precise numbers we should lead with.

| RSE         | Rating                    |
|-------------|---------------------------|
| under 5%    | high precision            |
| under 10%   | precise                   |
| under 15%   | satisfactory              |
| under 25%   | use with caution          |
| 25% or more | likely reliability issues |

For shares, the margin of error is widest at a split of 50/50
(`sqrt(0.5 * 0.5 / n)`). A single worst-case figure in percentage points
at the sample size that we achieved is therefore a ceiling for every
percentage in the study. That is why
[`precision_summary()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/precision_summary.md)
reports it.

## Saving and exporting

Every table and plot can be saved in one line at the end of a pipe, and
the file that we name is written. A path with a folder in it
(`"tables/gender.xlsx"`) creates the folder.
`ezrsurvey_options(output_dir = "outputs")` collects the file names that
have no folder in one folder.

``` r

calc_percentage(podracing_survey, demo_gender) %>%
  save_data("gender.xlsx")

plot_nps(podracing_survey, nps_value) %>%
  save_plot("nps.png")
```

[`export_xlsx()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/export_xlsx.md)
writes several tables into one file, with one tab for each table.

``` r

export_xlsx(gender = calc_percentage(podracing_survey, demo_gender),
            job = calc_percentage(podracing_survey, demo_job),
            path = "summary.xlsx")
```

## Where to next

- Set defaults that last with
  [`ezrsurvey_options()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/ezrsurvey_options.md)
  and a profile
  ([`use_ezrsurvey_profile()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/use_ezrsurvey_profile.md)).
- Build a deck with
  [`report_deck()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/report_deck.md),
  or start a Quarto report with
  [`scaffold_report()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/scaffold_report.md).
- Draft the text around the tables with the companion `ezrintelligence`
  package.
