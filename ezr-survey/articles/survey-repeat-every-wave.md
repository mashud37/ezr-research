# How to repeat the same survey report for every wave in R

Many surveys ask the same questions again every year. Each new wave
arrives as another file, and the report has to be made again. We can
write the report once, as a few lines that read every file in a folder.
When the next wave arrives, we put its file into the folder and run the
same lines again.

``` r

install.packages("ezrsurvey")
```

``` r

library(ezrsurvey)

households = read_folder("silc",
                         pattern = "h_EUSILC\\.csv$",
                         all_character = FALSE)

register = read_folder("silc",
                       pattern = "d_EUSILC\\.csv$",
                       all_character = FALSE) %>%
  select(DB010, DB030, DB090)

households = households %>%
  left_join(register,
            by = c("HB010" = "DB010",
                   "HB030" = "DB030")) %>%
  mutate(difficulty = if_else(HS120 <= 2,
                              "With difficulty",
                              "Without difficulty"))

calc_percentage(households, difficulty,
                by = HB010,
                digits = 1,
                weights = "DB090") %>%
  filter(difficulty == "With difficulty")
#> # A tibble: 10 × 5
#>    HB010 difficulty          n   pct  wpct
#>    <dbl> <chr>           <int> <dbl> <dbl>
#>  1  2004 With difficulty   381   8.5   8.6
#>  2  2005 With difficulty   333   6.5   6.4
#>  3  2006 With difficulty   509   8.4   8.6
#>  4  2007 With difficulty   887  13.3  12.9
#>  5  2008 With difficulty   533   9.3   9.2
#>  6  2009 With difficulty   448   7.6   7.7
#>  7  2010 With difficulty   490   7.9   8  
#>  8  2011 With difficulty   458   7.4   7.4
#>  9  2012 With difficulty   905  14.5  14.6
#> 10  2013 With difficulty   850  14.2  14.3
```

Each row is one year. `wpct` is the weighted share of households that
make ends meet with great difficulty or with difficulty.

## The data

The European Union Statistics on Income and Living Conditions (EU-SILC)
ask households in every member state about their income and how they
live. Eurostat, the statistical office of the European Union, publishes
public microdata of this survey for training, and anyone may download
them without registering. There is one file for each country, and it
holds the waves from 2004 to 2013. We download the file for Austria and
unzip it into a folder.

``` r

url = "https://ec.europa.eu/eurostat/documents/203647/16979414/AT_PUF_EUSILC.zip/96eaa4a3-762a-66e2-7a71-7459d329a762?t=1686929857578"

download.file(url, "AT_PUF_EUSILC.zip", mode = "wb")

unzip("AT_PUF_EUSILC.zip", exdir = "silc")
```

``` r

head(list.files("silc"), 8)
#> [1] "AT_2004d_EUSILC.csv" "AT_2004h_EUSILC.csv" "AT_2004p_EUSILC.csv" "AT_2004r_EUSILC.csv"
#> [5] "AT_2005d_EUSILC.csv" "AT_2005h_EUSILC.csv" "AT_2005p_EUSILC.csv" "AT_2005r_EUSILC.csv"
```

Each wave comes as four files. The `h` file holds the answers of each
household, and the `d` file holds the register of the households with
their weights. The files are fully synthetic. Eurostat simulated them
from the real survey, so they have the same columns and similar answers,
but they do not describe real households. We use them to build and test
the report. The same lines run unchanged on the real files, which
researchers can request from Eurostat.

## Reading a whole folder at once

[`read_folder()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/read_folder.md)
reads every file in a folder whose name matches `pattern` and stacks the
files into one table. A column `file` records which file each row came
from. By default,
[`read_folder()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/read_folder.md)
reads every column as text, because survey exports do not always agree
on their columns. These files are clean, so we keep the numbers as
numbers with `all_character = FALSE`.

``` r

count(households, file)
#> # A tibble: 10 × 2
#>    file                    n
#>    <chr>               <int>
#>  1 AT_2004h_EUSILC.csv  4521
#>  2 AT_2005h_EUSILC.csv  5148
#>  3 AT_2006h_EUSILC.csv  6028
#>  4 AT_2007h_EUSILC.csv  6806
#>  5 AT_2008h_EUSILC.csv  5707
#>  6 AT_2009h_EUSILC.csv  5876
#>  7 AT_2010h_EUSILC.csv  6188
#>  8 AT_2011h_EUSILC.csv  6187
#>  9 AT_2012h_EUSILC.csv  6232
#> 10 AT_2013h_EUSILC.csv  5977
```

Ten files give ten waves. The question that we report on is HS120,
“Thinking of your household’s total income, is your household able to
make ends meet?”. The answers run from 1 (“With great difficulty”) to 6
(“Very easily”).

``` r

households = households %>%
  mutate(ends_meet = factor(HS120,
                            levels = 1:6,
                            labels = c("With great difficulty",
                                       "With difficulty",
                                       "With some difficulty",
                                       "Fairly easily",
                                       "Easily",
                                       "Very easily")))

calc_percentage(households %>% filter(HB010 == 2008),
                ends_meet,
                digits = 1,
                weights = "DB090")
#> # A tibble: 6 × 4
#>   ends_meet                 n   pct  wpct
#>   <ord>                 <int> <dbl> <dbl>
#> 1 With great difficulty   268   4.7   4.7
#> 2 With difficulty         265   4.6   4.6
#> 3 With some difficulty   1041  18.2  18.1
#> 4 Fairly easily          1689  29.6  30  
#> 5 Easily                 1402  24.6  24.2
#> 6 Very easily            1042  18.3  18.5
```

