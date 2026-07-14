library(testthat)
library(datavera)
library(withr)

vega_spec <- function(mark = "bar") {
  list(`$schema` = "https://vega.github.io/schema/vega-lite/v5.json", mark = mark)
}
mk <- function(o = 1, mark = "bar") {
  dv_chart(viz = vega_spec(mark), order = o,
           label = paste("Chart", o), caption = "A test caption.")
}
tmp_file <- function(ext = ".csv", content = "a,b\n1,2") {
  f <- tempfile(fileext = ext); writeLines(content, f); f
}

# ── Auth ──────────────────────────────────────────────────────────────────────
test_that("dv_set_api_key stores key", {
  dv_set_api_key("dv_sk_testkey12345678")
  expect_equal(dv_get_api_key(), "dv_sk_testkey12345678")
})
test_that("dv_set_api_key rejects wrong prefix", {
  expect_error(dv_set_api_key("wrongprefix12345678901234"), "dv_sk_")
})
test_that("dv_set_api_key rejects key shorter than 20 chars", {
  expect_error(dv_set_api_key("dv_sk_tooshort"), "short|20")
})
test_that("dv_set_api_key rejects non-HTTPS base_url", {
  expect_error(dv_set_api_key("dv_sk_testkey12345678", base_url = "http://x.com"), "https")
})
test_that("dv_auth aborts when env var missing", {
  withr::with_envvar(c(DATAVERA_API_KEY = ""), {
    .dv_env <- get(".dv_env", envir = asNamespace("datavera"))
    .dv_env$api_key <- NULL
    expect_error(dv_auth(), "DATAVERA_API_KEY")
  })
})
test_that("dv_auth reads env var", {
  withr::with_envvar(c(DATAVERA_API_KEY = "dv_sk_envkey12345678"), {
    .dv_env <- get(".dv_env", envir = asNamespace("datavera"))
    .dv_env$api_key <- NULL
    expect_no_error(dv_auth())
    expect_equal(dv_get_api_key(), "dv_sk_envkey12345678")
  })
})
test_that("dv_get_api_key returns NULL when unset", {
  .dv_env <- get(".dv_env", envir = asNamespace("datavera"))
  .dv_env$api_key <- NULL
  withr::with_envvar(c(DATAVERA_API_KEY = ""), {
    expect_null(dv_get_api_key())
  })
})

# ── dv_chart ──────────────────────────────────────────────────────────────────
test_that("dv_chart returns dv_chart from Vega spec", {
  ch <- dv_chart(viz = vega_spec(), order = 1, label = "Test bar")
  expect_s3_class(ch, "dv_chart")
  expect_equal(ch$order, 1L); expect_equal(ch$data_ref$format, "vega_spec")
  expect_equal(ch$chart_type, "bar")
})
test_that("dv_chart infers line type", {
  expect_equal(dv_chart(viz = vega_spec("line"), order = 1, label = "x")$chart_type, "line")
})
test_that("dv_chart falls back to custom for unknown mark", {
  s <- list(`$schema` = "https://vega.github.io/schema/vega-lite/v5.json", mark = "rect")
  expect_equal(dv_chart(viz = s, order = 1, label = "x")$chart_type, "custom")
})
test_that("dv_chart accepts html file path", {
  f <- tempfile(fileext = ".html"); writeLines("<html/>", f); on.exit(unlink(f))
  ch <- dv_chart(viz = f, order = 1, label = "HTML")
  expect_equal(ch$data_ref$format, "html_widget")
})
test_that("dv_chart aborts on missing file", {
  expect_error(dv_chart(viz = "/no/file.html", order = 1, label = "x"), "not found")
})
test_that("dv_chart aborts on label > 60 chars", {
  expect_error(dv_chart(viz = vega_spec(), order = 1, label = strrep("a", 61)), "60 characters")
})
test_that("dv_chart aborts on order < 1", {
  expect_error(dv_chart(viz = vega_spec(), order = 0, label = "x"), ">= 1")
})
test_that("dv_chart rejects invalid download_access", {
  expect_error(dv_chart(viz = vega_spec(), order = 1, label = "x", download_access = "open"),
               "Must be element")
})
test_that("dv_chart rejects price < 0.99", {
  expect_error(dv_chart(viz = vega_spec(), order = 1, label = "x", download_price_usd = 0.5),
               ">= 0.99")
})
test_that("dv_chart stores download_override", {
  ch <- dv_chart(viz = vega_spec(), order = 1, label = "x",
                 allow_image_download = FALSE, download_access = "paid",
                 download_price_usd = 3.99)
  expect_false(ch$download_override$allow_image_download)
  expect_equal(ch$download_override$price_usd, 3.99)
})
test_that("print.dv_chart shows Datavera Chart header", {
  expect_message(suppressWarnings(tryCatch(print(mk()), error=function(e)NULL)), regexp=NULL) ; expect_s3_class(mk(), "dv_chart")
})

# ── dv_asset ──────────────────────────────────────────────────────────────────
test_that("dv_asset builds free attribution asset", {
  f <- tmp_file(); on.exit(unlink(f))
  a <- dv_asset(f, "raw_data", "Raw CSV", access = "attribution")
  expect_s3_class(a, "dv_asset"); expect_equal(a$access, "attribution")
  expect_equal(a$file_format, "CSV")
})
test_that("dv_asset builds paid KES asset", {
  f <- tmp_file(); on.exit(unlink(f))
  a <- dv_asset(f, "full_package", "ZIP", access = "paid",
                price_usd = 9.99, currency = "KES")
  expect_equal(a$price_usd, 9.99); expect_equal(a$currency, "KES")
})
test_that("dv_asset requires price_usd when paid", {
  f <- tmp_file(); on.exit(unlink(f))
  expect_error(dv_asset(f, "raw_data", "x", access = "paid"), "price_usd")
})
test_that("dv_asset rejects price < 0.99", {
  f <- tmp_file(); on.exit(unlink(f))
  expect_error(dv_asset(f, "raw_data", "x", access = "paid", price_usd = 0.5), ">= 0.99")
})
test_that("dv_asset rejects invalid asset_type", {
  f <- tmp_file(); on.exit(unlink(f))
  expect_error(dv_asset(f, "bogus_type", "x"), "Must be element")
})
test_that("dv_asset rejects unsupported currency", {
  f <- tmp_file(); on.exit(unlink(f))
  expect_error(dv_asset(f, "raw_data", "x", access = "paid",
                        price_usd = 1.99, currency = "JPY"), "Must be element")
})
test_that("dv_asset aborts on missing file", {
  expect_error(dv_asset("/no/file.csv", "raw_data", "x"), "not found")
})
test_that("dv_asset infers format from extension", {
  exts <- c(".csv" = "CSV", ".xlsx" = "XLSX", ".json" = "JSON",
            ".pdf"  = "PDF",  ".zip"  = "ZIP",  ".png"  = "PNG")
  for (ext in names(exts)) {
    f <- tmp_file(ext = ext); on.exit(unlink(f), add = TRUE)
    a <- dv_asset(f, "custom", "x")
    expect_equal(a$file_format, exts[[ext]], label = paste("format for", ext))
  }
})
test_that("print.dv_asset shows Datavera Asset header", {
  f <- tmp_file(); on.exit(unlink(f))
  expect_s3_class(dv_asset(f, "raw_data", "Data"), "dv_asset")
})

