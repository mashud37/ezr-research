# Documentation completeness guard: every exported object must have a \value
# section, at least one example, and be assigned to a family (\concept), so the
# help and pkgdown reference stay complete as the package grows.

rd_sections <- function() {
  db <- tryCatch(tools::Rd_db("ezrsurvey"), error = function(e) NULL)
  skip_if(is.null(db), "Rd database not available (package not installed).")
  db
}

exported_topics <- function(db) {
  # Re-exported operators (e.g. %>%) are documented elsewhere.
  setdiff(getNamespaceExports("ezrsurvey"), c("%>%"))
}

rd_tag_values <- function(rd, tag) {
  tags <- vapply(rd, function(x) attr(x, "Rd_tag"), character(1))
  rd[tags == tag]
}

topic_for <- function(db, fn) {
  for (nm in names(db)) {
    aliases <- unlist(lapply(rd_tag_values(db[[nm]], "\\alias"),
                             function(a) trimws(paste(unlist(a), collapse = ""))))
    if (fn %in% aliases) return(db[[nm]])
  }
  NULL
}

test_that("every exported object documents @return, @examples and @family", {
  db <- rd_sections()
  funs <- exported_topics(db)
  expect_gt(length(funs), 40)

  missing_value <- character(0)
  missing_examples <- character(0)
  missing_family <- character(0)

  for (fn in funs) {
    rd <- topic_for(db, fn)
    if (is.null(rd)) next
    tags <- vapply(rd, function(x) attr(x, "Rd_tag"), character(1))
    if (!"\\value" %in% tags) missing_value <- c(missing_value, fn)
    if (!"\\examples" %in% tags) missing_examples <- c(missing_examples, fn)
    if (!"\\concept" %in% tags) missing_family <- c(missing_family, fn)
  }

  expect_identical(missing_value, character(0),
                   info = paste("missing @return:",
                                paste(missing_value, collapse = ", ")))
  expect_identical(missing_examples, character(0),
                   info = paste("missing @examples:",
                                paste(missing_examples, collapse = ", ")))
  expect_identical(missing_family, character(0),
                   info = paste("missing @family:",
                                paste(missing_family, collapse = ", ")))
})

# CRAN asks for examples that run: never \dontrun{}, and never a call left
# commented out. Anything gated on a suggested package uses @examplesIf,
# anything slow \donttest, and anything that writes tempfile().
example_lines <- function(rd) {
  examples <- rd_tag_values(rd, "\\examples")
  if (!length(examples)) return(character(0))
  text <- paste(unlist(examples), collapse = "")
  strsplit(text, "\n", fixed = TRUE)[[1]]
}

test_that("no example uses dontrun or a commented-out call", {
  db <- rd_sections()
  dontrun <- character(0)
  commented <- character(0)

  for (nm in names(db)) {
    rd <- db[[nm]]
    text <- paste(as.character(rd), collapse = " ")
    if (grepl("dontrun", text, fixed = TRUE)) dontrun <- c(dontrun, nm)
    lines <- trimws(example_lines(rd))
    if (any(grepl("^#+ *[A-Za-z_.][A-Za-z0-9_.:]*\\(", lines))) {
      commented <- c(commented, nm)
    }
  }

  expect_identical(dontrun, character(0),
                   info = paste("dontrun in:", paste(dontrun, collapse = ", ")))
  expect_identical(commented, character(0),
                   info = paste("commented-out call in:",
                                paste(commented, collapse = ", ")))
})
