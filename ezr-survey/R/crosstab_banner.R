# Internal: weighted p-th quantile (lower weighted percentile), matching the
# convention of wtd_median() in weights.R.
wtd_quantile <- function(x, w, p) {
  ok <- !is.na(x)
  x <- x[ok]; w <- w[ok]
  if (length(x) == 0L) return(NA_real_)
  o <- order(x); x <- x[o]; w <- w[o]
  cw <- cumsum(w) / sum(w)
  x[which(cw >= p)[1]]
}

# Internal: the requested summary statistics of a numeric vector, returned as a
# named numeric vector in `which` order. Weighted when `w` is supplied. `stats`
# here is the namespace; `which` is the caller's chosen statistic names.
banner_numeric_stats <- function(x, w, which, digits) {
  x <- ensure_numeric(x, quiet = TRUE)
  weighted <- !is.null(w)
  one <- function(s) {
    switch(
      s,
      mean = if (weighted) stats::weighted.mean(x, w, na.rm = TRUE)
             else mean(x, na.rm = TRUE),
      median = if (weighted) wtd_median(x, w) else stats::median(x, na.rm = TRUE),
      sd = if (weighted) wtd_sd(x, w) else stats::sd(x, na.rm = TRUE),
      p25 = if (weighted) wtd_quantile(x, w, 0.25)
            else stats::quantile(x, 0.25, na.rm = TRUE, names = FALSE),
      p75 = if (weighted) wtd_quantile(x, w, 0.75)
            else stats::quantile(x, 0.75, na.rm = TRUE, names = FALSE),
      stop("Unknown stat '", s, "'. Use any of ",
           "mean, median, sd, p25, p75.", call. = FALSE)
    )
  }
  stats::setNames(round(vapply(which, one, numeric(1)), digits), which)
}

# Internal: is this stub variable to be summarised as a numeric block?
banner_is_numeric <- function(data, v, cell) {
  if (cell == "mean") {
    if (!is.numeric(data[[v]])) {
      stop("cell = \"mean\" needs a numeric column, but '", v,
           "' is not numeric.", call. = FALSE)
    }
    return(TRUE)
  }
  if (cell %in% c("pct", "count")) return(FALSE)
  is.numeric(data[[v]])
}

# Internal: one categorical stub block in long form. Column percentages come
# straight from crosstab(cell = "col_pct"), so each banner column (and the
# Overall column, built against a constant group) sums to ~100 within the block.
# Empty (item x banner level) combinations that crosstab omits are filled with 0,
# so a percentage / count block is complete and its columns sum cleanly.
banner_block_cat <- function(data, d_all, v, col_vars, cell, na_rm, drop,
                             weights, digits, group_levels) {
  cmode <- if (cell == "count") "count" else "col_pct"
  groups <- c(".overall", col_vars)
  blocks <- list()
  item_levels <- NULL
  for (g in groups) {
    if (g != ".overall" && g == v) next
    gg <- if (g == ".overall") ".all" else g
    ct <- crosstab_long(d_all, v, gg, cmode, NULL, mean, digits, na_rm, drop,
                        weights)
    if (is.null(item_levels)) {
      item_levels <- if (is.factor(ct$.x)) levels(ct$.x) else
        unique(as.character(ct$.x))
    }
    lv <- if (g == ".overall") "Overall" else group_levels[[g]]
    grid <- tidyr::expand_grid(item = item_levels, group_item = lv)
    seen <- tibble::tibble(item = as.character(ct$.x),
                           group_item = if (g == ".overall") "Overall" else
                             as.character(ct$.y),
                           value = ct$.value)
    filled <- dplyr::left_join(grid, seen, by = c("item", "group_item"))
    filled$value[is.na(filled$value)] <- 0
    filled$variable <- v
    filled$group <- g
    blocks[[length(blocks) + 1L]] <- filled[c("variable", "item", "group",
                                               "group_item", "value")]
  }
  out <- dplyr::bind_rows(blocks)
  attr(out, "item_levels") <- item_levels
  out
}

