# Internal: lower-case file extension without the dot.
file_ext <- function(path) tolower(tools::file_ext(path))

# Tracks whether this session has already been told where bare file names go.
# Saving forty charts in a loop should say it once, not forty times.
.ezrsurvey_output <- new.env(parent = emptyenv())

# Internal: where a file actually gets written. A bare file name is written
# where it is, unless the user has set the `output_dir` option, in which case it
# goes into that folder, created if it is missing. A path that names a directory
# ("./out.pptx", "charts/x.png", anything absolute) is taken exactly as written.
resolve_output_path <- function(path) {
  folder <- ezrsurvey_default("output_dir")
  bare <- identical(dirname(path), ".") && !startsWith(path, "./")
  if (bare && folder != ".") {
    path <- file.path(folder, path)
    announce_output_dir(folder)
  }
  dir <- dirname(path)
  if (nzchar(dir) && dir != "." && !dir.exists(dir)) {
    dir.create(dir, recursive = TRUE)
  }
  path
}

# Internal: say once per session that a bare name was redirected, so nobody goes
# looking in the working directory for a file that is one folder down. Silent
# once said, and silent when the user has turned messages off.
announce_output_dir <- function(folder) {
  if (isTRUE(.ezrsurvey_output$announced)) {
    return(invisible(NULL))
  }
  .ezrsurvey_output$announced <- TRUE
  message("Saving to ", folder, "/. Pass a path that names a folder ",
          "(\"./name.png\", \"charts/name.png\") to choose somewhere else, ",
          "or set ezrsurvey_options(output_dir = \".\").")
  invisible(NULL)
}

#' Quick-save a plot to PNG, SVG, or PDF
#'
#' A thin, pipe-friendly wrapper around [ggplot2::ggsave()] that picks the device
#' from the file extension and uses presentation-friendly defaults (transparent
#' background, generous size). Returns the plot invisibly, so it drops into a
#' pipeline without breaking it.
#'
#' @param plot A ggplot object.
#' @param path Output path; the extension sets the format (`.png`, `.svg`,
#'   `.pdf`, `.jpg`/`.jpeg`, `.tiff`). A bare file name is written to the
#'   working directory, or into the folder set by the `output_dir` option.
#' @param width,height Size in inches. Default `8 x 4.5`.
#' @param dpi Raster resolution for PNG/JPG/TIFF. Default `300`.
#' @param bg Background fill. Default `"transparent"` (matches the ezrsurvey
#'   themes); use `"white"` for a solid background.
#' @param ... Passed to [ggplot2::ggsave()].
#'
#' @return The `plot`, invisibly.
#'
#' @details
#' The device is chosen from the file extension, and the plot is returned
#' invisibly so the call slots into a pipeline without breaking it
#' (`p %>% save_plot("p.png") %>% print()`). Defaults suit slides: a transparent
#' background (matching the ezrsurvey themes) and a generous size; pass
#' `bg = "white"` for a solid background. SVG output needs the suggested
#' `svglite` package.
#'
#' @family save
#' @seealso [save_data()], [save_output()].
#' @examples
#' p = plot_bars(calc_percentage(podracing_survey, demo_gender))
#' tmp = tempfile(fileext = ".png")
#' save_plot(p, tmp)
#' file.exists(tmp)
#' @export
save_plot <- function(plot, path, width = 8, height = 4.5, dpi = 300,
                      bg = "transparent", ...) {
  if (!inherits(plot, "ggplot")) {
    stop("`plot` must be a ggplot object.", call. = FALSE)
  }
  path <- resolve_output_path(path)
  ext <- file_ext(path)
  if (ext == "svg" && !requireNamespace("svglite", quietly = TRUE)) {
    stop("Saving SVG needs the 'svglite' package. ",
         "Install it with install.packages('svglite').", call. = FALSE)
  }
  ggplot2::ggsave(filename = path, plot = plot, width = width,
                  height = height, dpi = dpi, bg = bg, ...)
  invisible(plot)
}

#' Quick-save a table to CSV, TSV, or XLSX
#'
#' A pipe-friendly one-liner for dropping a summary table to disk. The format is
#' taken from the file extension. For `.xlsx`, pass a single data frame for one
#' sheet, or a *named* list of data frames to write one sheet per element.
#' Returns its input invisibly so it can sit mid-pipeline.
#'
#' @param data A data frame / tibble, or (for `.xlsx`) a named list of them.
#' @param path Output path; the extension sets the format (`.csv`, `.tsv`,
#'   `.xlsx`). A bare file name is written to the working directory, or into
#'   the folder set by the `output_dir` option.
#' @param na String to write for missing values. Default `""`.
#' @param ... Passed to the underlying writer ([readr::write_csv()] /
#'   [readr::write_tsv()] / [writexl::write_xlsx()]).
#'
#' @return `data`, invisibly.
#'
#' @details
#' The format follows the file extension: `.csv`/`.tsv` via \pkg{readr}, `.xlsx`
#' via the suggested `writexl` package. For an Excel workbook, pass one data
#' frame for a single sheet, or a *named* list of data frames for one sheet each.
#' Returns its input invisibly so it can sit mid-pipeline. To send several
#' separate calls to their own tabs in one line, see [export_xlsx()].
#'
#' @family save
#' @seealso [save_plot()], [save_output()], [export_xlsx()].
#' @examples
#' tab = calc_percentage(podracing_survey, demo_gender)
#' tmp = tempfile(fileext = ".csv")
#' save_data(tab, tmp)
#' file.exists(tmp)
#' @export
save_data <- function(data, path, na = "", ...) {
  path <- resolve_output_path(path)
  ext <- file_ext(path)
  switch(
    ext,
    csv = readr::write_csv(data, path, na = na, ...),
    tsv = readr::write_tsv(data, path, na = na, ...),
    xlsx = {
      if (!requireNamespace("writexl", quietly = TRUE)) {
        stop("Saving XLSX needs the 'writexl' package. ",
             "Install it with install.packages('writexl').", call. = FALSE)
      }
      writexl::write_xlsx(data, path = path, ...)
    },
    stop("Unsupported data extension '", ext,
         "'. Use .csv, .tsv or .xlsx.", call. = FALSE)
  )
  invisible(data)
}

