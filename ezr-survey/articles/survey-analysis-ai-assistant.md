# How to analyse survey results in R with an AI assistant

AI assistants write analysis code quickly. Asked to analyse a survey, an
assistant often writes many lines of dplyr, with its own helper
functions and its own way of rounding. The code may run, but a person
then has to read every line to know whether it is right. When we ask the
assistant to use ezrsurvey instead, each step of the analysis is one
call with a name that says what it does. The code becomes short enough
for a person to read, check, and keep.

``` r

install.packages("ezrsurvey")
```

We give the assistant a prompt like this one.

``` text
Analyse the survey in the data frame `podracing_survey` with the R package
ezrsurvey. Its functions are listed at
https://mashud37.github.io/ezr-research/ezr-survey/llms.txt. Use one
ezrsurvey call for each step and write no helper functions of your own.
Give me the regions of the respondents and the Net Promoter Score for each
region.
```

Code like the following is what we want back.

``` r

library(ezrsurvey)

calc_percentage(podracing_survey, region)
#> # A tibble: 5 × 3
#>   region            n   pct
#>   <chr>         <int> <dbl>
#> 1 Asia             59     6
#> 2 Europe          314    31
#> 3 Latin America    82     8
#> 4 North America   503    50
#> 5 Oceania          42     4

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

`podracing_survey` is a practice dataset that comes with the package. It
holds the answers of 1,000 simulated fans of a racing series. Two lines
answer the two questions in the prompt, and a person can read both of
them.

## Telling the assistant about the package

An assistant knows the most common packages, but it may not know
ezrsurvey or its newest functions. The documentation site has a file
called `llms.txt`, a plain list of every help page that assistants can
read. Its address in the prompt lets the assistant look up the functions
and their arguments before it writes any code. When an assistant cannot
open web pages, we can paste the help page of a function into the prompt
instead.

## A prompt that gives readable code

Four things in a prompt make the code that comes back easier to check.

- The prompt names the data and the package, so that the assistant does
  not invent a dataset or reach for another library.
- The prompt asks for one ezrsurvey call for each step, so that each
  line of the code is one step of the analysis.
- The prompt forbids helper functions of the assistant’s own, because
  each new function is new code that a person has to check.
- The prompt asks for the question that we want answered, and not for
  “an analysis”, so that the code stays as short as the question.

## Reading the code that comes back

Each call names the table and the column that it works on.
[`calc_nps()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/calc_nps.md)
counts the people who answered 9 or 10 as promoters and the people who
answered 0 to 6 as detractors. The score is the share of promoters minus
the share of detractors. `by = region` gives one row for each region.
The help page of each function says what it returns, so a person who
reads the code can look up any line that is unclear.

## The same result the long way

Without the package, the assistant has to write the definition of the
score itself. Code like this is what it often writes.

``` r

podracing_survey %>%
  filter(!is.na(nps_value)) %>%
  group_by(region) %>%
  summarise(promoters = mean(nps_value >= 9),
            detractors = mean(nps_value <= 6)) %>%
  mutate(nps = round(100 * (promoters - detractors)))
#> # A tibble: 5 × 4
#>   region        promoters detractors   nps
#>   <chr>             <dbl>      <dbl> <dbl>
#> 1 Asia              0.441      0.186    25
#> 2 Europe            0.303      0.232     7
#> 3 Latin America     0.329      0.207    12
#> 4 North America     0.318      0.280     4
#> 5 Oceania           0.333      0.238    10
```

The numbers are the same. Every line of this version is a place where a
mistake can hide, such as `> 9` in place of `>= 9`, or blank answers
counted as detractors. The definition is also written again in every
project, by every assistant, in a slightly different way. With
ezrsurvey, the definition lives in one place, it is tested, and its help
page says what it does.

## Checking the assistant’s work

We check the code that comes back in the same way as code from a
colleague. First, we read each call and its arguments. Second, we
recompute one number in a different way, as in the section above. Third,
we ask how precise the numbers are.
[`diagnose()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/diagnose.md)
reports the margin of error of a share or a mean. Here it gives the mean
answer from 0 to 10 in each region, with its margin of error. A
difference between two regions that is smaller than these margins may be
due to chance.

``` r

diagnose(podracing_survey, nps_value, by = region)
#> # A tibble: 5 × 11
#>   region        variable  type  unit       n n_eff estimate    se   rse   moe precision     
#>   <chr>         <chr>     <chr> <chr>  <int> <dbl>    <dbl> <dbl> <dbl> <dbl> <chr>         
#> 1 Asia          nps_value mean  points    59    59     7.97  0.23  2.85  0.44 high precision
#> 2 Europe        nps_value mean  points   314   314     7.55  0.1   1.28  0.19 high precision
#> 3 Latin America nps_value mean  points    82    82     7.71  0.18  2.33  0.35 high precision
#> 4 North America nps_value mean  points   503   503     7.49  0.08  1.08  0.16 high precision
#> 5 Oceania       nps_value mean  points    42    42     7.71  0.29  3.7   0.56 high precision
```

## The same steps in Python

ezrsurvey exists in R and in Python with the same functions, arguments,
and results. A colleague who works in Python can run the same analysis
from the same lines, and an assistant can translate the code from one
language to the other without changing what it does.

``` python
import ezrsurvey as ez

survey = ez.podracing_survey

ez.calc_percentage(survey, "region")

ez.calc_nps(survey, "nps_value", by="region")
```

## Where to next

- The Net Promoter Score in detail: [How to calculate the Net Promoter
  Score in
  R](https://mashud37.github.io/ezr-research/ezr-survey/articles/net-promoter-score.md).
- The margin of error: [How to calculate the margin of error for a
  survey percentage in
  R](https://mashud37.github.io/ezr-research/ezr-survey/articles/survey-margin-of-error.md).
- The same steps in Python: [How to analyse survey results in Python
  with an AI
  assistant](https://mashud37.github.io/ezr-survey-py/articles/survey-analysis-ai-assistant.html).