# Internal: one numeric stub block in long form -- a mean/median/sd/p25/p75
# section computed for the whole sample (Overall) and within each banner column.
banner_block_num <- function(data, v, col_vars, which, na_rm, weights,
                             group_levels, digits) {
  w_all <- resolve_weights(data, weights)
  x <- data[[v]]
  ov <- banner_numeric_stats(x, w_all, which, digits)
  blocks <- list(tibble::tibble(
    variable = v, item = names(ov), group = ".overall",
    group_item = "Overall", value = as.numeric(ov)
  ))
  for (g in col_vars) {
    if (g == v) next
    gv <- as.character(na_blank(data[[g]]))
    for (gi in group_levels[[g]]) {
      idx <- which(gv == gi)
      wi <- if (is.null(w_all)) NULL else w_all[idx]
      s <- banner_numeric_stats(x[idx], wi, which, digits)
      blocks[[length(blocks) + 1L]] <- tibble::tibble(
        variable = v, item = names(s), group = g,
        group_item = gi, value = as.numeric(s)
      )
    }
  }
  out <- dplyr::bind_rows(blocks)
  attr(out, "item_levels") <- which
  out
}

# Internal: one multi-select (check-all-that-apply) stub block in long form. Each
# option is a row; the value is the share of respondents who selected it, based
# on the question-level sample size (respondents who picked any option) computed
# per banner column by calc_percentage_multi(). Percentages can sum past 100.
# Multi-select tabulation is unweighted here, as the help page says.
# The block is tabulated from a frame of its own member columns, with the banner
# column copied in under a private name, so a banner column that is itself one
# of the members (the same column in rows and cols) is not reshaped away, and no
# unrelated column sharing the prefix is pulled in.
banner_block_multi <- function(data, prefix, members, col_vars, cell, na_rm,
                               drop, weights, digits, group_levels) {
  count_mode <- cell == "count"
  label <- multiselect_label(prefix)
  val_of <- function(tb) if (count_mode) tb$n else tb$pct
  block <- tibble::as_tibble(data[members])
  ov <- calc_percentage_multi(block, prefix, drop = drop, digits = digits,
                              weights = FALSE)
  item_levels <- as.character(ov$option)
  blocks <- list(tibble::tibble(
    variable = label, item = item_levels, group = ".overall",
    group_item = "Overall", value = val_of(ov)
  ))
  for (g in col_vars) {
    by_frame <- block
    by_frame$.banner_by <- as.character(na_blank(data[[g]]))
    tb <- calc_percentage_multi(by_frame, prefix, by = ".banner_by",
                                drop = drop, digits = digits, weights = FALSE)
    grid <- tidyr::expand_grid(item = item_levels,
                               group_item = group_levels[[g]])
    seen <- tibble::tibble(item = as.character(tb$option),
                           group_item = tb$.banner_by,
                           value = val_of(tb))
    filled <- dplyr::left_join(grid, seen, by = c("item", "group_item"))
    filled$value[is.na(filled$value)] <- 0
    filled$variable <- label
    filled$group <- g
    blocks[[length(blocks) + 1L]] <- filled[c("variable", "item", "group",
                                               "group_item", "value")]
  }
  out <- dplyr::bind_rows(blocks)
  attr(out, "item_levels") <- item_levels
  out
}

# Internal: assemble the long banner into the wide master table, honouring the
# display order of rows (stub blocks) and columns (Overall then each banner
# variable's items). Column names are made unique for the tibble; the true
# (group, label) identity of every column is stored in the "banner_spanners"
# attribute so a two-row header can be rendered.
banner_assemble_wide <- function(long, row_keys, col_vars, group_levels,
                                 group_label, total) {
  specs <- list()
  if (total) {
    specs[[1L]] <- list(group = "Overall", label = "Overall",
                        values = long[long$group == ".overall",
                                      c("variable", "item", "value")])
  }
  for (g in col_vars) {
    for (gi in group_levels[[g]]) {
      sub <- long[long$group == g & long$group_item == gi,
                  c("variable", "item", "value")]
      specs[[length(specs) + 1L]] <- list(group = group_label[[g]], label = gi,
                                          values = sub)
    }
  }

  labels <- vapply(specs, function(s) s$label, character(1))
  col_names <- make.unique(labels, sep = " ")

  wide <- row_keys
  for (i in seq_along(specs)) {
    m <- dplyr::left_join(row_keys, specs[[i]]$values, by = c("variable", "item"))
    wide[[col_names[[i]]]] <- m$value
  }

  spanners <- tibble::tibble(
    col = col_names,
    group = vapply(specs, function(s) s$group, character(1)),
    label = labels
  )
  attr(wide, "banner_spanners") <- spanners
  wide
}