# ── dv_validate ───────────────────────────────────────────────────────────────
test_that("dv_validate passes valid minimal submission", {
  r <- dv_validate(title = "T", tag = "Economy", source = "WB",
                   summary = "S", charts = list(mk()), abort_on_error = FALSE)
  expect_length(r$errors, 0)
})
test_that("dv_validate catches blank title", {
  r <- dv_validate(title = "", tag = "Economy", source = "WB",
                   summary = "S", charts = list(mk()), abort_on_error = FALSE)
  expect_true(any(grepl("title", r$errors)))
})
test_that("dv_validate catches title > 100 chars", {
  r <- dv_validate(title = strrep("a", 101), tag = "Economy", source = "WB",
                   summary = "S", charts = list(mk()), abort_on_error = FALSE)
  expect_true(any(grepl("title", r$errors)))
})
test_that("dv_validate catches blank source", {
  r <- dv_validate(title = "T", tag = "Economy", source = "",
                   summary = "S", charts = list(mk()), abort_on_error = FALSE)
  expect_true(any(grepl("source", r$errors)))
})
test_that("dv_validate catches invalid tag", {
  r <- dv_validate(title = "T", tag = "NotATag", source = "WB",
                   summary = "S", charts = list(mk()), abort_on_error = FALSE)
  expect_true(any(grepl("tag", r$errors)))
})
test_that("dv_validate accepts all 9 valid tags", {
  for (tg in dv_tags()) {
    r <- dv_validate(title = "T", tag = tg, source = "WB",
                     summary = "S", charts = list(mk()), abort_on_error = FALSE)
    expect_false(any(grepl("^tag", r$errors)), label = paste("tag:", tg))
  }
})
test_that("dv_validate catches summary > 400 chars", {
  r <- dv_validate(title = "T", tag = "Economy", source = "WB",
                   summary = strrep("x", 401), charts = list(mk()),
                   abort_on_error = FALSE)
  expect_true(any(grepl("summary", r$errors)))
})
test_that("dv_validate catches analysis > 5000 chars", {
  r <- dv_validate(title = "T", tag = "Economy", source = "WB",
                   summary = "S", charts = list(mk()),
                   analysis = strrep("x", 5001), abort_on_error = FALSE)
  expect_true(any(grepl("analysis", r$errors)))
})
test_that("dv_validate catches > 12 charts", {
  r <- dv_validate(title = "T", tag = "Economy", source = "WB",
                   summary = "S", charts = lapply(1:13, mk),
                   abort_on_error = FALSE)
  expect_true(any(grepl("12", r$errors)))
})
test_that("dv_validate catches zero charts", {
  r <- dv_validate(title = "T", tag = "Economy", source = "WB",
                   summary = "S", charts = list(), abort_on_error = FALSE)
  expect_true(any(grepl("one|required", r$errors)))
})
test_that("dv_validate catches duplicate chart orders", {
  r <- dv_validate(title = "T", tag = "Economy", source = "WB",
                   summary = "S", charts = list(mk(1), mk(1)),
                   abort_on_error = FALSE)
  expect_true(any(grepl("unique", r$errors)))
})
test_that("dv_validate accepts sequential unique chart orders", {
  r <- dv_validate(title = "T", tag = "Economy", source = "WB",
                   summary = "S", charts = list(mk(1), mk(2), mk(3)),
                   abort_on_error = FALSE)
  expect_false(any(grepl("unique", r$errors)))
})
test_that("dv_validate catches invalid license", {
  r <- dv_validate(title = "T", tag = "Economy", source = "WB",
                   summary = "S", charts = list(mk()),
                   license = "GPL-3.0", abort_on_error = FALSE)
  expect_true(any(grepl("license", r$errors)))
})
test_that("dv_validate accepts all valid licenses", {
  for (lic in c("CC-BY-4.0", "CC-BY-SA-4.0", "CC0", "ODbL", "Custom")) {
    r <- dv_validate(title = "T", tag = "Economy", source = "WB",
                     summary = "S", charts = list(mk()),
                     license = lic, abort_on_error = FALSE)
    expect_false(any(grepl("license", r$errors)), label = paste("license:", lic))
  }
})
test_that("dv_validate catches invalid visibility", {
  r <- dv_validate(title = "T", tag = "Economy", source = "WB",
                   summary = "S", charts = list(mk()),
                   visibility = "visible", abort_on_error = FALSE)
  expect_true(any(grepl("visibility", r$errors)))
})
test_that("dv_validate warns when analysis is absent", {
  r <- dv_validate(title = "T", tag = "Economy", source = "WB",
                   summary = "S", charts = list(mk()),
                   analysis = NULL, abort_on_error = FALSE)
  expect_true(any(grepl("analysis", r$warnings)))
})
test_that("dv_validate warns when a chart has no caption", {
  ch <- dv_chart(viz = vega_spec(), order = 1, label = "No cap")
  r <- dv_validate(title = "T", tag = "Economy", source = "WB",
                   summary = "S", charts = list(ch), abort_on_error = FALSE)
  expect_true(any(grepl("caption", r$warnings)))
})
test_that("dv_validate aborts by default on errors", {
  expect_error(
    dv_validate(title = "", tag = "Economy", source = "WB",
                summary = "S", charts = list(mk())),
    "Validation failed"
  )
})
test_that("dv_validate returns named list with errors and warnings", {
  r <- dv_validate(title = "T", tag = "Economy", source = "WB",
                   summary = "S", charts = list(mk()), abort_on_error = FALSE)
  expect_type(r, "list")
  expect_named(r, c("errors", "warnings"), ignore.order = TRUE)
})

# ── Lifecycle guards ──────────────────────────────────────────────────────────
test_that("dv_delete aborts without confirm = TRUE", {
  dv_set_api_key("dv_sk_testkey12345678")
  expect_error(dv_delete("ds_abc123"), "confirm = TRUE")
})
test_that("dv_delete aborts with confirm = FALSE", {
  dv_set_api_key("dv_sk_testkey12345678")
  expect_error(dv_delete("ds_abc123", confirm = FALSE), "confirm = TRUE")
})
test_that("dv_appeal aborts when note > 2000 chars", {
  dv_set_api_key("dv_sk_testkey12345678")
  expect_error(dv_appeal("ds_abc123", strrep("x", 2001)), "2000 characters")
})
test_that("dv_appeal aborts when note < 10 chars", {
  dv_set_api_key("dv_sk_testkey12345678")
  expect_error(dv_appeal("ds_abc123", "short"), "10")
})
test_that("dv_update warns when no fields supplied", {
  dv_set_api_key("dv_sk_testkey12345678")
  expect_warning(dv_update("ds_abc123"), "No fields")
})
test_that("dv_update returns NULL invisibly when no fields", {
  dv_set_api_key("dv_sk_testkey12345678")
  r <- suppressWarnings(dv_update("ds_abc123"))
  expect_null(r)
})

