# How to write a survey report with Quarto in R

[`scaffold_report()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/scaffold_report.md)
from the ezrsurvey package writes a survey report as a Quarto file. The
file is already connected to our data, with the analysis in it, ready to
render. We pick the output format and get a `.qmd` file that is set up
for it.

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

Everything on this page writes into a temporary folder.

``` r

report_dir = tempdir()

path = scaffold_report("html",
                       path = file.path(report_dir, "survey-report.qmd"),
                       title = "Q2 Customer Survey",
                       author = "Research team",
                       overwrite = TRUE)

file.exists(path)
#> [1] TRUE
```

Building a deck from R suits a deliverable whose shape we already know.
Some reports are different. We rewrite them between waves, or they have
to go out as a web page this quarter and as a PDF the next. Such a
report needs a document that we can edit, and not a script that produces
one.

## The scaffold

Four formats are supported. `"html"` gives a web page, `"pdf"` gives a
document for print, `"docx"` gives a Word document that can be edited
further, and `"pptx"` gives slides. The formats differ in the YAML
header and the chunk settings, and they do not differ in the analysis.

``` r

scaffold_report("html", path = "report.qmd")
scaffold_report("pdf", path = "report.qmd")
scaffold_report("docx", path = "report.qmd")
scaffold_report("pptx", path = "report.qmd")
```

The file contains a working report and not an empty skeleton. It has the
setup, the reading of the data, a profile of the respondents, the
headline measures, a driver model, a chart or two, and an appendix on
precision. Between them stands placeholder text that says what each
section is for.

``` r

writeLines(head(readLines(path), 25))
```

    #> ---
    #> title: "Q2 Customer Survey"
    #> author: "Research team"
    #> date: today
    #> format:
    #>   html:
    #>     toc: true
    #>     toc-location: left
    #>     theme: cosmo
    #>     embed-resources: true
    #>     fig-format: svg
    #> params:
    #>   data: ""
    #> ---
    #> 
    #> ```{r setup, include=FALSE}
    #> library(ezrsurvey)
    #> knitr::opts_chunk$set(echo = FALSE, warning = FALSE, message = FALSE,
    #>                       fig.width = 9, fig.height = 5, dpi = 150)
    #> 
    #> # Render with your own data:  quarto render <file> -P data:my-survey.csv
    #> # For multi-file exports, replace this with read_folder("data/") %>% ...
    #> d <- if (nzchar(params$data)) {
    #>   readr::read_csv(params$data, show_col_types = FALSE)
    #> } else {

## Rendering it

Rendering needs Quarto itself, which is not an R package.

``` r

quarto::quarto_render("survey-report.qmd")
```

The scaffold takes the data file as a parameter, so the same report runs
against the next wave without being edited.

``` r

quarto::quarto_render("survey-report.qmd",
                      execute_params = list(data = "wave-3.csv"))
```

From the command line, the same parameter is `-P data:wave-3.csv`.

## On your own template

The pptx and docx scaffolds accept a reference document, and through it
the report takes on the look of our organisation.

``` r

scaffold_report("pptx",
                path = "report.qmd",
                title = "Q2 Customer Survey",
                reference_doc = "brand/org-template.pptx")
```

When
[`use_brand()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/use_brand.md)
is already set, the template that it carries is used, and we can leave
the argument out.

> The `reference-doc` of Quarto requires the standard layout names
> (“Title Slide”, “Title and Content” and so on). If the template of our
> organisation renamed its layouts, Quarto will not find them. We then
> build that deck with
> [`report_deck()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/report_deck.md)
> instead, which reads placeholders and not names. See [PowerPoint
> decks](https://mashud37.github.io/ezr-research/ezr-survey/articles/powerpoint-decks.md).

## A finished example to copy

The scaffold is a starting point.
[`example_report()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/example_report.md)
writes a complete worked report on the practice data. It has every chart
type, real text in place of the placeholders, and the matching deck
script beside it.

``` r

example_dir = file.path(report_dir, "ezrsurvey-example")
example_report(example_dir, overwrite = TRUE)
#> Example written to /tmp/RtmpsRjF6u/ezrsurvey-example/ -- start with podracing-report.qmd.

list.files(example_dir)
#> [1] "podracing-deck.R"     "podracing-report.qmd"
```

We can copy that folder into a project and adapt it. It is the fastest
way to see how the pieces fit together in a document, and not just one
call at a time.

## Which route to take

| You want | Use |
|----|----|
| A deck from a list of charts, no shape to control | [`report_deck()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/report_deck.md) |
| A deck with chapters, commentary, and mixed slides | [`report_new()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/report_new.md) and the `report_*` builders |
| A document you will edit and re-render each wave | [`scaffold_report()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/scaffold_report.md) |
| The same analysis as html, pdf, docx, and pptx | [`scaffold_report()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/scaffold_report.md), one per format |
| A worked example to learn from | [`example_report()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/example_report.md) |