# Internal: render a banner tibble as a flextable with a two-row header (banner
# variable names spanning their items). Reads the "banner_spanners" attribute.
banner_flextable <- function(x) {
  require_flextable()
  sp <- attr(x, "banner_spanners")
  keys <- names(x)
  top <- stats::setNames(rep("", length(keys)), keys)
  bot <- stats::setNames(keys, keys)
  top[["variable"]] <- "Variable"; bot[["variable"]] <- "Variable"
  top[["item"]] <- "Item"; bot[["item"]] <- "Item"
  for (i in seq_len(nrow(sp))) {
    k <- sp$col[[i]]
    if (sp$group[[i]] == "Overall") {
      top[[k]] <- "Overall"; bot[[k]] <- "Overall"
    } else {
      top[[k]] <- sp$group[[i]]; bot[[k]] <- sp$label[[i]]
    }
  }
  mapping <- data.frame(col_keys = keys, h1 = unname(top[keys]),
                        h2 = unname(bot[keys]), stringsAsFactors = FALSE)
  ft <- flextable::flextable(x)
  ft <- flextable::set_header_df(ft, mapping = mapping, key = "col_keys")
  ft <- flextable::merge_h(ft, i = 1, part = "header")
  ft <- flextable::merge_v(ft, part = "header")
  ft <- flextable::theme_booktabs(ft)
  flextable::autofit(ft)
}

# Internal: pick the default rows / cols when the caller supplies only a data
# frame. Multi-select blocks are recognised first and become stub questions.
# Among the remaining columns, a categorical variable is banner-eligible (a stub
# or a grouping variable) when it has between 2 and `max_levels` distinct answers;
# numeric scales are always eligible as stub rows (a statistics block) but only a
# banner group when they too fit the cap. Binary-encoded columns (one option
# label or blank), whether in a multi-select block or on their own, are banner
# groups too: each gives one column of the respondents who ticked it. A lone one
# is never a stub, where every cell would read 100. Identifier and free-text /
# high-cardinality columns fall out of every set and are reported as skipped.
banner_auto_select <- function(data, max_levels) {
  multi <- detect_multiselect(data)
  consumed <- unlist(multi, use.names = FALSE)
  singles <- setdiff(names(data), consumed)
  kinds <- lapply(singles, function(nm) c(list(name = nm), col_kind(data[[nm]])))
  small_cat <- function(k) k$kind == "categorical" && k$nd <= max_levels
  small_num <- function(k) k$kind == "numeric" && k$nd <= max_levels
  nm_of <- function(keep) vapply(Filter(keep, kinds),
                                 function(k) k$name, character(1))
  ticked <- vapply(singles, function(nm) is_indicator(data[[nm]]), logical(1))
  lone <- singles[ticked]
  grouping <- c(nm_of(function(k) small_cat(k) || small_num(k)), consumed, lone)
  cols <- intersect(names(data), grouping)
  rows <- nm_of(function(k) k$kind == "numeric" || small_cat(k))
  used <- union(consumed, union(cols, rows))
  list(rows = rows, cols = cols, multi = multi,
       skipped = setdiff(names(data), used))
}

# ---- checkpointing -------------------------------------------------------

# Internal: what a saved run has to match before any of it can be reused. The
# data itself is in here, so a checkpoint taken from different answers is never
# mistaken for this one.
banner_fingerprint <- function(data, labels, col_vars, cell, stats, total,
                               na_rm, drop, digits) {
  rlang::hash(list(data, labels, col_vars, cell, stats, total, na_rm, drop,
                   digits, "banner-v1"))
}

# Internal: turn what the user asked for into a file path, or NULL for no
# checkpointing. `TRUE` names the file after the fingerprint, so an identical
# call finds its own interrupted run without the user tracking a path.
banner_checkpoint_path <- function(checkpoint, fingerprint) {
  if (is.null(checkpoint) || isFALSE(checkpoint)) {
    return(NULL)
  }
  if (isTRUE(checkpoint)) {
    dir <- tools::R_user_dir("ezrsurvey", "cache")
    return(file.path(dir, paste0("banner-", substr(fingerprint, 1, 16), ".rds")))
  }
  if (is.character(checkpoint) && length(checkpoint) == 1 && !is.na(checkpoint)) {
    return(checkpoint)
  }
  stop("`checkpoint` must be TRUE, FALSE, or a single file path, not ",
       class(checkpoint)[1], ".", call. = FALSE)
}