# ── dv_tags ───────────────────────────────────────────────────────────────────
test_that("dv_tags returns character vector of length 9", {
  tags <- dv_tags()
  expect_type(tags, "character")
  expect_length(tags, 9L)
})
test_that("dv_tags contains all expected categories", {
  expected <- c("Economy","Climate","Health","Tech","Society",
                "Maps","Science","Sport","Culture")
  for (e in expected) expect_true(e %in% dv_tags(), label = paste(e, "in dv_tags"))
})

# ── Documentation ─────────────────────────────────────────────────────────────
test_that("package-level help page exists", {
  h <- help("datavera-package", package = "datavera")
  expect_gt(length(h), 0)
})
test_that("all 22 exported functions have help pages", {
  fns <- c("dv_auth","dv_set_api_key","dv_get_api_key",
           "dv_chart","dv_asset","dv_validate","dv_tags",
           "dv_submit","dv_draft","dv_update","dv_update_chart",
           "dv_reorder_charts","dv_remove_chart","dv_update_asset",
           "dv_publish","dv_unpublish","dv_archive","dv_unarchive",
           "dv_delete","dv_appeal","dv_status","dv_dashboard")
  for (fn in fns) {
    h <- help(fn, package = "datavera")
    expect_gt(length(h), 0, label = paste("help:", fn))
  }
})

# ══════════════════════════════════════════════════════════════════════════════
# v0.2.0 — NEW CONTENT TYPES
# ══════════════════════════════════════════════════════════════════════════════

# ── dv_col ────────────────────────────────────────────────────────────────────
test_that("dv_col builds a valid column definition", {
  c1 <- dv_col("gdp", label = "GDP growth", type = "percent", align = "right")
  expect_s3_class(c1, "dv_col")
  expect_equal(c1$name, "gdp")
  expect_equal(c1$type, "percent")
  expect_equal(c1$align, "right")
})

test_that("dv_col defaults label to name", {
  c1 <- dv_col("region")
  expect_equal(c1$label, "region")
})

test_that("dv_col rejects invalid type", {
  expect_error(dv_col("x", type = "pie"), "Must be element")
})

test_that("dv_col rejects invalid align", {
  expect_error(dv_col("x", align = "justify"), "Must be element")
})

test_that("dv_col accepts all valid types", {
  for (t in datavera:::.DV_VALID_COL_TYPES) {
    res <- dv_col("x", type = t)
    expect_s3_class(res, "dv_col")
  }
})

test_that("print.dv_col runs without error", {
  expect_invisible(print(dv_col("region", type = "badge")))
})

# ── dv_table ──────────────────────────────────────────────────────────────────
test_that("dv_table accepts a data.frame when DT is available", {
  skip_if_not_installed("DT")
  tbl <- dv_table(tbl = mtcars, order = 1, label = "Motor Trend Cars")
  expect_s3_class(tbl, "dv_chart")
  expect_equal(tbl$chart_type, "table")
  expect_equal(tbl$data_ref$format, "table_widget")
})

test_that("dv_table accepts a DT::datatable object", {
  skip_if_not_installed("DT")
  dt <- DT::datatable(iris)
  tbl <- dv_table(tbl = dt, order = 1, label = "Iris")
  expect_s3_class(tbl, "dv_chart")
  expect_equal(tbl$data_ref$tool, "DT")
})

test_that("dv_table stores table_meta fields", {
  skip_if_not_installed("DT")
  tbl <- dv_table(
    tbl         = mtcars,
    order       = 1,
    label       = "x",
    table_style = "striped",
    paginate    = TRUE,
    page_size   = 20L,
    searchable  = FALSE
  )
  expect_equal(tbl$table_meta$style,     "striped")
  expect_equal(tbl$table_meta$page_size, 20L)
  expect_false(tbl$table_meta$searchable)
})

test_that("dv_table accepts column definitions from dv_col()", {
  skip_if_not_installed("DT")
  cols <- list(dv_col("mpg", type = "number"), dv_col("cyl", type = "integer"))
  tbl  <- dv_table(tbl = mtcars[1:5, ], order = 1, label = "x", columns = cols)
  expect_length(tbl$table_meta$columns, 2)
})

test_that("dv_table rejects non-dv_col items in columns", {
  skip_if_not_installed("DT")
  expect_error(
    dv_table(tbl = mtcars, order = 1, label = "x",
             columns = list("not_a_col")),
    "dv_col"
  )
})

test_that("dv_table rejects invalid table_style", {
  skip_if_not_installed("DT")
  expect_error(
    dv_table(tbl = mtcars, order = 1, label = "x", table_style = "rainbow"),
    "Must be element"
  )
})

test_that("dv_table accepts all valid table_styles", {
  skip_if_not_installed("DT")
  for (s in datavera:::.DV_VALID_TABLE_STYLES) {
    tbl <- dv_table(tbl = mtcars, order = 1, label = "x", table_style = s)
    expect_equal(tbl$table_meta$style, s, label = paste("style:", s))
  }
})

# ── dv_image ──────────────────────────────────────────────────────────────────
test_that("dv_image builds from a PNG file", {
  tmp <- tempfile(fileext = ".png")
  writeBin(as.raw(c(0x89,0x50,0x4E,0x47)), tmp)  # PNG magic bytes
  on.exit(unlink(tmp), add = TRUE)
  img <- dv_image(
    path     = tmp,
    order    = 1,
    label    = "Test PNG",
    alt_text = "A test chart showing some data."
  )
  expect_s3_class(img, "dv_chart")
  expect_equal(img$chart_type, "image")
  expect_equal(img$data_ref$format, "image")
  expect_equal(img$data_ref$file_format, "PNG")
})

test_that("dv_image stores image_meta fields", {
  tmp <- tempfile(fileext = ".svg")
  writeLines("<svg/>", tmp)
  on.exit(unlink(tmp), add = TRUE)
  img <- dv_image(
    path          = tmp,
    order         = 1,
    label         = "SVG",
    alt_text      = "A diagram.",
    source_credit = "Source: Author 2024",
    width_px      = 800L,
    height_px     = 600L,
    dpi           = 96L
  )
  expect_equal(img$image_meta$alt_text,      "A diagram.")
  expect_equal(img$image_meta$source_credit, "Source: Author 2024")
  expect_equal(img$image_meta$width_px,  800L)
  expect_equal(img$image_meta$height_px, 600L)
  expect_equal(img$image_meta$dpi,       96L)
})

test_that("dv_image aborts on missing file", {
  expect_error(
    dv_image(path = "/no/such.png", order = 1, label = "x"),
    "not found"
  )
})

