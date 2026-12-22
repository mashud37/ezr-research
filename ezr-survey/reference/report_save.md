# Save a report to disk

Writes a deck or document built with
[`report_new()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/report_new.md)
and the `report_*` verbs, and returns the path it used, so a build
pipeline can carry on from it.

## Usage

``` r
report_save(doc, path)
```

## Arguments

- doc:

  A document from
  [`report_new()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/report_new.md).

- path:

  Output file path (`.pptx` or `.docx`). A bare file name is written to
  the working directory, or into the folder set by the `output_dir`
  option.

## Value

Invisibly `path`.

## Details

The format follows the document, not the file name: a deck is written as
PowerPoint and a Word document as Word, so give `path` the matching
`.pptx` or `.docx` extension.

## See also

Other reporting:
[`example_report()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/example_report.md),
[`list_report_templates()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/list_report_templates.md),
[`report_add_plot()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/report_add_plot.md),
[`report_add_slide()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/report_add_slide.md),
[`report_add_table()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/report_add_table.md),
[`report_add_text()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/report_add_text.md),
[`report_deck()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/report_deck.md),
[`report_layouts()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/report_layouts.md),
[`report_new()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/report_new.md),
[`report_section()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/report_section.md),
[`report_slide()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/report_slide.md),
[`report_title_slide()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/report_title_slide.md),
[`scaffold_report()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/scaffold_report.md)

## Examples

``` r
tmp = tempfile(fileext = ".pptx")
report_new("pptx") %>%
  report_add_slide("Hi") %>%
  report_save(tmp)
file.exists(tmp)
#> [1] TRUE
```
