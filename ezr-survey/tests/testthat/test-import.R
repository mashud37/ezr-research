test_that("read_folder stacks CSVs and tags the source file", {
  dir <- withr::local_tempdir()
  readr::write_csv(tibble::tibble(id = 1:2, x = c("a", "b")),
                   file.path(dir, "one.csv"))
  readr::write_csv(tibble::tibble(id = 3:4, x = c("c", "d")),
                   file.path(dir, "two.csv"))

  out <- read_folder(dir)
  expect_equal(nrow(out), 4)
  expect_true("file" %in% names(out))
  expect_setequal(unique(out$file), c("one.csv", "two.csv"))
  expect_type(out$id, "character")          # all_character default
})

test_that("read_folder errors helpfully", {
  expect_error(read_folder(file.path(tempdir(), "does-not-exist")))
})

test_that("select_prefix keeps id plus prefixed columns", {
  out <- select_prefix(podracing_survey, "demo_", keep = "respondent_id")
  expect_equal(names(out)[1], "respondent_id")
  expect_true(all(grepl("^demo_", names(out)[-1])))
})

test_that("select_suffix keeps id plus suffixed columns", {
  out <- select_suffix(podracing_survey, "_com", keep = "respondent_id")
  expect_equal(names(out)[1], "respondent_id")
  expect_true(all(grepl("_com$", names(out)[-1])))
  expect_setequal(names(out)[-1], c("nps_com", "show_com"))
})

test_that("parse_filename splits metadata and drops the extension", {
  df <- tibble::tibble(file = "podracing_wave1_NA_2026.csv")
  out <- parse_filename(df, into = c("survey", "wave", "locale", "year"))
  expect_equal(out$survey, "podracing")
  expect_equal(out$year, "2026")
  expect_true("file" %in% names(out))       # kept by default
})

test_that("a second header row of question wording is reported", {
  dir <- withr::local_tempdir()
  writeLines(
    c("id,gender,satisfaction",
      '"Response ID","What is your gender please?","How satisfied were you?"',
      "1,Male,Good", "2,Female,Ok"),
    file.path(dir, "export.csv")
  )
  expect_warning(read_folder(dir), "question wording")
  kept <- read_folder(dir, question_row = FALSE)
  expect_equal(nrow(kept), 3L)
  dropped <- read_folder(dir, question_row = TRUE)
  expect_equal(nrow(dropped), 2L)
  expect_equal(dropped$gender[[1]], "Male")
})

test_that("an ordinary export is not mistaken for one", {
  dir <- withr::local_tempdir()
  readr::write_csv(head(podracing_survey, 3), file.path(dir, "a.csv"))
  expect_silent(read_folder(dir))
})

test_that("read_labelled reads an SPSS file with its labels", {
  skip_if_not_installed("haven")
  survey <- tibble::tibble(
    gender = haven::labelled_spss(
      c(2, 1, 9, 2),
      labels = c(Male = 1, Female = 2, "No answer" = 9),
      na_values = 9, label = "Gender of respondent"),
    life = haven::labelled_spss(
      c(0, 7, 10, 77),
      labels = c("Extremely dissatisfied" = 0, "Extremely satisfied" = 10, Refusal = 77),
      na_values = 77, label = "How satisfied with life as a whole"),
    age = c(34, 51, 27, 68),
    happy = haven::labelled_spss(
      c(0, 4, 10, 88),
      labels = c("Extremely unhappy" = 0, stats::setNames(1:9, 1:9),
                 "Extremely happy" = 10, "Don't know" = 88),
      na_values = 88),
    children = haven::labelled_spss(c(0, 2, 99, 1), na_values = 99)
  )
  path <- withr::local_tempfile(fileext = ".sav")
  haven::write_sav(survey, path)

  out <- read_labelled(path)
  expect_false(haven::is.labelled(out$children))
  expect_equal(as.vector(out$children), c(0, 2, NA, 1))
  expect_s3_class(out$gender, "factor")
  expect_equal(levels(out$gender), c("Male", "Female"))
  expect_equal(as.character(out$gender), c("Female", "Male", NA, "Female"))
  expect_type(out$life, "double")
  expect_equal(as.vector(out$life), c(0, 7, 10, NA))
  expect_equal(attr(out$life, "label"), "How satisfied with life as a whole")
  expect_equal(attr(out$gender, "label"), "Gender of respondent")
  expect_equal(as.vector(out$age), c(34, 51, 27, 68))
  expect_type(out$happy, "double")
  expect_equal(as.vector(out$happy), c(0, 4, 10, NA))
})

test_that("read_labelled reads a Stata file with its labels", {
  skip_if_not_installed("haven")
  refusal <- haven::tagged_na("a")
  survey <- tibble::tibble(
    gender = haven::labelled(
      c(2, 1, refusal, 2),
      labels = c(Male = 1, Female = 2, Refusal = refusal)),
    life = haven::labelled(
      c(0, 7, 10, refusal),
      labels = c("Extremely dissatisfied" = 0, "Extremely satisfied" = 10,
                 Refusal = refusal))
  )
  path <- withr::local_tempfile(fileext = ".dta")
  haven::write_dta(survey, path)

  out <- read_labelled(path)
  expect_equal(levels(out$gender), c("Male", "Female"))
  expect_equal(as.character(out$gender), c("Female", "Male", NA, "Female"))
  expect_type(out$life, "double")
  expect_equal(as.vector(out$life), c(0, 7, 10, NA))
})

test_that("read_labelled refuses other file types", {
  skip_if_not_installed("haven")
  path <- withr::local_tempfile(fileext = ".csv")
  writeLines("a,b", path)
  expect_error(read_labelled(path), "SPSS (.sav) and Stata (.dta)", fixed = TRUE)
})

test_that("factors and numbers overrule the rule for the columns named", {
  skip_if_not_installed("haven")
  survey <- tibble::tibble(
    gender = haven::labelled_spss(
      c(2, 1, 9, 2),
      labels = c(Male = 1, Female = 2, "No answer" = 9), na_values = 9),
    happy = haven::labelled_spss(
      c(0, 4, 10, 88),
      labels = c("Extremely unhappy" = 0, stats::setNames(1:9, 1:9),
                 "Extremely happy" = 10, "Don't know" = 88),
      na_values = 88),
    left_school = haven::labelled(
      c(16, 18, 96, 16),
      labels = c("Still at college or university" = 96))
  )
  path <- withr::local_tempfile(fileext = ".sav")
  haven::write_sav(survey, path)

  out <- read_labelled(path, factors = c(happy, left_school), numbers = gender)
  expect_equal(as.vector(out$gender), c(2, 1, NA, 2))
  expect_equal(levels(out$happy),
               c("Extremely unhappy", as.character(1:9), "Extremely happy"))
  expect_equal(as.character(out$happy), c("Extremely unhappy", "4", "Extremely happy", NA))
  expect_equal(levels(out$left_school),
               c("16", "18", "Still at college or university"))
  expect_error(read_labelled(path, factors = gender, numbers = gender),
               "named in both `factors` and `numbers`: gender")
})