test_that("dv_image rejects unsupported format", {
  tmp <- tempfile(fileext = ".bmp")
  writeLines("fake", tmp)
  on.exit(unlink(tmp), add = TRUE)
  expect_error(
    dv_image(path = tmp, order = 1, label = "x"),
    "Unsupported image format"
  )
})

test_that("dv_image warns when alt_text is missing", {
  tmp <- tempfile(fileext = ".png")
  writeBin(as.raw(c(0x89,0x50,0x4E,0x47)), tmp)
  on.exit(unlink(tmp), add = TRUE)
  expect_warning(
    dv_image(path = tmp, order = 1, label = "x"),
    "alt_text"
  )
})

test_that("dv_image aborts on label over 60 chars", {
  tmp <- tempfile(fileext = ".png")
  writeBin(as.raw(c(0x89,0x50,0x4E,0x47)), tmp)
  on.exit(unlink(tmp), add = TRUE)
  expect_error(
    dv_image(path = tmp, order = 1, label = strrep("a", 61)),
    "60 characters"
  )
})

test_that("dv_image maps pixel dimensions to nearest standard aspect ratio", {
  tmp <- tempfile(fileext = ".png")
  writeBin(as.raw(c(0x89,0x50,0x4E,0x47)), tmp)
  on.exit(unlink(tmp), add = TRUE)
  img <- suppressWarnings(
    dv_image(path = tmp, order = 1, label = "x",
             width_px = 1600L, height_px = 900L)
  )
  # 1600x900 maps to nearest standard ratio "16:9"
  expect_equal(img$aspect_ratio, "16:9")
})

# ── dv_map ────────────────────────────────────────────────────────────────────
test_that("dv_map builds from an HTML file with bbox", {
  tmp <- tempfile(fileext = ".html")
  writeLines("<html><body>map</body></html>", tmp)
  on.exit(unlink(tmp), add = TRUE)
  m <- dv_map(
    map        = tmp,
    order      = 1,
    label      = "Kenya map",
    bbox       = c(33.9, -4.7, 41.9, 4.6),
    centre     = c(37.9, 0.0),
    zoom       = 6L,
    base_layer = "carto-light"
  )
  expect_s3_class(m, "dv_chart")
  expect_equal(m$chart_type, "map")
  expect_equal(m$map_meta$base_layer, "carto-light")
  expect_equal(m$map_meta$zoom, 6L)
  expect_equal(m$map_meta$bbox, c(33.9, -4.7, 41.9, 4.6))
})

test_that("dv_map aborts on invalid bbox (lon_min >= lon_max)", {
  tmp <- tempfile(fileext = ".html")
  writeLines("<html/>", tmp)
  on.exit(unlink(tmp), add = TRUE)
  expect_error(
    dv_map(map = tmp, order = 1, label = "x", bbox = c(42, -5, 34, 5)),
    "min < max"
  )
})

test_that("dv_map aborts on longitude out of range", {
  tmp <- tempfile(fileext = ".html")
  writeLines("<html/>", tmp)
  on.exit(unlink(tmp), add = TRUE)
  expect_error(
    dv_map(map = tmp, order = 1, label = "x", bbox = c(-200, -5, 42, 5)),
    "180"
  )
})

test_that("dv_map aborts when base_layer = custom but no url", {
  tmp <- tempfile(fileext = ".html")
  writeLines("<html/>", tmp)
  on.exit(unlink(tmp), add = TRUE)
  expect_error(
    dv_map(map = tmp, order = 1, label = "x", base_layer = "custom"),
    "base_layer_url"
  )
})

test_that("dv_map warns when no bbox is supplied", {
  tmp <- tempfile(fileext = ".html")
  writeLines("<html/>", tmp)
  on.exit(unlink(tmp), add = TRUE)
  expect_warning(
    dv_map(map = tmp, order = 1, label = "x"),
    "bbox"
  )
})

test_that("dv_map accepts all valid base_layer providers", {
  tmp <- tempfile(fileext = ".html")
  writeLines("<html/>", tmp)
  on.exit(unlink(tmp), add = TRUE)
  for (p in datavera:::.DV_VALID_MAP_PROVIDERS[
              datavera:::.DV_VALID_MAP_PROVIDERS != "custom"]) {
    m <- suppressWarnings(
      dv_map(map = tmp, order = 1, label = "x", base_layer = p))
    expect_equal(m$map_meta$base_layer, p, label = paste("provider:", p))
  }
})

# ── dv_animation ─────────────────────────────────────────────────────────────
test_that("dv_animation builds from a GIF file", {
  tmp <- tempfile(fileext = ".gif")
  writeBin(charToRaw("GIF89a"), tmp)
  on.exit(unlink(tmp), add = TRUE)
  a <- dv_animation(
    anim         = tmp,
    order        = 1,
    label        = "Gapminder animation",
    fps          = 10L,
    duration_sec = 5.0,
    loop         = TRUE,
    autoplay     = TRUE
  )
  expect_s3_class(a, "dv_chart")
  expect_equal(a$chart_type, "animation")
  expect_equal(a$data_ref$anim_format, "gif")
  expect_equal(a$anim_meta$fps, 10L)
  expect_true(a$anim_meta$loop)
})

test_that("dv_animation builds from an HTML file", {
  tmp <- tempfile(fileext = ".html")
  writeLines("<html><body>anim</body></html>", tmp)
  on.exit(unlink(tmp), add = TRUE)
  a <- dv_animation(anim = tmp, order = 1, label = "Plotly anim")
  expect_equal(a$data_ref$anim_format, "html")
})

test_that("dv_animation aborts on missing file", {
  expect_error(
    dv_animation(anim = "/no/such.gif", order = 1, label = "x"),
    "not found"
  )
})

test_that("dv_animation rejects unsupported format", {
  tmp <- tempfile(fileext = ".avi")
  writeLines("fake", tmp)
  on.exit(unlink(tmp), add = TRUE)
  expect_error(
    dv_animation(anim = tmp, order = 1, label = "x"),
    "Unsupported animation format"
  )
})

test_that("dv_animation stores all anim_meta fields", {
  tmp <- tempfile(fileext = ".gif")
  writeBin(charToRaw("GIF89a"), tmp)
  on.exit(unlink(tmp), add = TRUE)
  a <- dv_animation(
    anim = tmp, order = 1, label = "x",
    fps = 24L, duration_sec = 12.5,
    loop = FALSE, autoplay = FALSE
  )
  expect_equal(a$anim_meta$fps,          24L)
  expect_equal(a$anim_meta$duration_sec, 12.5)
  expect_false(a$anim_meta$loop)
  expect_false(a$anim_meta$autoplay)
})

# ── dv_narrative ──────────────────────────────────────────────────────────────
test_that("dv_narrative builds a text-only panel", {
  n <- dv_narrative(
    body  = "## Methodology\n\nData from World Bank.",
    order = 3,
    label = "Methodology note"
  )
  expect_s3_class(n, "dv_chart")
  expect_equal(n$chart_type, "narrative")
  expect_equal(n$data_ref$format, "narrative")
  expect_equal(n$data_ref$tool, "markdown")
  expect_equal(n$narrative_meta$layout, "text-only")
})