#' Quick-save any ezrsurvey output (plot or table)
#'
#' Convenience dispatcher: routes ggplots to [save_plot()] and data frames /
#' lists to [save_data()], choosing by the object type. Handy at the end of a
#' pipe when you do not want to think about which saver to call.
#'
#' @param x A ggplot, a data frame, or a (named) list of data frames.
#' @param path Output path; the extension picks the format. A bare file name is
#'   written to the working directory, or into the folder set by the
#'   `output_dir` option.
#' @param ... Passed to [save_plot()] or [save_data()].
#'
#' @return `x`, invisibly.
#' @family save
#' @seealso [save_plot()], [save_data()].
#' @examples
#' tmp_csv = tempfile(fileext = ".csv")
#' calc_percentage(podracing_survey, demo_gender) %>%
#'   save_output(tmp_csv)
#'
#' \donttest{
#' tmp_png = tempfile(fileext = ".png")
#' calc_percentage(podracing_survey, demo_gender) %>%
#'   plot_bars() %>%
#'   save_output(tmp_png)
#' }
#' @export
save_output <- function(x, path, ...) {
  if (inherits(x, "ggplot")) {
    save_plot(x, path, ...)
  } else if (is.data.frame(x) || is.list(x)) {
    save_data(x, path, ...)
  } else {
    stop("Don't know how to save an object of class '",
         paste(class(x), collapse = "/"), "'.", call. = FALSE)
  }
  invisible(x)
}

# Internal: clean a vector of names into valid, unique Excel sheet names
# (<= 31 chars, no [ ] : * ? / \).
sanitize_sheet_names <- function(x) {
  x <- as.character(x)
  for (ch in c("\\", "/", "?", "*", ":", "[", "]")) {
    x <- gsub(ch, "_", x, fixed = TRUE)
  }
  x[is.na(x) | !nzchar(x)] <- "Sheet"
  x <- substr(x, 1, 28)              # leave room for a uniqueness suffix
  make.unique(x, sep = "_")
}

# Internal: a default tab name for a single data frame.
derive_sheet_name <- function(df, i) {
  nm <- NULL
  if ("variable" %in% names(df) && length(unique(df$variable)) == 1L) {
    nm <- as.character(df$variable[[1]])
  } else if (length(names(df)) > 0) {
    nm <- names(df)[[1]]
  }
  if (is.null(nm) || is.na(nm) || !nzchar(nm)) nm <- paste0("Sheet", i)
  nm
}

#' Export several tables to one Excel workbook, a tab each
#'
#' A quick way to drop a handful of summaries into a single `.xlsx`, one per
#' worksheet -- e.g. `export_xlsx(calc_percentage(d, a), calc_percentage(d, b),
#' path = "out.xlsx")`. Tabs are named from the argument names you give, else
#' from each table's question/first column, else `Sheet1`, `Sheet2`, ...
#'
#' @param ... Data frames to write, one per tab. Name them to set tab names
#'   (e.g. `gender = calc_percentage(d, demo_gender)`).
#' @param path Output `.xlsx` path. A bare file name is written to the working
#'   directory, or into the folder set by the `output_dir` option.
#' @param sheet_names Optional character vector of tab names (overrides argument
#'   names).
#'
#' @return Invisibly `path`.
#'
#' @details
#' Each argument becomes one worksheet. Tab names are taken from the argument
#' names you give (`gender = ...`), otherwise from each table's `variable` column
#' or first column, otherwise `Sheet1`, `Sheet2`, ...; they are then cleaned to
#' valid, unique Excel names (<= 31 characters, with `[ ] : * ? / \\` stripped).
#' This is the quick way to drop a set of summaries into one workbook for a
#' colleague. Requires the suggested `writexl` package.
#'
#' @family save
#' @seealso [save_data()] for a single table or a pre-named list.
#' @examples
#' tmp = tempfile(fileext = ".xlsx")
#' export_xlsx(gender = calc_percentage(podracing_survey, demo_gender),
#'             calc_percentage(podracing_survey, demo_job),
#'             path = tmp)
#' file.exists(tmp)
#' @export
export_xlsx <- function(..., path, sheet_names = NULL) {
  if (!requireNamespace("writexl", quietly = TRUE)) {
    stop("Exporting XLSX needs the 'writexl' package. ",
         "Install it with install.packages('writexl').", call. = FALSE)
  }
  path <- resolve_output_path(path)
  items <- list(...)
  if (length(items) == 0L) {
    stop("Provide at least one data frame to export.", call. = FALSE)
  }
  if (!all(vapply(items, is.data.frame, logical(1)))) {
    stop("All `...` arguments must be data frames.", call. = FALSE)
  }

  given <- names(items)
  if (is.null(given)) given <- rep("", length(items))
  nms <- vapply(seq_along(items), function(i) {
    if (!is.null(sheet_names) && length(sheet_names) >= i &&
        nzchar(sheet_names[[i]])) {
      sheet_names[[i]]
    } else if (nzchar(given[[i]])) {
      given[[i]]
    } else {
      derive_sheet_name(items[[i]], i)
    }
  }, character(1))

  writexl::write_xlsx(stats::setNames(items, sanitize_sheet_names(nms)),
                      path = path)
  invisible(path)
}
