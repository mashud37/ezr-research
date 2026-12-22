# How to clean country names and convert currencies in survey data in R

Two columns make a study in many countries harder than a study in a
single market. The country question is usually free text, so it comes
back holding every spelling that a person can produce. And if people
answered a question about money in their own currency, we cannot average
the column of amounts at all.
[`recode_region()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/recode_region.md)
from the ezrsurvey package reads the country names as people typed them,
and
[`convert_currency()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/convert_currency.md)
brings the amounts into one currency.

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

recode_region(c("United States",
                "USA",
                "U.S.",
                "Estados Unidos"))
#> [1] "North America" "North America" "North America" "North America"

convert_currency(50000, from = "GBP", to = "USD")
#> [1] 63291.14
```

All four spellings are read as the same country, and each one gives its
region. The 50,000 pounds come back as an amount in dollars.

## The country column people typed

In one real open salary survey of 26,232 people, nine thousand people
wrote “United States”, eight thousand wrote “USA”, two and a half
thousand wrote “US”, and several hundred more wrote “U.S.”, “Usa”, or
“usa”. Matching on the name as it was typed resolved about half of the
column.

[`recode_region()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/recode_region.md)
simplifies the answer before it looks it up. Capital letters,
punctuation, accents, and a leading “the” all stop mattering. Then a
table of the spellings that people actually use is tried.

The table carries the constituent countries of the United Kingdom. A
respondent from the United Kingdom is as likely to write one of them as
the country itself.

``` r

recode_region(c("England",
                "Scotland",
                "Wales",
                "Northern Ireland"))
#> [1] "Europe" "Europe" "Europe" "Europe"
```

It carries the names of countries in their own languages, because a
survey that runs in more than one language collects them.

``` r

recode_region(c("Deutschland",
                "Brasil",
                "Espana",
                "Osterreich"))
#> [1] "Europe"        "South America" "Europe"        "Europe"
```

And it carries the official ISO 3166-1 names in either word order. These
are the names that a questionnaire built on the standard puts in front
of a respondent.

``` r

recode_region(c("Viet Nam",
                "Syrian Arab Republic",
                "Republic of Moldova",
                "Cabo Verde",
                "Eswatini"))
#> [1] "Asia"        "Middle East" "Europe"      "Africa"      "Africa"
```

Accents are removed letter by letter by the package itself, and this is
not left to the operating system. A name with an accent therefore
matches in the same way on Windows, macOS, and Linux.

``` r

recode_region(c("Côte d'Ivoire", "Réunion", "Türkiye"))
#> [1] "Africa" "Africa" "Europe"
```

## Adding the column