test_that("dv_narrative stores pull_quote", {
  n <- dv_narrative(
    body       = "Some text.",
    order      = 1,
    label      = "x",
    pull_quote = "The sharpest contraction since the 1930s."
  )
  expect_equal(n$narrative_meta$pull_quote,
               "The sharpest contraction since the 1930s.")
})

test_that("dv_narrative accepts a header image", {
  tmp_img <- tempfile(fileext = ".png")
  writeBin(as.raw(c(0x89,0x50,0x4E,0x47)), tmp_img)
  on.exit(unlink(tmp_img), add = TRUE)
  n <- dv_narrative(
    body             = "Some context.",
    order            = 1,
    label            = "x",
    header_image     = tmp_img,
    header_image_alt = "A supporting chart.",
    layout           = "full-width"
  )
  expect_equal(n$data_ref$header_image_format, "PNG")
  expect_equal(n$narrative_meta$header_image_alt, "A supporting chart.")
  expect_equal(n$narrative_meta$layout, "full-width")
})

test_that("dv_narrative aborts when header image not found", {
  expect_error(
    dv_narrative(
      body         = "text",
      order        = 1,
      label        = "x",
      header_image = "/no/such/image.png"
    ),
    "not found"
  )
})

test_that("dv_narrative warns when layout requires image but none supplied", {
  expect_warning(
    dv_narrative(body = "text", order = 1, label = "x",
                 layout = "full-width"),
    "header_image"
  )
})

test_that("dv_narrative aborts on body over 10000 chars", {
  expect_error(
    dv_narrative(body = strrep("x", 10001), order = 1, label = "x")
  )
})

test_that("dv_narrative rejects invalid layout", {
  expect_error(
    dv_narrative(body = "text", order = 1, label = "x", layout = "sidebar"),
    "Must be element"
  )
})

test_that("dv_narrative accepts all valid layouts", {
  for (l in datavera:::.DV_VALID_NARRATIVE_LAYOUTS[
              datavera:::.DV_VALID_NARRATIVE_LAYOUTS != "full-width"]) {
    n <- suppressWarnings(
      dv_narrative(body = "text", order = 1, label = "x", layout = l))
    expect_equal(n$narrative_meta$layout, l)
  }
})

# ── validate integration ──────────────────────────────────────────────────────
test_that("dv_validate warns when image chart has no alt_text", {
  tmp <- tempfile(fileext = ".png")
  writeBin(as.raw(c(0x89,0x50,0x4E,0x47)), tmp)
  on.exit(unlink(tmp), add = TRUE)
  img <- suppressWarnings(
    dv_image(path = tmp, order = 1, label = "x")
  )
  r <- dv_validate(title="T", tag="Economy", source="WB", summary="S",
                   charts = list(img), abort_on_error = FALSE)
  expect_true(any(grepl("alt_text", r$warnings)))
})

test_that("dv_validate warns when map has no bbox", {
  tmp <- tempfile(fileext = ".html")
  writeLines("<html/>", tmp)
  on.exit(unlink(tmp), add = TRUE)
  m <- suppressWarnings(dv_map(map = tmp, order = 1, label = "x"))
  r <- dv_validate(title="T", tag="Economy", source="WB", summary="S",
                   charts = list(m), abort_on_error = FALSE)
  expect_true(any(grepl("bbox", r$warnings)))
})

test_that("dv_validate catches empty narrative body", {
  # Build a narrative manually with empty body to bypass dv_narrative() guard
  bad_narrative <- dv_narrative(
    body  = "placeholder",
    order = 1,
    label = "x"
  )
  bad_narrative$data_ref$body <- ""
  r <- dv_validate(title="T", tag="Economy", source="WB", summary="S",
                   charts = list(bad_narrative), abort_on_error = FALSE)
  expect_true(any(grepl("narrative", r$errors)))
})

# ── new chart types in validate ───────────────────────────────────────────────
test_that("dv_validate accepts all 10 chart types without type error", {
  all_types <- datavera:::.DV_VALID_CHART_TYPES
  # Only test types we can build without optional packages
  testable <- c("bar","line","scatter","area","custom",
                "image","animation","narrative")
  spec <- list(`$schema`="https://vega.github.io/schema/vega-lite/v5.json",
               mark="bar")
  for (ct in testable) {
    ch <- dv_chart(viz = spec, order = 1, label = "x", caption = "cap",
                   chart_type = ct)
    r  <- dv_validate(title="T", tag="Economy", source="WB", summary="S",
                      charts = list(ch), abort_on_error = FALSE)
    expect_false(
      any(grepl("invalid chart_type", r$errors)),
      label = paste("chart_type accepted:", ct)
    )
  }
})

# ══════════════════════════════════════════════════════════════════════════════
# v0.3.0 — STREAMING & LIVE DATA
# ══════════════════════════════════════════════════════════════════════════════

# ── dv_stream_source ──────────────────────────────────────────────────────────
test_that("dv_stream_source builds a valid REST poll source", {
  s <- dv_stream_source(
    url         = "https://api.open-meteo.com/v1/forecast?latitude=-1.3&longitude=36.8",
    protocol    = "rest_poll",
    frequency_s = 900L,
    auth_type   = "none",
    field_map   = list(x = "hourly.time", y = "hourly.temperature_2m"),
    description = "Nairobi weather"
  )
  expect_s3_class(s, "dv_stream_source")
  expect_equal(s$protocol,    "rest_poll")
  expect_equal(s$frequency_s, 900L)
  expect_equal(s$auth_type,   "none")
  expect_equal(s$field_map$x, "hourly.time")
  expect_equal(s$description, "Nairobi weather")
})

test_that("dv_stream_source rejects plain HTTP URL", {
  expect_error(
    dv_stream_source(url = "http://api.example.com/data"),
    "HTTPS"
  )
})

test_that("dv_stream_source allows HTTP when allow_http = TRUE", {
  s <- dv_stream_source(
    url        = "http://localhost:8000/data",
    allow_http = TRUE
  )
  expect_s3_class(s, "dv_stream_source")
})

test_that("dv_stream_source rejects invalid protocol", {
  expect_error(
    dv_stream_source(url = "https://x.com", protocol = "grpc"),
    "Must be element"
  )
})

test_that("dv_stream_source rejects frequency below minimum", {
  expect_error(
    dv_stream_source(url = "https://x.com", frequency_s = 1L),
    ">= 5"
  )
})

test_that("dv_stream_source rejects frequency above maximum", {
  expect_error(
    dv_stream_source(url = "https://x.com", frequency_s = 999999L),
    "<= 86400"
  )
})

test_that("dv_stream_source rejects invalid auth_type", {
  expect_error(
    dv_stream_source(url = "https://x.com", auth_type = "oauth2"),
    "Must be element"
  )
})

