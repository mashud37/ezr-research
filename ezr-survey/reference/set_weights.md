# Set a survey weighting scheme for the session

Defines how respondents are weighted: either target shares for one or
more categorical variables (a known population split by gender or
region), or the name of a weight column the survey ships, such as the
European Social Survey's `anweight`. Once set, the summary helpers
([`calc_percentage()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/calc_percentage.md),
[`calc_percentage_multi()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/calc_percentage_multi.md),
[`calc_nps()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/calc_nps.md),
[`calc_summary()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/calc_summary.md),
[`crosstab()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/crosstab.md))
weight their results automatically, so the weighted margins match your
targets. Pass `weights = FALSE` to any of them to opt out for a single
call.

## Usage

``` r
set_weights(...)
```

## Arguments

- ...:

  One scheme per variable, or one weight column. Three forms are
  accepted:

  - **vector form** (one argument per variable) carrying a `variable`
    entry and a share per category:
    `c(variable = "demo_gender", Male = 0.49, Female = 0.50, "Non-binary" = 0.01)`;

  - **named form**: `demo_gender = c(Male = 0.49, Female = 0.50)`, where
    the argument name is the column;

  - **column form**: a single unnamed string naming a numeric column of
    weights, `set_weights("anweight")`. The column is scaled to mean 1.
    A column that is missing, not numeric, negative, or zero in every
    row is an error, as is a row without a weight. Shares need not sum
    to 1 – they are normalised per variable (so raw percentages or
    counts work too).

## Value

Invisibly, the parsed scheme (a named list of normalised targets), or
the weight column's name.

## Details

With a single variable the weights are exact post-stratification:
`target_share / sample_share` for each category. With several variables
the weights are found by raking (iterative proportional fitting) so
every variable's weighted margin matches its targets. Weights are
normalised to mean 1 (so the weighted base equals the sample size), and
respondents whose weighting value is blank / a non-answer (see
[`na_blank()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/na_blank.md))
are left unadjusted. A category that appears in the data but is missing
from your targets is an error – give every observed category a share. If
a default dataset is set, this prints the Kish design effect and the
effective sample size so you can see the precision cost.

A weight column is used as shipped, scaled to mean 1, and the design
effect is reported as for raked weights. Setting a column replaces any
raking scheme in the session, and the other way round. Raking on top of
a weight column, and standard errors that allow for strata or clusters,
are not provided; use the survey package for a full design-based
analysis.

## See also

[`clear_weights()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/weights_scheme.md),
[`get_weights()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/weights_scheme.md),
[`weight_vector()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/weight_vector.md),
[`calc_percentage()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/calc_percentage.md).

Other weighting:
[`clear_weights_cache()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/clear_weights_cache.md),
[`get_weights()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/weights_scheme.md),
[`weight_vector()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/weight_vector.md)

## Examples

``` r
set_weights(c(variable = "demo_gender",
                       "Male" = 0.49,
                       "Female" = 0.50,
                       "Non-binary" = 0.01))
#> Weighting scheme stored for: demo_gender. It applies once a dataset is in play.
# The result gains a wpct column.
calc_percentage(podracing_survey, satis_return)
#> # A tibble: 5 × 4
#>   satis_return      n   pct  wpct
#>   <ord>         <int> <dbl> <dbl>
#> 1 Very unlikely    75     8     8
#> 2 Unlikely        162    16    16
#> 3 Not sure        238    24    24
#> 4 Likely          270    27    27
#> 5 Very likely     255    26    25
clear_weights()

# We can also use a weight column that comes with the data.
survey = podracing_survey %>%
  mutate(survey_weight = ifelse(demo_gender == "Female", 1.2, 0.9))
calc_percentage(survey, satis_return, weights = "survey_weight")
#> # A tibble: 5 × 4
#>   satis_return      n   pct  wpct
#>   <ord>         <int> <dbl> <dbl>
#> 1 Very unlikely    75     8     8
#> 2 Unlikely        162    16    16
#> 3 Not sure        238    24    24
#> 4 Likely          270    27    27
#> 5 Very likely     255    26    25
```