# Internal: pick up an interrupted run, or start a fresh one. A checkpoint from
# a different dataset or a different set of arguments is discarded rather than
# blended into this run's results.
banner_checkpoint_load <- function(path, fingerprint) {
  empty <- list(blocks = list(), row_keys = list(), finished = character(0))
  if (is.null(path) || !file.exists(path)) {
    return(empty)
  }
  saved <- tryCatch(readRDS(path), error = function(e) NULL)
  if (is.null(saved) || !identical(saved$fingerprint, fingerprint)) {
    progress_note("Checkpoint at ", path, " belongs to a different run; ",
                  "starting over.")
    return(empty)
  }
  list(blocks = saved$blocks, row_keys = saved$row_keys,
       finished = saved$finished)
}

# Internal: record what is done so far. Written to a neighbouring temporary file
# and renamed, so an interruption mid-write cannot leave a half-written
# checkpoint behind.
banner_checkpoint_save <- function(path, fingerprint, finished, blocks,
                                   row_keys) {
  if (is.null(path)) {
    return(invisible(FALSE))
  }
  dir <- dirname(path)
  if (!dir.exists(dir)) {
    dir.create(dir, recursive = TRUE, showWarnings = FALSE)
  }
  part <- paste0(path, ".part")
  saveRDS(list(fingerprint = fingerprint, finished = finished,
               blocks = blocks, row_keys = row_keys), part)
  file.rename(part, path)
  invisible(TRUE)
}

# Internal: a finished run has no interruption left to resume from, so its
# checkpoint is deleted rather than left behind. Only a file the package named
# for itself is removed; a path the caller chose is theirs to keep.
banner_checkpoint_clear <- function(ours, path) {
  if (ours && !is.null(path) && file.exists(path)) {
    unlink(path)
  }
  invisible(NULL)
}

#' Delete saved cross-tab checkpoints
#'
#' Removes the checkpoint files that `crosstab_banner(checkpoint = TRUE)` keeps
#' under [tools::R_user_dir()]. A finished run clears its own checkpoint, so
#' anything left is from a run that was interrupted and never repeated; this
#' empties the folder in one call.
#'
#' @return Invisibly the number of files removed.
#'
#' @details
#' Only checkpoints the package named for itself are stored there. A checkpoint
#' you pointed somewhere yourself (`checkpoint = "my-run.rds"`) is your file and
#' is never touched, by this function or by a completed run.
#'
#' @family summaries
#' @seealso [crosstab_banner()], [clear_weights_cache()].
#' @examples
#' withr::with_envvar(c(R_USER_CACHE_DIR = tempdir()), clear_checkpoints())
#' @export
clear_checkpoints <- function() {
  dir <- tools::R_user_dir("ezrsurvey", "cache")
  files <- list.files(dir, pattern = "^banner-.*[.]rds$", full.names = TRUE)
  unlink(files)
  message("Removed ", length(files), " checkpoint file(s).")
  invisible(length(files))
}