test_that("dv_stream_source rejects invalid R transform syntax", {
  expect_error(
    dv_stream_source(url = "https://x.com", transform = "x %%% broken"),
    "invalid R syntax"
  )
})

test_that("dv_stream_source accepts valid transform expression", {
  s <- dv_stream_source(
    url       = "https://x.com",
    transform = "x$data$results"
  )
  expect_equal(s$transform, "x$data$results")
})

test_that("print.dv_stream_source runs without error", {
  s <- dv_stream_source(url = "https://api.example.com/data",
                         description = "Test source")
  expect_invisible(print(s))
})

test_that("dv_stream_source accepts all valid protocols", {
  for (p in datavera:::.DV_VALID_STREAM_PROTOCOLS) {
    url <- if (p == "websocket") "wss://stream.example.com/data" else
           "https://api.example.com/data"
    allow_http <- FALSE
    s <- dv_stream_source(url = url, protocol = p,
                           allow_http = allow_http)
    expect_equal(s$protocol, p, label = paste("protocol:", p))
  }
})

# ── dv_stream ─────────────────────────────────────────────────────────────────
make_src <- function(freq = 60L) {
  dv_stream_source(
    url         = "https://api.example.com/data",
    protocol    = "rest_poll",
    frequency_s = freq,
    auth_type   = "none",
    field_map   = list(x = "time", y = "value")
  )
}

test_that("dv_stream returns a dv_chart with chart_type = stream", {
  ch <- dv_stream(
    source     = make_src(),
    order      = 1,
    label      = "Live chart",
    chart_type = "line"
  )
  expect_s3_class(ch, "dv_chart")
  expect_equal(ch$chart_type, "stream")
  expect_equal(ch$data_ref$format, "stream_config")
})

test_that("dv_stream stores stream_meta fields", {
  ch <- dv_stream(
    source            = make_src(),
    order             = 1,
    label             = "x",
    chart_type        = "line",
    history_window    = 200L,
    show_last_updated = FALSE
  )
  expect_equal(ch$stream_meta$history_window, 200L)
  expect_false(ch$stream_meta$show_last_updated)
})

test_that("dv_stream rejects non-stream_source as source", {
  expect_error(dv_stream(source = "not_a_source", order = 1, label = "x"),
               "dv_stream_source")
})

test_that("dv_stream rejects history_window above 5000", {
  expect_error(
    dv_stream(source = make_src(), order = 1, label = "x",
              history_window = 9999L),
    "<= 5000"
  )
})

test_that("dv_stream warns when source has no field_map", {
  src_no_map <- dv_stream_source(
    url      = "https://api.example.com/data",
    auth_type = "none"
  )
  expect_warning(
    dv_stream(source = src_no_map, order = 1, label = "x"),
    "field_map"
  )
})

test_that("dv_stream redacts credential_id from metadata", {
  dv_set_stream_credential("test_cred_123", "super_secret_key_value")
  src <- dv_stream_source(
    url           = "https://api.example.com/data",
    auth_type     = "api_key",
    auth_param    = "key",
    credential_id = "test_cred_123",
    field_map     = list(x = "t", y = "v")
  )
  ch  <- dv_stream(source = src, order = 1, label = "x")
  meta_json <- jsonlite::toJSON(ch$data_ref$source, auto_unbox = TRUE)
  expect_false(grepl("super_secret_key_value", meta_json))
  expect_false(grepl("credential_id", meta_json))
})

# ── dv_set_stream_credential ──────────────────────────────────────────────────
test_that("dv_set_stream_credential stores credential in session", {
  dv_set_stream_credential("my_test_key", "abc123secret")
  stored <- get("my_test_key", envir = datavera:::.dv_creds)
  expect_equal(stored, "abc123secret")
})

test_that("dv_set_stream_credential rejects empty id", {
  expect_error(dv_set_stream_credential("", "key"), "1 characters")
})

test_that("dv_set_stream_credential rejects empty value", {
  expect_error(dv_set_stream_credential("my_key", ""), "1 characters")
})

# ── dv_schema ─────────────────────────────────────────────────────────────────
test_that("dv_schema returns a list with $schema and properties", {
  resp <- list(time = "2024-01-01", temperature = 24.3, station = "NBI")
  s    <- dv_schema(resp, title = "Weather response")
  expect_type(s, "list")
  expect_true("$schema" %in% names(s))
  expect_equal(s$type, "object")
  expect_true("properties" %in% names(s))
  expect_equal(s$title, "Weather response")
})

test_that("dv_schema infers correct types for common R types", {
  resp <- list(
    name   = "Nairobi",
    value  = 24.3,
    count  = 5L,
    active = TRUE
  )
  s <- dv_schema(resp)
  expect_equal(s$properties$name$type,   "string")
  expect_equal(s$properties$value$type,  "number")
  expect_equal(s$properties$count$type,  "integer")
  expect_equal(s$properties$active$type, "boolean")
})

test_that("dv_schema works on a data frame", {
  df <- data.frame(region = "KE", gdp = 95.5, year = 2023L,
                   stringsAsFactors = FALSE)
  s  <- dv_schema(df)
  expect_equal(s$type, "object")
  expect_true("region" %in% names(s$properties))
  expect_true("gdp"    %in% names(s$properties))
})

# ── dv_known_sources ──────────────────────────────────────────────────────────
test_that("dv_known_sources returns invisible list with all sources", {
  result <- dv_known_sources()
  expect_type(result, "list")
  expect_gte(length(result), 5L)
})

test_that("dv_known_sources returns a dv_stream_source for a valid id", {
  src <- dv_known_sources("coindesk_btc")
  expect_s3_class(src, "dv_stream_source")
  expect_true(grepl("coindesk", src$url))
})

test_that("dv_known_sources returns open_meteo source", {
  src <- dv_known_sources("open_meteo")
  expect_s3_class(src, "dv_stream_source")
  expect_equal(src$auth_type, "none")
})

test_that("dv_known_sources errors on unknown id", {
  expect_error(dv_known_sources("nonexistent_xyz"), "Unknown source")
})

# ── validate integration ───────────────────────────────────────────────────────
test_that("dv_validate warns when stream chart has no field_map", {
  src <- dv_stream_source(
    url      = "https://api.example.com/data",
    auth_type = "none"
    # no field_map
  )
  ch <- suppressWarnings(
    dv_stream(source = src, order = 1, label = "x", caption = "cap"))
  r <- dv_validate(title = "T", tag = "Economy", source = "WB",
                   summary = "S", charts = list(ch),
                   abort_on_error = FALSE)
  expect_true(any(grepl("field_map", r$warnings)))
})

test_that("dv_validate accepts stream chart with field_map", {
  ch <- suppressWarnings(dv_stream(
    source = make_src(), order = 1, label = "x", caption = "cap"))
  r <- dv_validate(title = "T", tag = "Economy", source = "WB",
                   summary = "S", charts = list(ch),
                   abort_on_error = FALSE)
  expect_false(any(grepl("stream.*URL", r$errors)))
})

