# How to make a PowerPoint deck from survey results in R

A survey project ends with the deck, and much of our time goes into
building that deck again by hand for every wave.
[`report_deck()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/report_deck.md)
from the ezrsurvey package writes a PowerPoint deck in one call. We give
it a named list. The names become the titles of the slides, and each
item becomes the content of its slide. Decks also need the officer and
flextable packages.

``` r

install.packages(c("ezrsurvey", "officer", "flextable"))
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

Everything on this page writes into a temporary folder.

``` r

deck_dir = tempdir()
```

``` r

gender_chart = calc_percentage(podracing_survey, demo_gender) %>%
  plot_bars()
nps_table = calc_nps(podracing_survey, nps_value)

report_deck(list("Who follows pod racing?" = gender_chart,
                 "How likely are they to recommend it?" = nps_table),
            path = file.path(deck_dir, "overview.pptx"),
            title = "Pod-Racing Fan Survey")
```

`podracing_survey` is a practice dataset that comes with the package. It
holds the answers of 1,000 simulated fans of a racing series, with one
row for each respondent.

The package offers two routes to a deck. The one call above builds a
deck that needs no particular shape. A builder that works one slide at a
time makes a deck that has a shape. Both routes write a real `.pptx`
file through `officer`, so the result opens in PowerPoint, Keynote, and
Google Slides.

## One call

What happens to an item depends on what it is. A ggplot becomes a chart
that is sized to the content area of the layout. A data frame becomes a
table that is sized to fill the slide. A character vector becomes a list
of bullet points.

## A slide at a time

A deck with chapters, dividers, and commentary is put together step by
step. Each call returns the document, so the whole deck is one pipe.

``` r

drivers = ipm_model(podracing_survey, nps_value, "ratings_")

report_new("pptx") %>%
  report_title_slide("Pod-Racing Fan Survey",
                     subtitle = "1,000 fans | Fieldwork 2026") %>%
  report_section("RECOMMENDATION") %>%
  report_slide("How likely are you to recommend pod racing?",
               plot_nps(podracing_survey, nps_value)) %>%
  report_section("RATINGS") %>%
  report_slide("Which aspects matter most, and which fall short?",
               plot_ipm(drivers)) %>%
  report_add_slide("What we should fix first") %>%
  report_add_text(c("Value and commentary sit lowest and matter most.",
                    "Atmosphere is already strong. Gains there move nothing.")) %>%
  report_save(file.path(deck_dir, "deck.pptx"))
```

[`report_slide()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/report_slide.md)
makes a slide with a title and one thing, and most slides are like that.
[`report_add_slide()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/report_add_slide.md)
opens a slide that we then add to with
[`report_add_plot()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/report_add_plot.md),
[`report_add_table()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/report_add_table.md),
and
[`report_add_text()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/report_add_text.md).
It is for the slides that carry more than one element.

The same calls produce a Word document. Sections then become headings
and not dividers.

``` r

report_new("docx") %>%
  report_section("Pod-Racing Fan Survey") %>%
  report_add_text("Net Promoter Score and the drivers behind it.") %>%
  report_add_table(drivers) %>%
  report_save(file.path(deck_dir, "report.docx"))
```

## Your organisation’s template

We point ezrsurvey at a template once, and everything that follows
matches that template.

``` r

use_brand("brand/org-template.pptx")
```

This call reads the theme of the template. The accent colours become the
palette behind
[`plot_bars()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/plot_bars.md),
[`pal_brand()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/pal_brand.md),
and
[`scale_fill_brand()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/scale_brand.md).
The body typeface becomes the default for
[`theme_ezrsurvey()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/theme_ezrsurvey.md).
The file itself becomes the reference document for
[`report_new()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/report_new.md),
[`report_deck()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/report_deck.md),
and
[`scaffold_report()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/scaffold_report.md).
When we have no template to hand, we set the values directly.

``` r

use_brand(colors = c("#0B5394", "#E69138"), fonts = "Georgia", quiet = TRUE)
pal_brand()
#> [1] "#0B5394" "#E69138"
clear_brand()
```

Both can live in an `.ezrsurvey.yml` profile if we want them for every
project. The palettes that carry a meaning keep that meaning whatever
the brand is. `pal_rating` and `pal_nps` stay red, amber, and green,
because a detractor in the colour of a logo would make the chart lie.

> A brand typeface only reaches the page through a graphics device that
> reads the fonts of the machine.
> [`save_plot()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/save_plot.md)
> uses such a device. The `pdf` device, which is the default in a plain
> `Rscript` run, does not, and
> [`use_brand()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/use_brand.md)
> says so when it sets a font in such a session.

Layouts are chosen by looking at the placeholders of a template and not
at their names, so a template that was written in any language works.
[`report_layouts()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/report_layouts.md)
shows what our template offers.

``` r

report_layouts()
#> # A tibble: 11 × 6
#>    layout                  master       has_title n_body body_width body_height
#>    <chr>                   <chr>        <lgl>      <int>      <dbl>       <dbl>
#>  1 Blank                   Office Theme FALSE          0      NA          NA   
#>  2 Comparison              Office Theme TRUE           4       5.64        0.9 
#>  3 Content with Caption    Office Theme TRUE           2       6.75        5.33
#>  4 Picture with Caption    Office Theme TRUE           1       4.3         4.17
#>  5 Section Header          Office Theme TRUE           1      11.5         1.64
#>  6 Title and Content       Office Theme TRUE           1      11.5         4.76
#>  7 Title and Vertical Text Office Theme TRUE           1      11.5         4.76
#>  8 Title Only              Office Theme TRUE           0      NA          NA   
#>  9 Title Slide             Office Theme TRUE           0      NA          NA   
#> 10 Two Content             Office Theme TRUE           2       5.67        4.76
#> 11 Vertical Title and Text Office Theme TRUE           1       8.46        6.36
```

## Without a template

Without a template, decks use the 16:9 template of the package. It has a
cover that fills the slide, with a large title and a subtitle. It has
section dividers that fill the slide. Its content slides carry a
left-aligned title over a slim rule, with a live slide number in the
corner.

The first call below gives this styled deck. The second call keeps the
palette and leaves out the decoration. The third call drops the slide
numbers.

``` r

report_deck(items, path = "deck.pptx")
report_deck(items, path = "deck.pptx", style = "plain")
report_new("pptx", slide_numbers = FALSE)
```

Bars are drawn at the same thickness whatever the number of answers is.
A chart with three answers and a chart with ten answers therefore sit
well together in a deck, and the bars of the first chart do not turn
into slabs. `bar_width` and `bar_ref_items` in
[`ezrsurvey_options()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/ezrsurvey_options.md)
control this.

## Google Slides

Google Slides imports PowerPoint files, so the route above is also the
route to Google Slides. We build the deck and then use **File \> Import
slides**, or we open the `.pptx` file straight from Drive.

Chart images, text boxes, bullet points, speaker notes, and theme
colours all survive the import. Two things need our attention. Fonts
that are not in the catalogue of Google are replaced by other fonts. If
Slides is the destination, we therefore brand with a font that is in the
catalogue (`use_brand(..., fonts = "Roboto")`). And intricate table
borders become simpler. Charts are saved as PNG files with a transparent
background, so they sit cleanly on any Slides background.