#' Build a master banner (cross-tab) table
#'
#' Produces the market-research "banner" table: one master table with a stack of
#' question variables down the side (`rows`) and one or more grouping variables
#' across the top (`cols`), plus an **Overall** column for the whole sample.
#' Categorical questions become column-percentage blocks (each banner column sums
#' to ~100 within the block); numeric questions become a mean / median / sd /
#' quartile block. It generalises [crosstab()] from a single pair to a whole
#' table, and picks the cell content per question automatically.
#'
#' @param data A data frame. If omitted, the session default ([use_dataset()]) is
#'   used.
#' @param rows Stub variables, down the side (tidyselect, e.g.
#'   `c(satis_return, demo_edu)` or `starts_with("ratings_")`). If omitted, every
#'   eligible variable is used (see `max_levels` and Details).
#' @param cols Banner / grouping variables, across the top (tidyselect). Pass
#'   several to get several spanning column groups. If omitted, every eligible
#'   variable is used, giving a full variable-by-variable banner.
#' @param max_levels When `rows` / `cols` are omitted, the largest number of
#'   distinct answers a categorical variable may have to be used automatically
#'   (default `20`). Bigger categorical variables, identifier columns, and
#'   free-text are skipped; numeric scales are always kept as stub rows, and
#'   binary-encoded columns (an option label or blank) as banner groups.
#' @param cell What each body cell holds: `"auto"` (default) uses column
#'   percentages for categorical questions and a statistics block for numeric
#'   ones; `"pct"` forces column percentages; `"count"` uses (weighted) counts;
#'   `"mean"` forces a numeric mean (errors on a categorical question); `"diff"`
#'   shows each cell's difference from the Overall column (percentage points, or
#'   mean difference for numeric questions).
#' @param stats For numeric questions, which statistics form the block. Any of
#'   `"mean"`, `"median"`, `"sd"`, `"p25"`, `"p75"`. Default all five.
#' @param total Include the whole-sample **Overall** column. Default `TRUE`.
#' @param digits Decimal places. `NULL` (default) uses `0` for percentages /
#'   counts and `2` for numeric statistics; a value overrides both.
#' @param na_rm Drop blanks / non-answers in the questions and banner variables.
#'   Default `TRUE`.
#' @param drop Answer values to remove before tabulating (see [drop_items()]),
#'   passed to the underlying [crosstab()] calls. Defaults to the `drop_answers`
#'   option.
#' @param weights Survey weighting: `NULL` (default) uses the session scheme from
#'   [set_weights()] if set; `FALSE` forces unweighted; or pass an ad-hoc scheme or the name of a weight column.
#'   When weighting is active the cells are weighted (weighted percentages,
#'   counts, means, and quartiles).
#' @param long If `TRUE`, return the tidy long form (`variable`, `item`, `group`,
#'   `group_item`, `value`) instead of the wide master table. Default `FALSE`.
#' @param flextable If `TRUE`, return a [flextable][flextable::flextable] with the
#'   two-row banner header ready for a slide or Word report. Default `FALSE`.
#'   Requires the suggested `flextable` package.
#' @param checkpoint Save each question as it finishes, so re-running the same
#'   call picks up where an interrupted run stopped. `TRUE` keeps the file under
#'   [tools::R_user_dir()] and deletes it once the run completes; a file path
#'   puts it where you choose and leaves it there for you to manage.
#'   `NULL` (default) or `FALSE` writes nothing. See Details and
#'   [clear_checkpoints()].
#' @param confirm When `rows` / `cols` are left to the automatic selection, show
#'   which variables were chosen and which were skipped, and wait for a yes
#'   before the run starts. `NULL` (default) follows the `confirm` option, which
#'   asks in an interactive session and never asks in a script; `TRUE` or `FALSE`
#'   force it either way. Answering no returns `NULL` and computes nothing.
#'
#' @return By default a wide [tibble][tibble::tibble]: `variable`, `item`,
#'   `Overall`, then one column per banner item. The banner grouping (which
#'   column belongs to which top-row variable) is stored in the
#'   `"banner_spanners"` attribute, which `flextable = TRUE` turns into a
#'   spanning two-row header. With `long = TRUE`, the tidy long form.
#'
#' @details
#' A tibble has a single header row, so the two-row banner header (each grouping
#' variable's name spanning its items) cannot be stored in the data itself: the
#' wide return carries the grouping in the `"banner_spanners"` attribute and
#' `flextable = TRUE` renders the real spanning header. Column percentages are
#' computed *within* each banner column, so every column (Overall included) sums
#' to about 100 down each question block. Registered orders ([register_order()])
#' set the item and banner-column ordering automatically. Passing the same
#' selection to `rows` and `cols` gives the full every-question-by-every-question
#' matrix (a variable is never crossed with itself). Supplying only the data
#' frame does this automatically: every variable with at most `max_levels`
#' distinct answers becomes both a stub and a banner group, numeric scales are
#' added as stub statistics blocks, and identifier / free-text columns are
#' skipped (and named in a message). That selection decides the whole table, so
#' an interactive session prints it and waits for a yes before starting the run
#' (see `confirm`). Check-all-that-apply blocks (columns sharing
#' a prefix that each hold one option or blank, such as `motivations_*`) are
#' recognised as a single multi-select stub question and tabulated with
#' [calc_percentage_multi()], whose base is the respondents who picked any option
#' (so those rows can sum past 100); those stub rows are unweighted. Across the
#' top, a binary-encoded column gives one column of the respondents who ticked
#' it, and the columns of a multi-select block share one spanner named after the
#' block. Those columns overlap, since a respondent can tick several. A lone
#' binary column is used across the top only, never as a stub.
#'
#' A full every-variable banner is one [crosstab()] per question per grouping
#' variable, so a wide survey takes minutes rather than seconds. In an
#' interactive session it reports which question it is on, with an estimate of
#' the time left; `ezrsurvey_options(progress = FALSE)` turns that off, and
#' scripts are silent by default. `checkpoint = TRUE` additionally saves each
#' question as it completes, so re-running the identical call after an
#' interruption resumes instead of starting again. The managed file is named
#' after the run's own fingerprint, so a call finds its own interrupted run and
#' a call with different data or arguments never sees it, and it is deleted as
#' soon as the table is built. Pass a path instead if you would rather choose
#' the location; that file is yours, so the package neither deletes it nor
#' counts it as one of its own. [clear_checkpoints()] empties the managed
#' folder if a run was interrupted and never repeated.
#'
#' @family summaries
#' @seealso [crosstab()] for a single pair, [calc_percentage_batch()] for stacked
#'   one-variable percentages, [export_summary_xlsx()], [register_order()].
#' @examples
#' # We build a banner of gender and region over two questions, as column percentages.
#' crosstab_banner(podracing_survey,
#'                 rows = c(satis_return, demo_edu),
#'                 cols = c(demo_gender, region))
#'
#' # Numeric questions become a block of the mean, median, sd, and quartiles.
#' crosstab_banner(podracing_survey,
#'                 rows = c(nps_value, demo_age),
#'                 cols = demo_gender)
#'
#' # We show each cell as its difference from the Overall column.
#' crosstab_banner(podracing_survey,
#'                 rows = satis_return,
#'                 cols = region,
#'                 cell = "diff")
#'
#' \donttest{
#' # We get a full variable-by-variable banner by passing only the data frame.
#' crosstab_banner(podracing_survey)
#' }
#' @export
crosstab_banner <- function(data = NULL, rows, cols,
                            cell = c("auto", "pct", "count", "mean", "diff"),
                            stats = c("mean", "median", "sd", "p25", "p75"),
                            total = TRUE, digits = NULL, na_rm = TRUE,
                            drop = NULL, weights = NULL, max_levels = 20,
                            long = FALSE, flextable = FALSE,
                            checkpoint = NULL, confirm = NULL) {
  data <- resolve_data(data)
  cell <- match.arg(cell)
  stats <- match.arg(stats, several.ok = TRUE)

  # A banner over no respondents has no groups and no rows to put in them, and
  # filtering to an empty segment is the usual way to arrive here.
  if (nrow(data) == 0L) {
    stop("crosstab_banner() needs at least one row; the data has none. ",
         "A filter that matched no respondents is the usual cause.",
         call. = FALSE)
  }

  # With no rows / cols, cross every eligible variable against every other.
  auto <- missing(rows) || missing(cols)
  sel <- if (auto) banner_auto_select(data, max_levels) else NULL
  if (missing(rows)) {
    row_singles <- sel$rows
    multi <- sel$multi
  } else {
    raw <- names(dplyr::select(data, {{ rows }}))
    multi <- detect_multiselect(data, raw)
    row_singles <- setdiff(raw, unlist(multi, use.names = FALSE))
  }
  col_vars <- if (missing(cols)) sel$cols else names(dplyr::select(data, {{ cols }}))
  if (auto && !confirm_on(confirm) && length(sel$skipped)) {
    message("crosstab_banner: skipped ", length(sel$skipped),
            " identifier / free-text / high-cardinality column(s): ",
            paste(sel$skipped, collapse = ", "),
            ". Raise max_levels or name them in rows/cols to include them.")
  }
  if (!length(row_singles) && !length(multi)) {
    stop("No `rows` variables (none selected or eligible). Name some in ",
         "`rows` or raise `max_levels`.", call. = FALSE)
  }
  if (!length(col_vars)) {
    stop("No `cols` variables (none selected or eligible). Name some in ",
         "`cols` or raise `max_levels`.", call. = FALSE)
  }

  pct_digits <- digits %||% 0
  num_digits <- digits %||% 2

  d_all <- data
  d_all[[".all"]] <- rep("Overall", nrow(d_all))

  group_levels <- stats::setNames(lapply(col_vars, function(g) {
    gp <- crosstab_long(d_all, g, ".all", "count", NULL, mean, 0, na_rm, drop,
                        weights)
    if (is.factor(gp$.x)) levels(gp$.x) else unique(as.character(gp$.x))
  }), col_vars)

  # Stub questions, kept in column order: single variables and multi-select
  # blocks (each a group of prefix-sharing columns tabulated as one question).
  at <- function(cols) min(match(cols, names(data)))
  specs <- c(
    lapply(row_singles, function(v) list(type = "single", label = v,
                                         pos = match(v, names(data)))),
    lapply(names(multi), function(p) list(type = "multi", label = p,
                                          members = multi[[p]],
                                          pos = at(multi[[p]])))
  )
  specs <- specs[order(vapply(specs, function(s) s$pos, numeric(1)))]

  labels <- vapply(specs, function(s) s$label, character(1))

  if (auto) {
    proceed <- confirm_selection(
      paste0("Banner variables chosen automatically: ", length(specs),
             " question(s) across ", length(col_vars),
             " grouping variable(s)."),
      c(confirm_lines("Questions", labels),
        confirm_lines("Grouping variables", col_vars),
        confirm_lines("Skipped", sel$skipped),
        paste0("Name `rows` / `cols` yourself, or raise `max_levels` (now ",
               max_levels, "), to change this.")),
      confirm
    )
    if (!proceed) {
      message("Cancelled. Nothing was computed.")
      return(invisible(NULL))
    }
  }

  fingerprint <- banner_fingerprint(data, labels, col_vars, cell, stats, total,
                                    na_rm, drop, digits)
  ours <- isTRUE(checkpoint)
  checkpoint <- banner_checkpoint_path(checkpoint, fingerprint)
  state <- banner_checkpoint_load(checkpoint, fingerprint)
  blocks <- state$blocks
  row_keys <- state$row_keys
  finished <- state$finished

  progress_plan(
    paste0("Banner table: ", length(specs), " question(s) across ",
           length(col_vars), " grouping variable(s)"),
    labels
  )
  if (!is.null(checkpoint)) {
    progress_note("Checkpoint: ", checkpoint)
  }
  if (length(finished)) {
    progress_note("Resuming: ", length(finished), " of ", length(specs),
                  " question(s) already done.")
  }

  run <- progress_start(length(specs))
  for (i in seq_along(specs)) {
    s <- specs[[i]]
    if (s$label %in% finished) next
    progress_item(run, i, s$label)
    blk <- if (s$type == "multi") {
      banner_block_multi(data, s$label, s$members, col_vars, cell, na_rm, drop,
                         weights, pct_digits, group_levels)
    } else if (banner_is_numeric(data, s$label, cell)) {
      banner_block_num(data, s$label, col_vars, stats, na_rm, weights,
                       group_levels, num_digits)
    } else {
      banner_block_cat(data, d_all, s$label, col_vars, cell, na_rm, drop,
                       weights, pct_digits, group_levels)
    }
    il <- attr(blk, "item_levels")
    finished <- c(finished, s$label)
    if (length(il)) {
      row_keys[[length(row_keys) + 1L]] <- tibble::tibble(
        variable = blk$variable[[1]], item = il
      )
      blocks[[length(blocks) + 1L]] <- blk
    }
    # Saved per question, so an interrupted run resumes from the next one.
    banner_checkpoint_save(checkpoint, fingerprint, finished, blocks, row_keys)
  }
  progress_done(run)
  banner_checkpoint_clear(ours, checkpoint)

  long_df <- dplyr::bind_rows(blocks)
  row_keys <- dplyr::bind_rows(row_keys)

  if (cell == "diff") {
    ov <- long_df[long_df$group == ".overall", c("variable", "item", "value")]
    names(ov)[names(ov) == "value"] <- ".ov"
    long_df <- dplyr::left_join(long_df, ov, by = c("variable", "item"))
    long_df$value <- ifelse(long_df$group == ".overall", long_df$value,
                            long_df$value - long_df$.ov)
    long_df$.ov <- NULL
  }

  if (long) {
    long_df$group[long_df$group == ".overall"] <- "Overall"
    if (!total) long_df <- long_df[long_df$group != "Overall", , drop = FALSE]
    return(tibble::as_tibble(long_df))
  }

  # The members of a multi-select block across the top share one spanner, named
  # after the block, instead of one spanner per column.
  group_label <- stats::setNames(col_vars, col_vars)
  col_multi <- detect_multiselect(data, col_vars)
  for (p in names(col_multi)) {
    group_label[col_multi[[p]]] <- multiselect_label(p)
  }
  wide <- banner_assemble_wide(long_df, row_keys, col_vars, group_levels,
                               group_label, total)
  if (flextable) return(banner_flextable(wide))
  wide
}
