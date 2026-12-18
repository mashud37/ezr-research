#' Read and stack every CSV in a folder
#'
#' Loads all CSV files matching `pattern` in `path`, reading each as character
#' (so survey codes never get silently coerced), tags every row with its source
#' filename, and row-binds the lot into one tibble. Generalises the
#' `list.files() %>% map(read.csv) %>% bind_rows()` opening of a survey script.
#'
#' @param path Directory to read from.
#' @param pattern Regular expression matching the files to load. Defaults to
#'   `"\\.csv$"` (all CSVs).
#' @param id Name of the column in which to record each row's source filename.
#'   Defaults to `"file"`. Set to `NULL` to omit it.
#' @param all_character If `TRUE` (default), every column is read as character.
#'   This keeps ragged survey exports stackable; recode types afterwards with
#'   the `recode_*` helpers. If `FALSE`, types are guessed per file.
#' @param question_row What to do with a second header row of question wording.
#'   `NULL` (default) keeps it and warns when a file looks like it has one;
#'   `TRUE` drops the first row of every file; `FALSE` keeps it silently.
#' @param locale A [readr::locale()] controlling encoding etc. Defaults to a
#'   UTF-8 locale; pass `readr::locale(encoding = "windows-1252")` for legacy
#'   exports.
#' @param ... Further arguments passed to [readr::read_csv()].
#'
#' @return A single [tibble][tibble::tibble] of all files stacked together. If
#'   columns differ across files, missing columns are filled with `NA`.
#'
#' @details
#' Every matching file is read and the results are row-bound, so a folder of
#' monthly or per-event exports becomes one dataset. By default every column is
#' read as text (`all_character = TRUE`); this is deliberate, because survey
#' exports are ragged (a column that is numeric in one file may carry "Prefer
#' not to answer" in another), and stacking text columns never fails. Recode the
#' types you need afterwards with `recode_*()` / [ensure_numeric()]. The `id`
#' column records which file each row came from -- split it into metadata with
#' [parse_filename()]. For legacy encodings pass a `locale`, e.g.
#' `readr::locale(encoding = "windows-1252")`.
#'
#' Survey platforms commonly write the question wording as a second header row,
#' which reads back as respondent number one and quietly skews every count by
#' one. A file whose first row is long, spaced prose in most columns at once
#' and numeric in none is reported as such; `question_row = TRUE` drops that
#' row from every file, and `FALSE` keeps it without comment.
#'
#' @family import
#' @seealso [select_prefix()], [parse_filename()].
#' @examples
#' # We build a tiny folder of CSV files, then read them back.
#' dir = tempfile()
#' dir.create(dir)
#' readr::write_csv(head(podracing_survey, 3), file.path(dir, "a.csv"))
#' readr::write_csv(head(podracing_survey, 2), file.path(dir, "b.csv"))
#' read_folder(dir)[, c("file", "respondent_id")]
#' @export
read_folder <- function(path, pattern = "\\.csv$", id = "file",
                        all_character = TRUE, question_row = NULL,
                        locale = readr::locale(encoding = "UTF-8"), ...) {
  if (!dir.exists(path)) {
    stop("Directory does not exist: ", path, call. = FALSE)
  }
  files <- list.files(path, pattern = pattern, full.names = FALSE)
  if (length(files) == 0L) {
    stop("No files matching '", pattern, "' found in ", path, call. = FALSE)
  }

  col_types <- if (all_character) readr::cols(.default = readr::col_character()) else NULL

  run <- progress_start(length(files),
                        paste0("Reading ", length(files), " file(s) from ", path))
  pieces <- purrr::map(seq_along(files), function(i) {
    f <- files[[i]]
    progress_item(run, i, f)
    inp <- readr::read_csv(
      file.path(path, f),
      col_types = col_types,
      locale = locale,
      show_col_types = FALSE,
      ...
    )
    inp <- drop_question_row(inp, question_row, f)
    if (!is.null(id)) {
      inp[[id]] <- f
    }
    inp
  })
  progress_done(run)

  dplyr::bind_rows(pieces)
}