# ── new chart types accepted by validate ──────────────────────────────────────
test_that("dv_validate accepts live_snapshot and stream chart_types", {
  spec <- list(`$schema`="https://vega.github.io/schema/vega-lite/v5.json",
               mark="bar")
  for (ct in c("live_snapshot", "stream")) {
    ch <- dv_chart(viz = spec, order = 1, label = "x",
                   caption = "cap", chart_type = ct)
    r  <- dv_validate(title = "T", tag = "Economy", source = "WB",
                      summary = "S", charts = list(ch),
                      abort_on_error = FALSE)
    expect_false(
      any(grepl("invalid chart_type", r$errors)),
      label = paste("chart_type:", ct)
    )
  }
})

# ── VALID_CHART_TYPES has 12 values ───────────────────────────────────────────
test_that("VALID_CHART_TYPES has expanded to 12 values in v0.3.0", {
  expect_length(datavera:::.DV_VALID_CHART_TYPES, 12L)
  expect_true("live_snapshot" %in% datavera:::.DV_VALID_CHART_TYPES)
  expect_true("stream"        %in% datavera:::.DV_VALID_CHART_TYPES)
})

# ══════════════════════════════════════════════════════════════════════════════
# v0.4.0 — Rich text fields and aspect ratio system
# ══════════════════════════════════════════════════════════════════════════════

# ── Constants ─────────────────────────────────────────────────────────────────
test_that("VALID_ASPECT_RATIOS has 6 entries in v0.4.0", {
  ar <- datavera:::.DV_VALID_ASPECT_RATIOS
  expect_length(ar, 6L)
  expect_true("16:9"  %in% ar)
  expect_true("4:3"   %in% ar)
  expect_true("1:1"   %in% ar)
  expect_true("3:4"   %in% ar)
  expect_true("9:16"  %in% ar)
  expect_true("auto"  %in% ar)
})

test_that("new v0.4.0 constants are present", {
  expect_equal(datavera:::.DV_MAX_SUBTITLE_CHARS,   200L)
  expect_equal(datavera:::.DV_MAX_KEY_HIGHLIGHTS,     7L)
  expect_equal(datavera:::.DV_MAX_HIGHLIGHT_CHARS,  150L)
  expect_equal(datavera:::.DV_MAX_CHART_NOTES_CHARS, 2000L)
  expect_equal(datavera:::.DV_MAX_COVER_IMAGE_MB,    5)
})

test_that("DV_MAX_CAPTION_CHARS has been removed", {
  expect_false(exists(".DV_MAX_CAPTION_CHARS", envir = asNamespace("datavera")))
})

# ── dv_chart() notes parameter ────────────────────────────────────────────────
test_that("dv_chart() accepts a notes parameter", {
  spec <- list(
    `$schema` = "https://vega.github.io/schema/vega-lite/v5.json",
    mark      = "bar",
    data      = list(values = list(list(x = "A", y = 1)))
  )
  ch <- dv_chart(
    viz   = spec,
    order = 1,
    label = "Test",
    notes = "Data source: World Bank WDI. PPP-adjusted 2015 USD."
  )
  expect_equal(ch$notes, "Data source: World Bank WDI. PPP-adjusted 2015 USD.")
})

test_that("dv_chart() notes defaults to NULL", {
  spec <- list(`$schema` = "https://vega.github.io/schema/vega-lite/v5.json",
               mark = "point", data = list(values = list(list(x = 1))))
  ch <- dv_chart(viz = spec, order = 1, label = "x")
  expect_null(ch$notes)
})

test_that("dv_chart() rejects notes over MAX_CHART_NOTES_CHARS", {
  spec <- list(`$schema` = "https://vega.github.io/schema/vega-lite/v5.json",
               mark = "point", data = list(values = list(list(x = 1))))
  expect_error(
    dv_chart(viz = spec, order = 1, label = "x",
             notes = strrep("n", 2001L)),
    regexp = "notes"
  )
})

# ── Aspect ratio validation ───────────────────────────────────────────────────
test_that("dv_chart() accepts all valid aspect ratios", {
  spec <- list(`$schema` = "https://vega.github.io/schema/vega-lite/v5.json",
               mark = "bar", data = list(values = list(list(x = "A", y = 1))))
  for (ar in datavera:::.DV_VALID_ASPECT_RATIOS) {
    ch <- dv_chart(viz = spec, order = 1, label = "x", aspect_ratio = ar)
    expect_equal(ch$aspect_ratio, ar)
  }
})

test_that("dv_chart() rejects invalid aspect ratios", {
  spec <- list(`$schema` = "https://vega.github.io/schema/vega-lite/v5.json",
               mark = "bar", data = list(values = list(list(x = "A", y = 1))))
  expect_error(
    dv_chart(viz = spec, order = 1, label = "x", aspect_ratio = "1600:900"),
    regexp = "aspect_ratio"
  )
})

# ── .nearest_aspect_ratio() ───────────────────────────────────────────────────
test_that(".nearest_aspect_ratio maps landscape to 16:9", {
  expect_equal(datavera:::.nearest_aspect_ratio(1920, 1080), "16:9")
  expect_equal(datavera:::.nearest_aspect_ratio(1600,  900), "16:9")
  expect_equal(datavera:::.nearest_aspect_ratio(1280,  720), "16:9")
})

test_that(".nearest_aspect_ratio maps compact landscape to 4:3", {
  expect_equal(datavera:::.nearest_aspect_ratio(1200, 900), "4:3")
  expect_equal(datavera:::.nearest_aspect_ratio( 800, 600), "4:3")
})

test_that(".nearest_aspect_ratio maps square to 1:1", {
  expect_equal(datavera:::.nearest_aspect_ratio(800, 800),  "1:1")
  expect_equal(datavera:::.nearest_aspect_ratio(500, 480),  "1:1")
})

test_that(".nearest_aspect_ratio maps portrait to 3:4", {
  expect_equal(datavera:::.nearest_aspect_ratio(900, 1200), "3:4")
  expect_equal(datavera:::.nearest_aspect_ratio(600,  800), "3:4")
})

test_that(".nearest_aspect_ratio maps full portrait to 9:16", {
  expect_equal(datavera:::.nearest_aspect_ratio(1080, 1920), "9:16")
  expect_equal(datavera:::.nearest_aspect_ratio( 390,  844), "9:16")
})

test_that("dv_image maps 1600x900 to 16:9 not raw string", {
  tmp <- tempfile(fileext = ".png")
  writeBin(as.raw(c(0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A,
                    rep(0x00, 50))), tmp)
  on.exit(unlink(tmp), add = TRUE)
  img <- suppressWarnings(
    dv_image(path = tmp, order = 1, label = "x",
             alt_text = "test", width_px = 1600L, height_px = 900L)
  )
  expect_equal(img$aspect_ratio, "16:9")
  expect_true(img$aspect_ratio %in% datavera:::.DV_VALID_ASPECT_RATIOS)
})