## Weighting each wave

The household weight `DB090` sits in the register file, so we join the
two files by year (`HB010` and `DB010`) and by household number (`HB030`
and `DB030`).
[`select()`](https://dplyr.tidyverse.org/reference/select.html) keeps
only these three columns of the register, so that no column is in both
files. `weights = "DB090"` uses the weight column for one call.

In 2008, `wpct` differs from `pct` by less than half a point. In 2012
and 2013, the synthetic weights take only nine different values, so the
weighted and unweighted shares are almost the same in those years.

The weights are scaled to a mean of 1 across all waves together. This
does not change the share within any one year, because the share is a
ratio of weights within that year.

## One table of all the waves

`by = HB010` gives one block of rows for each year. Filtering on
`"With difficulty"` keeps one row for each year, and a chart shows how
the share moves from wave to wave.

``` r

yearly = calc_percentage(households, difficulty,
                         by = HB010,
                         digits = 1,
                         weights = "DB090") %>%
  filter(difficulty == "With difficulty")

ggplot(yearly, aes(x = HB010, y = wpct)) +
  geom_line() +
  geom_point() +
  scale_x_continuous(breaks = 2004:2013) +
  labs(x = NULL,
       y = "Households in difficulty (%)")
```

![plot of chunk
yearly-chart](survey-repeat-every-wave-yearly-chart-1.png)

plot of chunk yearly-chart

## The report as one function

The steps above become a function of the folder. When the file for the
next wave goes into the folder, the same call gives the same table with
one more row.

``` r

ends_meet_report = function(folder) {
  households = read_folder(folder,
                           pattern = "h_EUSILC\\.csv$",
                           all_character = FALSE)
  register = read_folder(folder,
                         pattern = "d_EUSILC\\.csv$",
                         all_character = FALSE) %>%
    select(DB010, DB030, DB090)
  households %>%
    left_join(register,
              by = c("HB010" = "DB010",
                     "HB030" = "DB030")) %>%
    mutate(difficulty = if_else(HS120 <= 2,
                                "With difficulty",
                                "Without difficulty")) %>%
    calc_percentage(difficulty,
                    by = HB010,
                    digits = 1,
                    weights = "DB090") %>%
    filter(difficulty == "With difficulty")
}

ends_meet_report("silc")
#> # A tibble: 10 × 5
#>    HB010 difficulty          n   pct  wpct
#>    <dbl> <chr>           <int> <dbl> <dbl>
#>  1  2004 With difficulty   381   8.5   8.6
#>  2  2005 With difficulty   333   6.5   6.4
#>  3  2006 With difficulty   509   8.4   8.6
#>  4  2007 With difficulty   887  13.3  12.9
#>  5  2008 With difficulty   533   9.3   9.2
#>  6  2009 With difficulty   448   7.6   7.7
#>  7  2010 With difficulty   490   7.9   8  
#>  8  2011 With difficulty   458   7.4   7.4
#>  9  2012 With difficulty   905  14.5  14.6
#> 10  2013 With difficulty   850  14.2  14.3
```

## The same result by hand

For one year, the weighted share is the sum of the weights of the
households in difficulty, divided by the sum of the weights of all
households that answered. The package returns the same number as our
calculation by hand.

``` r

answered_2008 = households %>%
  filter(HB010 == 2008,
         !is.na(HS120))

in_difficulty = answered_2008$HS120 <= 2

round(100 * sum(answered_2008$DB090[in_difficulty]) / sum(answered_2008$DB090),
      1)
#> [1] 9.2

yearly %>%
  filter(HB010 == 2008)
#> # A tibble: 1 × 5
#>   HB010 difficulty          n   pct  wpct
#>   <dbl> <chr>           <int> <dbl> <dbl>
#> 1  2008 With difficulty   533   9.3   9.2
```

## Checking the result

Three things show us that the report read every wave and weighted each
one. First, the table has one row for each of the ten files. Second,
every household found its weight in the register, so no weight is
missing.

``` r

sum(is.na(households$DB090))
#> [1] 0
```

Third, the weighted share for 2008 equals our sum by hand. The data are
synthetic, so the shares are not the official figures for Austria.
Eurostat publishes those figures from the real survey.

## Where to next

- Reading SPSS and Stata files with their labels, and a published figure
  reproduced: [How to analyse European Social Survey data in
  R](https://mashud37.github.io/ezr-research/ezr-survey/articles/survey-european-social-survey.md).
- Percentages by group and in wide form: [How to calculate percentages
  for a survey question in
  R](https://mashud37.github.io/ezr-research/ezr-survey/articles/survey-percentages.md).
- The same steps in Python: [How to repeat the same survey report for
  every wave in
  Python](https://mashud37.github.io/ezr-survey-py/articles/survey-repeat-every-wave.html).

## Source

Eurostat (2023). *EU statistics on income and living conditions
(EU-SILC), public microdata, Austria, 2004 to 2013*. Synthetic data,
downloaded from
<https://ec.europa.eu/eurostat/web/microdata/public-microdata>.