# Internal: survey platforms often write the question wording as a second
# header row, which reads back as respondent number one. `question_row = TRUE`
# drops it, FALSE keeps it, and NULL (the default) keeps it but says so, since
# guessing wrong either way is worse than a sentence of warning.
drop_question_row <- function(inp, question_row, file) {
  if (isFALSE(question_row)) {
    return(inp)
  }
  if (isTRUE(question_row)) {
    return(if (nrow(inp) > 0L) inp[-1, , drop = FALSE] else inp)
  }
  if (looks_like_question_row(inp)) {
    warning("In ", file, ", the first row reads like question wording rather ",
            "than an answer, which is how survey platforms export a second ",
            "header row. Pass `question_row = TRUE` to drop it, or FALSE to ",
            "keep it and silence this.", call. = FALSE)
  }
  inp
}

# Internal: question wording is long, spaced prose in most columns at once,
# and never a number. One sentence in one column is a real answer, so only a
# row that reads that way across the board is called out.
looks_like_question_row <- function(inp) {
  if (nrow(inp) == 0L || ncol(inp) < 3L) {
    return(FALSE)
  }
  first <- trimws(as.character(unlist(inp[1, ], use.names = FALSE)))
  filled <- first[!is.na(first) & nzchar(first)]
  if (length(filled) < 3L) {
    return(FALSE)
  }
  numeric_looking <- !is.na(suppressWarnings(as.numeric(filled)))
  if (any(numeric_looking)) {
    return(FALSE)
  }
  wordy <- nchar(filled) > 20L & grepl(" ", filled, fixed = TRUE)
  mean(wordy) >= 0.5
}

#' Read an SPSS or Stata file with its labels
#'
#' Reads one SPSS (`.sav`) or Stata (`.dta`) file, the formats in which public
#' surveys such as the European Social Survey are published, and turns its
#' value labels into columns the other helpers can use.
#'
#' @param path Path to a `.sav` or `.dta` file.
#' @param factors Columns to read as factors whatever the rule says, with every
#'   label as a level, numbers-only labels included.
#' @param numbers Columns to keep as their numeric codes whatever the rule says.
#'
#' @return A [tibble][tibble::tibble] with one column per variable. Each
#'   column's question wording, where the file has one, is kept in its `label`
#'   attribute.
#'
#' @details
#' Each labelled column follows one rule:
#' * Codes the file declares as missing (SPSS user-missing values, Stata's `.a`
#'   to `.z`) become `NA`, and their labels are dropped.
#' * A column in which every answer has a worded label becomes a factor with
#'   its levels in code order, so "Agree strongly" to "Disagree strongly" stay
#'   in questionnaire order. A label that only repeats its number, as the
#'   European Social Survey gives the middle points of its 0 to 10 scales, does
#'   not count.
#' * Any other column keeps its values. This keeps a 0 to 10 scale labelled only
#'   at its ends numeric, so [calc_summary()] can average it.
#'
#' Codes a file does not declare as missing stay as numbers in a numeric column,
#' as do worded codes inside one, such as 96 for "Still at college or
#' university" in the age education ended; recode them before averaging. Needs
#' the haven package.
#'
#' @family import
#' @seealso [set_weights()] for the weight column such files carry.
#' @examplesIf requireNamespace("haven", quietly = TRUE)
#' path = tempfile(fileext = ".sav")
#' survey_labelled = tibble::tibble(
#'   gender = haven::labelled_spss(c(1, 2, 9),
#'                                 c(Male = 1,
#'                                   Female = 2,
#'                                   "No answer" = 9),
#'                                 na_values = 9),
#'   life = haven::labelled(c(0, 7, 10),
#'                          c("Extremely dissatisfied" = 0,
#'                            "Extremely satisfied" = 10)))
#' haven::write_sav(survey_labelled, path)
#' read_labelled(path)
#' read_labelled(path, numbers = gender)
#' @export
read_labelled <- function(path, factors = NULL, numbers = NULL) {
  if (!requireNamespace("haven", quietly = TRUE)) {
    stop("read_labelled() needs the 'haven' package. ",
         "Install it with install.packages('haven').", call. = FALSE)
  }
  if (!file.exists(path)) {
    stop("File does not exist: ", path, call. = FALSE)
  }
  extension <- tolower(tools::file_ext(path))
  readers <- list(
    sav = function(file) haven::read_sav(file, user_na = TRUE),
    dta = haven::read_dta
  )
  if (!extension %in% names(readers)) {
    stop("read_labelled() reads SPSS (.sav) and Stata (.dta) files, not '",
         basename(path), "'.", call. = FALSE)
  }
  data <- readers[[extension]](path)
  factor_columns <- names(dplyr::select(data, {{ factors }}))
  number_columns <- names(dplyr::select(data, {{ numbers }}))
  both <- intersect(factor_columns, number_columns)
  if (length(both) > 0L) {
    stop("These columns are named in both `factors` and `numbers`: ",
         paste(both, collapse = ", "), ".", call. = FALSE)
  }
  for (column in names(data)) {
    read_as <- "rule"
    if (column %in% factor_columns) read_as <- "factor"
    if (column %in% number_columns) read_as <- "number"
    data[[column]] <- label_column(data[[column]], read_as)
  }
  data
}

