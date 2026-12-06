# Create a starter ezrsurvey profile

Writes a commented YAML profile (pre-filled with the current defaults)
you can edit to set persistent options. By default it is written to the
per-user config directory
([`tools::R_user_dir()`](https://rdrr.io/r/tools/userdir.html)), which
is where ezrsurvey looks first.

## Usage

``` r
use_ezrsurvey_profile(path = NULL, overwrite = FALSE)
```

## Arguments

- path:

  Destination path. If `NULL` (default), the per-user config file
  `ezrsurvey.yml` is used.

- overwrite:

  Overwrite an existing file. Defaults to `FALSE`.

## Value

Invisibly the path written.

## See also

[`load_ezrsurvey_profile()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/load_ezrsurvey_profile.md),
[`ezrsurvey_options()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/ezrsurvey_options.md).

Other config:
[`apply_order()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/apply_order.md),
[`edit_ezrsurvey_profile()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/edit_ezrsurvey_profile.md),
[`ezrsurvey_options()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/ezrsurvey_options.md),
[`ezrsurvey_profile_paths()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/ezrsurvey_profile_paths.md),
[`get_dataset()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/dataset_default.md),
[`get_order()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/get_order.md),
[`list_orders()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/list_orders.md),
[`load_ezrsurvey_profile()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/load_ezrsurvey_profile.md),
[`order_for()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/order_for.md),
[`register_order()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/register_order.md),
[`register_order_presets()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/register_order_presets.md),
[`remove_order()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/remove_order.md),
[`reset_ezrsurvey_options()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/reset_ezrsurvey_options.md),
[`save_ezrsurvey_profile()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/save_ezrsurvey_profile.md),
[`use_dataset()`](https://mashud37.github.io/ezr-research/ezr-survey/reference/use_dataset.md)

## Examples

``` r
tmp <- tempfile(fileext = ".yml")
use_ezrsurvey_profile(tmp)
#> Wrote ezrsurvey profile template to /tmp/RtmpscbMuN/file1d0612042d80.yml
head(readLines(tmp))
#> [1] "# ezrsurvey profile -- set persistent defaults here."             
#> [2] "# Edit values and uncomment the lines you want to change."        
#> [3] ""                                                                 
#> [4] "# pct_axis_unit: 25       # rounding step for percentage y-axes"  
#> [5] "# pct_axis_max: 100       # fix every percentage y-axis at 100"   
#> [6] "# generation_scheme: pew  # cohort scheme for recode_generation()"
```
