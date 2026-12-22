# Read an SPSS or Stata file with its labels

Reads one SPSS (`.sav`) or Stata (`.dta`) file, the formats in which
public surveys such as the European Social Survey are published, and
turns its value labels into columns the other helpers can use.

## Usage

``` r
read_labelled(path, factors = NULL, numbers = NULL)
```

## Arguments

- path:

  Path to a `.sav` or `.dta` file.

- factors:

  Columns to read as factors whatever the rule says, with every label as
  a level, numbers-only labels included.

- numbers:

  Columns to keep as their numeric codes whatever the rule says.

## Value

A [tibble](https://tibble.tidyverse.org/reference/tibble.html) with one
column per variable. Each column's question wording, where the file has
one, is kept in its `label` attribute.

## Details

Each labelled column follows one rule:

- Codes the file declares as missing (SPSS user-missing values, Stata's
  `.a` to `.z`) become `NA`, and their labels are dropped.

- A column in which every answer has a worded label becomes a factor
  with its levels in code order, so "Agree strongly" to "Disagree
  strongly" stay in questionnaire order. A label that only repeats its
  number, as the European Social Survey gives the middle points of its 0
  to 10 scales, does not count.

- Any other column keeps its values. This keeps a 0 to 10 scale labelled
  only at its ends numeric, so
  [`calc_summary()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/calc_summary.md)
  can average it.

Codes a file does not declare as missing stay as numbers in a numeric
column, as do worded codes inside one, such as 96 for "Still at college
or university" in the age education ended; recode them before averaging.
Needs the haven package.

## See also

[`set_weights()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/set_weights.md)
for the weight column such files carry.

Other import:
[`parse_filename()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/parse_filename.md),
[`read_folder()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/read_folder.md),
[`select_prefix()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/select_prefix.md),
[`select_suffix()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/select_suffix.md)

## Examples

``` r
path = tempfile(fileext = ".sav")
survey_labelled = tibble::tibble(
  gender = haven::labelled_spss(c(1, 2, 9),
                                c(Male = 1,
                                  Female = 2,
                                  "No answer" = 9),
                                na_values = 9),
  life = haven::labelled(c(0, 7, 10),
                         c("Extremely dissatisfied" = 0,
                           "Extremely satisfied" = 10)))
haven::write_sav(survey_labelled, path)
read_labelled(path)
#> # A tibble: 3 × 2
#>   gender  life
#>   <fct>  <dbl>
#> 1 Male       0
#> 2 Female     7
#> 3 NA        10
read_labelled(path, numbers = gender)
#> # A tibble: 3 × 2
#>   gender  life
#>    <dbl> <dbl>
#> 1      1     0
#> 2      2     7
#> 3     NA    10
```