# Internal: declared missing codes become NA; a column whose every answer has
# a worded label becomes a factor in code order; any other column keeps its
# values. A label that only repeats its code ("1" for 1) is not worded.
# `read_as` overrules the rule: "factor" makes every code a level, labelled or
# not, and "number" keeps the codes.
label_column <- function(x, read_as = "rule") {
  labels <- attr(x, "labels", exact = TRUE)
  if (!haven::is.labelled(x) && read_as != "factor") {
    return(x)
  }
  codes <- unname(labels)
  missing_code <- is.na(codes) | codes %in% attr(x, "na_values", exact = TRUE)
  na_range <- attr(x, "na_range", exact = TRUE)
  if (!is.null(na_range)) {
    missing_code <- missing_code | (codes >= na_range[1] & codes <= na_range[2])
  }
  answer_labels <- sort(labels[!missing_code])
  worded <- answer_labels[names(answer_labels) != as.character(answer_labels)]
  values <- as.vector(haven::zap_labels(haven::zap_missing(x)))
  answers <- unique(values[!is.na(values)])
  as_factor <- read_as == "factor" ||
    (read_as == "rule" && !is.null(labels) && all(answers %in% worded))
  result <- values
  if (as_factor) {
    level_labels <- if (read_as == "factor") answer_labels else worded
    levels <- sort(unique(c(unname(level_labels), answers)))
    level_text <- as.character(levels)
    labelled_at <- match(levels, level_labels)
    level_text[!is.na(labelled_at)] <- names(level_labels)[labelled_at[!is.na(labelled_at)]]
    result <- factor(values, levels = levels, labels = level_text)
  }
  attr(result, "label") <- attr(x, "label", exact = TRUE)
  result
}

#' Select identifier and prefixed columns
#'
#' Keeps a handful of id columns plus every column sharing a prefix -- the
#' `select(id, starts_with("demo_"))` idiom -- in one tidy call.
#'
#' @param data A data frame. If omitted, the session default ([use_dataset()])
#'   is used.
#' @param prefix One or more column-name prefixes to keep (e.g. `"demo_"`, or
#'   `c("demo_", "ratings_")`).
#' @param keep Optional character vector of additional column names to retain in
#'   front of the prefixed block (e.g. an id column).
#'
#' @return A data frame with `keep` columns followed by all prefix-matching
#'   columns.
#'
#' @details
#' Survey questionnaires are usually organised by prefix (`demo_`, `ratings_`,
#' `partner_`, ...), so this is a quick way to grab one block plus a couple of id
#' columns without naming every variable. Order is `keep` first, then the
#' prefix-matching columns in their original order.
#'
#' @family import
#' @seealso [read_folder()], [calc_percentage_multi()].
#' @examples
#' select_prefix(podracing_survey, "demo_", keep = "respondent_id")
#' select_prefix(podracing_survey, c("ratings_", "partner_"))
#' @export
select_prefix <- function(data = NULL, prefix, keep = NULL) {
  data <- resolve_data(data)
  dplyr::select(
    data,
    dplyr::all_of(keep %||% character(0)),
    dplyr::starts_with(prefix)
  )
}