[`add_region()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/add_region.md)
does the same thing to a data frame. `subregion = TRUE` adds the finer
grouping beside the region.

``` r

survey = add_region(podracing_survey, demo_country, subregion = TRUE)

calc_percentage(survey, region, sort = "desc")
#> # A tibble: 5 × 3
#>   region            n   pct
#>   <fct>         <int> <dbl>
#> 1 North America   503    50
#> 2 Europe          314    31
#> 3 South America    82     8
#> 4 Asia             59     6
#> 5 Oceania          42     4
```

``` r

calc_percentage(survey, subregion, sort = "desc")
#> # A tibble: 6 × 3
#>   subregion                 n   pct
#>   <fct>                 <int> <dbl>
#> 1 North America           503    50
#> 2 Western Europe          286    29
#> 3 South America            82     8
#> 4 East Asia                59     6
#> 5 Australia New Zealand    42     4
#> 6 Northern Europe          28     3
```

Anything that did not match comes back as `NA`, with a warning that
names the values. What is left at that point are genuine typing
mistakes, and we want to see those.

## Reporting against the standard

A client who brings research from several agencies together wants
countries coded to ISO 3166-1, and not to whatever names one analyst
happened to pick. A column that is already coded in that way needs no
preparation.

``` r

recode_region(c("US",
                "GBR",
                "DE",
                "JPN",
                "AUS"))
#> [1] "North America" "Europe"        "Europe"        "Asia"         
#> [5] "Oceania"
```

Some two-letter codes are also ordinary English words. Such a code is
only read as a country when it was typed in capitals. `"NO"` is
therefore Norway, and `"no"` is somebody who answered a different
question.

``` r

recode_region(c("NO", "no"), quiet = TRUE)
#> [1] "Europe" NA
```

The table that comes with the package carries both kinds of code, so we
can replace a country name by its code on the way out. This is the table
to join to, because country names differ between sources and codes do
not.

``` r

head(country_region)
#> # A tibble: 6 × 5
#>   country      iso2  iso3  region subregion
#>   <chr>        <chr> <chr> <chr>  <chr>    
#> 1 Algeria      DZ    DZA   Africa Africa   
#> 2 Angola       AO    AGO   Africa Africa   
#> 3 Benin        BJ    BEN   Africa Africa   
#> 4 Botswana     BW    BWA   Africa Africa   
#> 5 Burkina Faso BF    BFA   Africa Africa   
#> 6 Burundi      BI    BDI   Africa Africa
```

``` r

codes = country_region %>%
  select(country, iso2, iso3)

survey %>%
  left_join(codes, by = c("demo_country" = "country")) %>%
  count(iso3, region, sort = TRUE) %>%
  head(8)
#> # A tibble: 8 × 3
#>   iso3  region            n
#>   <chr> <chr>         <int>
#> 1 USA   North America   336
#> 2 GBR   Europe          120
#> 3 MEX   North America    93
#> 4 DEU   Europe           89
#> 5 BRA   South America    82
#> 6 FRA   Europe           77
#> 7 CAN   North America    74
#> 8 JPN   Asia             59
```

> The two-letter code of Namibia is `NA`, and it is not a missing value.
> This is worth knowing before we filter that column, and before we read
> a country file with anything other than `na.strings = ""`.

The regions follow the UN M49 sub-regions with two deliberate
departures, because consumer research buys these markets in this way.
The Middle East is a region of its own and is not part of Asia and
Africa. The Americas are split into north and south.

## Money in eleven currencies

[`convert_currency()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/convert_currency.md)
converts a single amount, as at the top of this page. It also converts
several amounts, each from its own currency.

``` r

convert_currency(c(50000, 60000), from = c("EUR", "CAD"), to = "USD")
#> [1] 54347.83 44117.65
```

[`add_currency()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/add_currency.md)
converts a whole column. It takes the currency from a second column, so
each row is converted at its own rate.

``` r

pay = tibble(respondent = 1:5,
             salary = c(52000, 61000, 48000, 75000, 39000),
             currency = c("GBP",
                          "EUR",
                          "USD",
                          "CAD",
                          "AUD"))

add_currency(pay, salary,
             from = currency,
             to = "EUR",
             into = "salary_eur")
#> # A tibble: 5 × 4
#>   respondent salary currency salary_eur
#>        <int>  <dbl> <chr>         <dbl>
#> 1          1  52000 GBP          60557.
#> 2          2  61000 EUR          61000 
#> 3          3  48000 USD          44160 
#> 4          4  75000 CAD          50735.
#> 5          5  39000 AUD          23605.
```

The rates come with the package and are not fetched from the internet,
so a figure that we work out today is the same figure next year. A
published number needs that. It is also why the rates are a dated
snapshot and not live rates.

``` r

head(list_currencies())
#> [1] "USD" "EUR" "GBP" "JPY" "CNY" "CHF"
```

When accuracy matters more to us than getting the same figure again, we
pass our own rates.

``` r

own_rates = c(USD = 1, GBP = 0.79, EUR = 0.92)

convert_currency(50000, from = "GBP", to = "EUR", rates = own_rates)
#> [1] 58227.85
```

A code that the table does not hold is reported and is not guessed at.
Real currency columns contain entries like `"AUD/NZD"` and `"Other"`.
Those rows come back as `NA`, with a warning that names the codes.