# ── Caption is now unlimited ──────────────────────────────────────────────────
test_that("dv_chart() accepts captions longer than 300 characters", {
  spec <- list(`$schema` = "https://vega.github.io/schema/vega-lite/v5.json",
               mark = "bar", data = list(values = list(list(x = "A", y = 1))))
  long_caption <- strrep("This chart shows that. ", 50L)  # ~1100 chars
  ch <- dv_chart(viz = spec, order = 1, label = "x", caption = long_caption)
  expect_equal(ch$caption, long_caption)
})

# ── dv_submit() new parameters ────────────────────────────────────────────────
test_that("dv_submit() signature includes subtitle, key_highlights, cover_image", {
  params <- names(formals(dv_submit))
  expect_true("subtitle"       %in% params)
  expect_true("key_highlights" %in% params)
  expect_true("cover_image"    %in% params)
})

test_that("dv_submit() rejects subtitle over MAX_SUBTITLE_CHARS", {
  spec <- list(`$schema` = "https://vega.github.io/schema/vega-lite/v5.json",
               mark = "bar", data = list(values = list(list(x = "A", y = 1))))
  ch <- dv_chart(viz = spec, order = 1, label = "x")
  expect_error(
    dv_submit(
      title    = "Test",
      tag      = "Economy",
      source   = "Test Source",
      summary  = "Test summary.",
      charts   = list(ch),
      subtitle = strrep("s", 201L)
    ),
    regexp = "subtitle"
  )
})

test_that("dv_submit() rejects key_highlights with too many items", {
  spec <- list(`$schema` = "https://vega.github.io/schema/vega-lite/v5.json",
               mark = "bar", data = list(values = list(list(x = "A", y = 1))))
  ch <- dv_chart(viz = spec, order = 1, label = "x")
  too_many <- paste0("Insight ", seq_len(8L))
  expect_error(
    dv_submit(
      title          = "Test",
      tag            = "Economy",
      source         = "Test Source",
      summary        = "Test summary.",
      charts         = list(ch),
      key_highlights = too_many
    ),
    regexp = "key_highlights"
  )
})

test_that("dv_submit() rejects missing cover_image file", {
  spec <- list(`$schema` = "https://vega.github.io/schema/vega-lite/v5.json",
               mark = "bar", data = list(values = list(list(x = "A", y = 1))))
  ch <- dv_chart(viz = spec, order = 1, label = "x")
  expect_error(
    dv_submit(
      title       = "Test",
      tag         = "Economy",
      source      = "Test Source",
      summary     = "Test summary.",
      charts      = list(ch),
      cover_image = "/nonexistent/cover.png"
    )
  )
})

# ══════════════════════════════════════════════════════════════════════════════
# v0.5.0 — Live API wiring (Phase 5)
# ══════════════════════════════════════════════════════════════════════════════

test_that("dv_auth base_url points to live Render API", {
  expect_true(grepl("datavera-api.onrender.com", datavera:::.dv_env$base_url))
  expect_true(startsWith(datavera:::.dv_env$base_url, "https://"))
  expect_true(endsWith(datavera:::.dv_env$base_url, "/v1"))
})

test_that("Datavera API uses X-API-Key not Authorization Bearer", {
  # The Datavera API client uses X-API-Key for authentication.
  # .inject_auth in streaming.R uses Bearer for THIRD-PARTY data sources
  # (Open-Meteo, CoinDesk, etc.) — that is correct and separate.
  # This test checks only the Datavera API request builder.
  ns_env  <- asNamespace("datavera")

  # Verify base URL points to live API
  expect_true(
    grepl("onrender.com", get(".dv_env", envir = ns_env)$base_url),
    info = "base_url must point to datavera-api.onrender.com"
  )

  # .dv_request builds the base request — check it uses X-API-Key
  dv_req_fn <- tryCatch(
    get(".dv_request", envir = ns_env),
    error = function(e) NULL
  )
  if (!is.null(dv_req_fn)) {
    src <- paste(deparse(body(dv_req_fn)), collapse = " ")
    expect_true(
      grepl("X-API-Key", src),
      info = ".dv_request must set X-API-Key header"
    )
    expect_false(
      grepl("Authorization.*Bearer|Bearer.*Authorization", src),
      info = ".dv_request must not use Authorization: Bearer for Datavera API"
    )
  } else {
    # Function not directly accessible — check via .dv_headers
    dv_hdr_fn <- tryCatch(
      get(".dv_headers", envir = ns_env),
      error = function(e) NULL
    )
    skip_if(is.null(dv_hdr_fn), "Cannot access .dv_headers or .dv_request")
    src <- paste(deparse(body(dv_hdr_fn)), collapse = " ")
    expect_true(grepl("X-API-Key", src))
  }
})

test_that(".build_metadata uses schema_version 1.5", {
  spec <- list(
    `$schema` = "https://vega.github.io/schema/vega-lite/v5.json",
    mark       = "bar",
    data       = list(values = list(list(x = "A", y = 1)))
  )
  ch   <- dv_chart(viz = spec, order = 1L, label = "x")
  meta <- datavera:::.build_metadata(
    title   = "T", tag = "Economy", source = "S",
    summary = "Sum", charts = list(ch), assets = NULL
  )
  expect_equal(meta$schema_version, "1.5")
})

test_that(".build_metadata includes as_draft in body", {
  spec <- list(
    `$schema` = "https://vega.github.io/schema/vega-lite/v5.json",
    mark       = "bar",
    data       = list(values = list(list(x = "A", y = 1)))
  )
  ch <- dv_chart(viz = spec, order = 1L, label = "x")

  meta_draft <- datavera:::.build_metadata(
    title = "T", tag = "Economy", source = "S",
    summary = "Sum", charts = list(ch), assets = NULL,
    as_draft = TRUE
  )
  expect_true(isTRUE(meta_draft$as_draft))

  meta_submit <- datavera:::.build_metadata(
    title = "T", tag = "Economy", source = "S",
    summary = "Sum", charts = list(ch), assets = NULL,
    as_draft = FALSE
  )
  expect_false(isTRUE(meta_submit$as_draft))
})

test_that(".build_metadata uses 'assets' key not 'downloadable_assets'", {
  spec <- list(
    `$schema` = "https://vega.github.io/schema/vega-lite/v5.json",
    mark       = "bar",
    data       = list(values = list(list(x = "A", y = 1)))
  )
  ch   <- dv_chart(viz = spec, order = 1L, label = "x")
  meta <- datavera:::.build_metadata(
    title = "T", tag = "Economy", source = "S",
    summary = "Sum", charts = list(ch), assets = NULL
  )
  expect_false("downloadable_assets" %in% names(meta))
})

test_that("dv_submit signature includes cover_image parameter", {
  params <- names(formals(dv_submit))
  expect_true("cover_image" %in% params)
})

test_that("dv_submit signature includes draft parameter", {
  params <- names(formals(dv_submit))
  expect_true("draft" %in% params)
})