#' Select identifier and suffixed columns
#'
#' The mirror of [select_prefix()]: keeps a handful of id columns plus every
#' column sharing a suffix -- the `select(id, ends_with("_com"))` idiom -- in
#' one tidy call.
#'
#' @param data A data frame. If omitted, the session default ([use_dataset()])
#'   is used.
#' @param suffix One or more column-name suffixes to keep (e.g. `"_com"`, or
#'   `c("_com", "_score")`).
#' @param keep Optional character vector of additional column names to retain in
#'   front of the suffixed block (e.g. an id column).
#'
#' @return A data frame with `keep` columns followed by all suffix-matching
#'   columns.
#'
#' @details
#' Some questionnaire blocks are marked by a trailing tag rather than a leading
#' one (`_com` open-text follow-ups, `_score` derived columns), so this grabs
#' one such block plus a couple of id columns without naming every variable.
#' Order is `keep` first, then the suffix-matching columns in their original
#' order.
#'
#' @family import
#' @seealso [select_prefix()], [read_folder()].
#' @examples
#' select_suffix(podracing_survey, "_com", keep = "respondent_id")
#' @export
select_suffix <- function(data = NULL, suffix, keep = NULL) {
  data <- resolve_data(data)
  dplyr::select(
    data,
    dplyr::all_of(keep %||% character(0)),
    dplyr::ends_with(suffix)
  )
}

#' Split a filename column into metadata columns
#'
#' Survey exports often encode metadata in the filename (e.g.
#' `"podracing_wave1_NA_2026.csv"`). This splits a filename column on a
#' separator into named metadata columns, dropping the file extension first.
#' Replaces the brittle `str_split(file, "_")[[1]][n]` indexing this saves you.
#'
#' @param data A data frame.
#' @param col Name of the column holding the filename (string or unquoted).
#'   Defaults to `"file"`.
#' @param into Character vector of new column names, one per field you expect
#'   after splitting.
#' @param sep Separator to split on (a fixed string, not a regex). Defaults to
#'   `"_"`.
#' @param drop_ext If `TRUE` (default), strip a trailing file extension before
#'   splitting.
#' @param remove If `TRUE`, drop the original filename column. Defaults to
#'   `FALSE` so you keep the source reference.
#'
#' @return The data frame with the new metadata columns added.
#'
#' @details
#' Pairs naturally with [read_folder()], whose `file` column carries the source
#' filename: split it once and you have event, wave, locale, year, etc. as real
#' columns to group by. The file extension is stripped first (`drop_ext`), the
#' split is on a fixed string (not a regex), and rows with fewer fields than
#' `into` are padded with `NA` so a stray filename never derails the parse.
#'
#' @family import
#' @seealso [read_folder()].
#' @examples
#' df = tibble::tibble(file = c("podracing_wave1_NA_2026.csv"))
#' parse_filename(df, into = c("survey",
#'                             "wave",
#'                             "locale",
#'                             "year"))
#' @export
parse_filename <- function(data = NULL, col = "file",
                           into, sep = "_", drop_ext = TRUE, remove = FALSE) {
  data <- resolve_data(data)
  col_name <- rlang::as_name(rlang::ensym(col))
  if (!col_name %in% names(data)) {
    stop("Column '", col_name, "' not found in `data`.", call. = FALSE)
  }

  work <- data
  src <- as.character(work[[col_name]])
  if (drop_ext) {
    src <- stringr::str_remove(src, "\\.[A-Za-z0-9]+$")
  }

  parts <- stringr::str_split(src, stringr::fixed(sep))
  mat <- do.call(rbind, lapply(parts, function(p) {
    length(p) <- length(into) # pad/truncate to expected width
    p
  }))
  meta <- tibble::as_tibble(stats::setNames(as.data.frame(mat,
    stringsAsFactors = FALSE), into))

  out <- dplyr::bind_cols(work, meta)
  if (remove) {
    out <- dplyr::select(out, -dplyr::all_of(col_name))
  }
  out
}

# Null-coalescing helper (kept local to avoid a hard rlang re-export).
`%||%` <- function(x, y) if (is.null(x)) y else x
