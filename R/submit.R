# ── datavera/R/submit.R ───────────────────────────────────────────────────────
# Dataset submission and full lifecycle management.
# ─────────────────────────────────────────────────────────────────────────────

# ══════════════════════════════════════════════════════════════════════════════
# SUBMIT / DRAFT
# ══════════════════════════════════════════════════════════════════════════════

#' Submit a dataset to Datavera
#'
#' @description
#' Validates, packages, and submits a complete dataset to the Datavera
#' platform.  The dataset enters `pending_review` status and will appear
#' publicly after moderation.
#'
#' [dv_submit()] runs [dv_validate()] automatically before making any network
#' call.  If validation fails the function aborts with clear error messages
#' and **no data is sent**.
#'
#' Set `draft = TRUE` (or use the shortcut [dv_draft()]) to save the dataset
#' without entering the moderation queue.
#'
#' @param title `character(1)`. Dataset title.  Max 100 characters.
#' @param tag `character(1)`. Primary category.  See [dv_tags()].
#' @param source `character(1)`. Plain-text description of the data source,
#'   e.g. `"World Bank Open Data · 2024"`.
#' @param summary `character(1)`. Short summary shown as the dataset preview.
#'   Max 400 characters.
#' @param charts `list`. One or more `dv_chart` objects built with [dv_chart()].
#'   Min 1, max 12.
#' @param analysis `character(1)` or `NULL`. Full editorial write-up shown in
#'   the expanded view.  Markdown is supported.  Max 5,000 characters.
#'   Strongly recommended — improves quality score and feed ranking.
#' @param key_finding `character(1)` or `NULL`. The single most important
#'   insight.  Used in social sharing cards.  Max 200 characters.
#' @param methodology `character(1)` or `NULL`. How the data was collected or
#'   processed.
#' @param tags `character` or `NULL`. Additional topic tags.  Max 8.
#' @param source_url `character(1)` or `NULL`. Direct URL to the upstream
#'   dataset or report.
#' @param geo_scope `character(1)` or `NULL`. Geographic coverage, e.g.
#'   `"Global"`, `"Sub-Saharan Africa"`, `"Kenya"`.
#' @param time_period `character(1)` or `NULL`. Human-readable time range,
#'   e.g. `"2010–2024"`, `"Q1 2023"`.
#' @param language `character(1)`. ISO 639-1 language code.  Default `"en"`.
#' @param license `character(1)`. One of `"CC-BY-4.0"`, `"CC-BY-SA-4.0"`,
#'   `"CC0"`, `"ODbL"`, `"Custom"`.  Default `"CC-BY-4.0"`.
#' @param visibility `character(1)`. One of `"public"`, `"unlisted"`,
#'   `"private"`.  Default `"public"`.
#' @param access_tier `character(1)`. Content access tier.
#'   `"free"` — all users including anonymous visitors (default).
#'   `"subscription"` — users subscribed to the creator's channel.
#'   `"private"` — creator only.
#'   See [dv_tags()] for usage.  Default `"free"`.
#' @param author_affiliation `character(1)` or `NULL`. Institutional or
#'   organisational affiliation.
#' @param citation `character(1)` or `NULL`. Preferred citation string.
#'   Auto-generated from metadata if omitted.
#' @param funding `character(1)` or `NULL`. Funding sources that supported
#'   data collection or analysis.
#' @param data_collection_period `character(1)` or `NULL`. When the raw data
#'   was collected (distinct from `time_period` which is the range shown).
#' @param data_collection_method `character(1)` or `NULL`. How the data was
#'   gathered, e.g. `"Household survey"`, `"World Bank API"`.
#' @param instruments `character` or `NULL`. Tools or instruments used, e.g.
#'   `c("ODK Collect", "Garmin GPS")`.
#' @param source_formats `character` or `NULL`. Original file formats of the
#'   raw data, e.g. `c("CSV", "Shapefile")`.
#' @param codebook_url `character(1)` or `NULL`. URL to a codebook or data
#'   dictionary defining variables and units.
#' @param qa_procedure `character(1)` or `NULL`. How data quality was
#'   verified, e.g. `"Cross-validated against IMF WEO"`.
#' @param caveats `character(1)` or `NULL`. Known limitations or things users
#'   should be aware of.
#' @param related_publications `character` or `NULL`. DOIs or URLs of papers
#'   that use or cite this dataset.
#' @param further_reading `character` or `NULL`. URLs of related articles or
#'   reports.
#' @param assets `list` or `NULL`. Optional `dv_asset` objects built with
#'   [dv_asset()].  Each asset is a downloadable file (CSV, PDF, ZIP, etc.)
#'   with its own access control and optional price.
#' @param content_warning `character(1)` or `NULL`. Flag sensitive content,
#'   e.g. `"graphic health data"`, `"politically sensitive"`.
#' @param draft `logical(1)`. If `TRUE`, save as a draft without entering
#'   the moderation queue.  Default `FALSE`.  Shortcut: [dv_draft()].
#' @param api_key `character(1)` or `NULL`. Explicit API key for this call.
#'   If `NULL` (default), uses the key from [dv_auth()] or
#'   [dv_set_api_key()].
#'
#' @return Invisibly returns the API response as a named list, including:
#'   - `$dataset_id` — the new dataset's permanent ID (e.g. `"ds_abc123"`).
#'   - `$status` — initial lifecycle status (`"pending_review"` or `"draft"`).
#'
#' @seealso
#'   [dv_draft()] to save without submitting,
#'   [dv_update()] to patch fields after submission,
#'   [dv_status()] to check moderation progress,
#'   [dv_validate()] to validate without submitting.
#'
#' @export
#'
#' @examples
#' \dontrun{
#' library(datavera)
#' library(plotly)
#'
#' dv_auth()  # reads DATAVERA_API_KEY from ~/.Renviron
#'
#' fig <- plot_ly(economics, x = ~date, y = ~unemploy,
#'                type = "scatter", mode = "lines") |>
#'   layout(title = "US Unemployment 1967–2015")
#'
#' chart1 <- dv_chart(
#'   viz     = fig,
#'   order   = 1,
#'   label   = "US Unemployment 1967–2015",
#'   caption = "Thousands of unemployed persons. Source: ggplot2::economics."
#' )
#'
#' asset1 <- dv_asset(
#'   file       = "data/economics.csv",
#'   asset_type = "raw_data",
#'   label      = "Raw CSV",
#'   access     = "attribution"
#' )
#'
#' result <- dv_submit(
#'   title       = "US Economic Indicators 1967–2015",
#'   tag         = "Economy",
#'   source      = "ggplot2::economics dataset",
#'   summary     = "Long-term trends in US unemployment and personal savings.",
#'   analysis    = "The data shows cyclical unemployment peaking in recessions...",
#'   key_finding = "Unemployment peaked at 15.6M during the 2008 financial crisis.",
#'   charts      = list(chart1),
#'   assets      = list(asset1),
#'   license     = "CC0"
#' )
#'
#' cat("Submitted! Dataset ID:", result$dataset_id, "\n")
#' cat("Status:", result$status, "\n")
#' }
dv_submit <- function(
    title,
    tag,
    source,
    summary,
    charts,
    subtitle               = NULL,
    key_highlights         = NULL,
    cover_image            = NULL,
    analysis               = NULL,
    key_finding            = NULL,
    methodology            = NULL,
    tags                   = NULL,
    source_url             = NULL,
    geo_scope              = NULL,
    time_period            = NULL,
    language               = "en",
    license                = "CC-BY-4.0",
    visibility             = "public",
    access_tier            = "free",
    author_affiliation     = NULL,
    citation               = NULL,
    funding                = NULL,
    data_collection_period = NULL,
    data_collection_method = NULL,
    instruments            = NULL,
    source_formats         = NULL,
    codebook_url           = NULL,
    qa_procedure           = NULL,
    caveats                = NULL,
    related_publications   = NULL,
    further_reading        = NULL,
    assets                 = NULL,
    content_warning        = NULL,
    draft                  = FALSE,
    api_key                = NULL
) {
  if (!is.null(api_key)) dv_set_api_key(api_key)

  # ── Validate v0.4.0 fields ─────────────────────────────────────────────
  # ── Validate access_tier ──────────────────────────────────────────────────
  checkmate::assert_choice(access_tier,
    choices = c("free", "subscription", "private"))

  if (!is.null(subtitle)) {
    checkmate::assert_string(subtitle, min.chars = 0)
    if (nchar(subtitle) > .DV_MAX_SUBTITLE_CHARS)
      stop(sprintf("subtitle is too long (%d chars). Hard limit: %d.",
                   nchar(subtitle), .DV_MAX_SUBTITLE_CHARS))
    if (nchar(subtitle) > .DV_SOFT_MAX_SUBTITLE_CHARS)
      cli::cli_alert_warning(sprintf(
        "subtitle is %d chars (soft limit %d). Consider trimming.",
        nchar(subtitle), .DV_SOFT_MAX_SUBTITLE_CHARS))
  }

  if (!is.null(key_highlights)) {
    checkmate::assert_character(key_highlights, min.len = 1)
    if (length(key_highlights) > .DV_SOFT_MAX_KEY_HIGHLIGHTS)
      cli::cli_alert_warning(sprintf(
        "key_highlights has %d items (soft limit %d).",
        length(key_highlights), .DV_SOFT_MAX_KEY_HIGHLIGHTS))
    purrr::walk2(seq_along(key_highlights), key_highlights, function(i, h) {
      if (nchar(h) > .DV_SOFT_MAX_HIGHLIGHT_CHARS)
        cli::cli_alert_warning(sprintf(
          "key_highlights[[%d]] is %d chars (soft limit %d).",
          i, nchar(h), .DV_SOFT_MAX_HIGHLIGHT_CHARS))
    })
  }

  if (!is.null(cover_image)) {
    checkmate::assert_file_exists(cover_image)
    size_mb <- file.size(cover_image) / 1e6
    if (size_mb > .DV_MAX_COVER_IMAGE_MB)
      stop(sprintf(
        "cover_image is too large (%.1f MB). Max %.0f MB.",
        size_mb, .DV_MAX_COVER_IMAGE_MB
      ))
    ext <- tolower(tools::file_ext(cover_image))
    if (!ext %in% c("png", "jpg", "jpeg", "webp"))
      stop("cover_image must be PNG, JPEG, or WebP.")
  }

  dv_validate(
    title = title, tag = tag, source = source, summary = summary,
    charts = charts, assets = assets, license = license,
    analysis = analysis, visibility = visibility
  )

  # Pass key_highlights as a plain R character vector.
  # httr2::req_body_json will serialise it as a JSON array ["H1","H2","H3"].
  # The API's DatasetCreate schema accepts list[str] | str | None.
  kh_json <- key_highlights  # no serialisation needed — httr2 handles it

  meta <- .build_metadata(
    title = title, tag = tag, source = source, summary = summary,
    subtitle = subtitle, key_highlights = kh_json,
    analysis = analysis, key_finding = key_finding,
    methodology = methodology, tags = tags, source_url = source_url,
    geo_scope = geo_scope, time_period = time_period, language = language,
    license = license, visibility = visibility,
    access_tier = access_tier,
    author_affiliation = author_affiliation, citation = citation,
    funding = funding, data_collection_period = data_collection_period,
    data_collection_method = data_collection_method,
    instruments = instruments, source_formats = source_formats,
    codebook_url = codebook_url, qa_procedure = qa_procedure,
    caveats = caveats, related_publications = related_publications,
    further_reading = further_reading, content_warning = content_warning,
    charts = charts, assets = assets,
    as_draft = draft
  )

  action <- if (draft) "draft" else "submit"

  cli::cli_alert_info(glue::glue(
    "{if (draft) 'Saving draft' else 'Submitting'}: {title}"))

  # ── Step 1: POST metadata as pure JSON to create dataset + chart records ────
  req  <- .dv_request("/datasets") |>
    httr2::req_body_json(meta, auto_unbox = TRUE, null = "null")
  resp <- .dv_perform(req, action)

  # Unwrap the {status, data: {...}} envelope from the live API
  data_obj   <- if (!is.null(resp$data)) resp$data else resp
  dataset_id <- data_obj$id %||% data_obj$dataset_id
  api_status <- data_obj$status %||% "unknown"
  api_charts <- data_obj$charts %||% list()

  cli::cli_alert_success(glue::glue(
    "{if (draft) 'Draft saved' else 'Dataset submitted'}! ",
    "ID: {dataset_id}  Status: {api_status}  ",
    "Quality: {data_obj$quality_score %||% 0}"))

  # ── Step 2: Upload chart files ───────────────────────────────────────────────
  chart_id_map <- stats::setNames(
    sapply(api_charts, function(x) x[["id"]] %||% ""),
    as.character(sapply(api_charts, function(x) x[["order"]] %||% 0))
  )

  charts_with_files <- Filter(function(ch) {
    fp <- ch$data_ref$file_path
    !is.null(fp) && nzchar(fp) && file.exists(fp)
  }, charts)

  if (length(charts_with_files) > 0) {
    cli::cli_alert_info(glue::glue(
      "Uploading {length(charts_with_files)} chart file(s)..."))
    for (ch in charts_with_files) {
      chart_id <- chart_id_map[[as.character(ch$order)]]
      if (is.null(chart_id) || !nzchar(chart_id)) {
        cli::cli_alert_warning(glue::glue(
          "No API chart ID for order={ch$order} - skipping upload."))
        next
      }
      fp       <- ch$data_ref$file_path
      filename <- basename(fp)
      up_req   <- .dv_request(
        glue::glue("/datasets/{dataset_id}/charts/{chart_id}/upload")
      ) |>
        httr2::req_body_multipart(
          file = curl::form_file(fp, type = "application/octet-stream")
        )
      .dv_perform(up_req, glue::glue("upload chart {ch$order}"))
      cli::cli_alert_success(glue::glue("Chart {ch$order} uploaded: {filename}"))
    }
  }

  # ── Step 3: Upload cover image ───────────────────────────────────────────────
  if (!is.null(cover_image) && file.exists(cover_image)) {
    cli::cli_alert_info("Uploading cover image...")
    ext  <- tolower(tools::file_ext(cover_image))
    mime <- switch(ext,
      png  = "image/png",
      jpg  = "image/jpeg",
      jpeg = "image/jpeg",
      webp = "image/webp",
      "application/octet-stream"
    )
    cv_req <- .dv_request(
      glue::glue("/datasets/{dataset_id}/cover")
    ) |>
      httr2::req_body_multipart(
        file = curl::form_file(cover_image, type = mime)
      )
    .dv_perform(cv_req, "upload cover image")
    cli::cli_alert_success("Cover image uploaded.")
  }

  if (!draft)
    cli::cli_alert_info(
      "Your dataset is in review. You will be notified when it is published.")

  warnings_list  <- data_obj$warnings    %||% list()
  next_actions   <- data_obj$next_actions %||% list()

  if (length(warnings_list) > 0) {
    cli::cli_alert_warning(glue::glue(
      "{length(warnings_list)} advisory warning(s) from the server:"))
    for (w in warnings_list) cli::cli_alert_warning(w)
  }

  invisible(list(
    dataset_id    = dataset_id,
    status        = api_status,
    quality_score = data_obj$quality_score %||% 0L,
    dataset_url   = glue::glue("https://datavera.io/datasets/{dataset_id}"),
    warnings      = warnings_list,
    next_actions  = next_actions,
    raw           = data_obj
  ))
}


#' Save a dataset as a draft
#'
#' Shortcut for `dv_submit(..., draft = TRUE)`.  Saves the dataset to your
#' Datavera account in `draft` status without entering the moderation queue.
#' Use [dv_publish()] when you are ready to submit the draft.
#'
#' @inheritParams dv_submit
#'
#' @return Invisibly returns the API response list, including `$dataset_id`
#'   and `$status` (`"draft"`).
#'
#' @seealso [dv_submit()], [dv_publish()], [dv_update()]
#'
#' @export
#'
#' @examples
#' \dontrun{
#' draft_result <- dv_draft(
#'   title  = "Work in Progress",
#'   tag    = "Climate",
#'   source = "NOAA 2024",
#'   summary = "Draft — not ready to publish yet.",
#'   charts  = list(my_chart)
#' )
#' cat("Draft saved:", draft_result$dataset_id, "\n")
#' }
dv_draft <- function(...) dv_submit(..., draft = TRUE)


# ══════════════════════════════════════════════════════════════════════════════
# MODULAR UPDATES (PATCH)
# ══════════════════════════════════════════════════════════════════════════════

#' Partially update a dataset
#'
#' Performs a PATCH update on a dataset you own.  Only the fields you supply
#' are changed — all others remain exactly as they are.
#'
#' **Re-review trigger**: changes to `title`, `analysis`, `source`, or
#' `methodology` on a published dataset trigger a content re-review.  The
#' current published version stays live while the update is reviewed; if
#' rejected the previous version is restored automatically.  Changes to
#' `tags`, `visibility`, captions, or pricing do **not** trigger re-review.
#'
#' @param dataset_id `character(1)`. The dataset ID to update, e.g.
#'   `"ds_abc123"`.
#' @param ... Named fields to update.  Any writable dataset-level field from
#'   the schema (title, summary, analysis, tags, visibility, geo_scope, etc.).
#'
#' @return Invisibly returns the API response, including `$version` (the new
#'   version number) and `$status`.
#'
#' @seealso [dv_update_chart()], [dv_update_asset()], [dv_submit()]
#'
#' @export
#'
#' @examples
#' \dontrun{
#' # Update title and summary only:
#' dv_update("ds_abc123",
#'   title   = "GDP Growth by Region 2010–2024 (Revised)",
#'   summary = "Updated with 2024 Q4 figures."
#' )
#'
#' # Change visibility to unlisted:
#' dv_update("ds_abc123", visibility = "unlisted")
#' }
dv_update <- function(dataset_id, ...) {
  checkmate::assert_string(dataset_id, min.chars = 1)
  payload <- list(...)
  if (length(payload) == 0) {
    rlang::warn("No fields supplied to dv_update(). Nothing changed.")
    return(invisible(NULL))
  }
  cli::cli_alert_info(glue::glue(
    "Updating {dataset_id}: {paste(names(payload), collapse = ', ')}"))
  req  <- .dv_request(glue::glue("/datasets/{dataset_id}")) |>
    httr2::req_method("PATCH") |>
    httr2::req_body_json(payload)
  resp <- .dv_perform(req, "update")
  cli::cli_alert_success(glue::glue(
    "Updated. Version: {resp$version}  Status: {resp$status}"))
  invisible(resp)
}


#' Replace or update a single chart within a published dataset
#'
#' Modular chart update: replaces the visualisation file and/or metadata for
#' one chart without touching any other chart or dataset field.  On a
#' published dataset this triggers re-review for the updated chart only; the
#' other charts remain live.
#'
#' @param dataset_id `character(1)`. The dataset ID.
#' @param chart_id `character(1)`. The chart ID to update, e.g. `"ch_bar001"`.
#'   Retrieve chart IDs from [dv_status()].
#' @param viz New visualisation object or file path.  Accepts the same types
#'   as [dv_chart()].  Pass `NULL` to update metadata fields only.
#' @param ... Additional chart-level fields to update: `label`, `caption`,
#'   `chart_type`, `aspect_ratio`.
#'
#' @return Invisibly returns the API response.
#'
#' @seealso [dv_chart()], [dv_reorder_charts()], [dv_remove_chart()]
#'
#' @export
#'
#' @examples
#' \dontrun{
#' library(plotly)
#'
#' # Replace the visualisation with a new figure:
#' new_fig <- plot_ly(df_2024, x = ~region, y = ~gdp, type = "bar")
#' dv_update_chart("ds_abc123", "ch_bar001", viz = new_fig)
#'
#' # Update the caption only (no re-review):
#' dv_update_chart("ds_abc123", "ch_bar001",
#'   caption = "Updated caption with 2024 Q4 data.")
#' }
dv_update_chart <- function(dataset_id, chart_id, viz = NULL, ...) {
  checkmate::assert_string(dataset_id, min.chars = 1)
  checkmate::assert_string(chart_id,   min.chars = 1)
  payload <- list(...)
  files   <- list()
  if (!is.null(viz)) {
    data_ref <- .resolve_data_ref(viz)
    payload$data_ref <- data_ref
    if (!is.null(data_ref$file_path) && fs::file_exists(data_ref$file_path))
      files[["file"]] <- curl::form_file(data_ref$file_path)
  }
  cli::cli_alert_info(glue::glue(
    "Updating chart {chart_id} in dataset {dataset_id}"))
  req  <- .dv_request(
    glue::glue("/datasets/{dataset_id}/charts/{chart_id}")) |>
    httr2::req_method("PATCH") |>
    httr2::req_body_multipart(
      metadata = jsonlite::toJSON(payload, auto_unbox = TRUE),
      !!!files
    )
  resp <- .dv_perform(req, "update_chart")
  cli::cli_alert_success("Chart updated.")
  invisible(resp)
}


#' Reorder charts within a dataset
#'
#' Updates the display order of all charts in a dataset.  This change takes
#' effect immediately and does **not** trigger re-review.
#'
#' @param dataset_id `character(1)`. The dataset ID.
#' @param order `integer`. New order vector.  Must have the same length as
#'   the current number of charts.  For example, `c(2L, 1L, 3L)` swaps the
#'   first two charts.
#'
#' @return Invisibly returns the API response.
#'
#' @seealso [dv_update_chart()], [dv_remove_chart()]
#'
#' @export
#'
#' @examples
#' \dontrun{
#' # Swap the first two charts:
#' dv_reorder_charts("ds_abc123", order = c(2L, 1L, 3L))
#' }
dv_reorder_charts <- function(dataset_id, order) {
  checkmate::assert_string(dataset_id, min.chars = 1)
  checkmate::assert_integerish(order, min.len = 1)
  req  <- .dv_request(
    glue::glue("/datasets/{dataset_id}/charts/reorder")) |>
    httr2::req_method("PATCH") |>
    httr2::req_body_json(list(order = as.integer(order)))
  resp <- .dv_perform(req, "reorder_charts")
  cli::cli_alert_success("Charts reordered.")
  invisible(resp)
}


#' Remove a chart from a dataset
#'
#' Permanently removes one chart.  The dataset must retain at least one chart
#' after the removal; attempting to remove the last chart returns an error.
#'
#' @param dataset_id `character(1)`. The dataset ID.
#' @param chart_id `character(1)`. The chart ID to remove.
#'
#' @return Invisibly returns the API response.
#'
#' @seealso [dv_update_chart()], [dv_reorder_charts()]
#'
#' @export
#'
#' @examples
#' \dontrun{
#' dv_remove_chart("ds_abc123", "ch_bar001")
#' }
dv_remove_chart <- function(dataset_id, chart_id) {
  checkmate::assert_string(dataset_id, min.chars = 1)
  checkmate::assert_string(chart_id,   min.chars = 1)
  req  <- .dv_request(
    glue::glue("/datasets/{dataset_id}/charts/{chart_id}")) |>
    httr2::req_method("DELETE")
  resp <- .dv_perform(req, "remove_chart")
  cli::cli_alert_success(glue::glue("Chart {chart_id} removed."))
  invisible(resp)
}


#' Update a downloadable asset
#'
#' Changes the label, access level, or price of one downloadable asset.  This
#' change takes effect immediately and does **not** trigger re-review.
#'
#' @param dataset_id `character(1)`. The dataset ID.
#' @param asset_id `character(1)`. The asset ID to update, e.g. `"ast_zip001"`.
#' @param ... Fields to update.  Accepted fields: `label` (character),
#'   `access` (`"free"`, `"attribution"`, `"paid"`, `"restricted"`),
#'   `price_usd` (numeric ≥ 0.99), `currency` (`"USD"`, `"KES"`, `"EUR"`, `"GBP"`).
#'
#' @return Invisibly returns the API response.
#'
#' @seealso [dv_asset()], [dv_submit()]
#'
#' @export
#'
#' @examples
#' \dontrun{
#' # Reduce price:
#' dv_update_asset("ds_abc123", "ast_zip001", price_usd = 4.99)
#'
#' # Make free:
#' dv_update_asset("ds_abc123", "ast_csv001", access = "free")
#' }
dv_update_asset <- function(dataset_id, asset_id, ...) {
  checkmate::assert_string(dataset_id, min.chars = 1)
  checkmate::assert_string(asset_id,   min.chars = 1)
  payload <- list(...)
  req  <- .dv_request(
    glue::glue("/datasets/{dataset_id}/assets/{asset_id}")) |>
    httr2::req_method("PATCH") |>
    httr2::req_body_json(payload)
  resp <- .dv_perform(req, "update_asset")
  cli::cli_alert_success(glue::glue("Asset {asset_id} updated."))
  invisible(resp)
}


# ══════════════════════════════════════════════════════════════════════════════
# LIFECYCLE STATE TRANSITIONS
# ══════════════════════════════════════════════════════════════════════════════

#' Submit a draft dataset for moderation review
#'
#' Transitions a `draft` dataset to `pending_review`.  The dataset will appear
#' publicly after it passes moderation.
#'
#' @param dataset_id `character(1)`. The dataset ID.
#'
#' @return Invisibly returns the API response, including `$status`
#'   (`"pending_review"`).
#'
#' @seealso [dv_draft()], [dv_unpublish()], [dv_status()]
#'
#' @export
#'
#' @examples
#' \dontrun{
#' dv_publish("ds_abc123")
#' }
dv_publish <- function(dataset_id) {
  checkmate::assert_string(dataset_id, min.chars = 1)
  resp <- .dv_perform(
    .dv_request(glue::glue("/datasets/{dataset_id}/submit")) |>
      httr2::req_method("POST"),
    "publish")
  cli::cli_alert_success(glue::glue(
    "Submitted for review. Status: {resp$status}"))
  invisible(resp)
}


#' Unpublish a dataset
#'
#' Moves a published dataset back to `draft` status.  It is immediately
#' hidden from the public feed but all data is preserved.  Use [dv_publish()]
#' to resubmit.
#'
#' @param dataset_id `character(1)`. The dataset ID.
#'
#' @return Invisibly returns the API response.
#'
#' @seealso [dv_publish()], [dv_archive()]
#'
#' @export
#'
#' @examples
#' \dontrun{
#' dv_unpublish("ds_abc123")
#' }
dv_unpublish <- function(dataset_id) {
  checkmate::assert_string(dataset_id, min.chars = 1)
  resp <- .dv_perform(
    .dv_request(glue::glue("/datasets/{dataset_id}/unpublish")) |>
      httr2::req_method("POST"),
    "unpublish")
  cli::cli_alert_success("Dataset unpublished (status: draft).")
  invisible(resp)
}


#' Archive a dataset
#'
#' Hides a published dataset from the public feed while preserving its
#' permalink and all data.  Useful for retiring outdated datasets without
#' deleting them.  Reversible via [dv_unarchive()].
#'
#' @param dataset_id `character(1)`. The dataset ID.
#'
#' @return Invisibly returns the API response.
#'
#' @seealso [dv_unarchive()], [dv_delete()]
#'
#' @export
#'
#' @examples
#' \dontrun{
#' dv_archive("ds_abc123")
#' }
dv_archive <- function(dataset_id) {
  checkmate::assert_string(dataset_id, min.chars = 1)
  resp <- .dv_perform(
    .dv_request(glue::glue("/datasets/{dataset_id}/archive")) |>
      httr2::req_method("POST"),
    "archive")
  cli::cli_alert_success("Dataset archived.")
  invisible(resp)
}


#' Unarchive a dataset
#'
#' Restores an archived dataset to `published` status, making it visible on
#' the public feed again.
#'
#' @param dataset_id `character(1)`. The dataset ID.
#'
#' @return Invisibly returns the API response.
#'
#' @seealso [dv_archive()]
#'
#' @export
#'
#' @examples
#' \dontrun{
#' dv_unarchive("ds_abc123")
#' }
dv_unarchive <- function(dataset_id) {
  checkmate::assert_string(dataset_id, min.chars = 1)
  resp <- .dv_perform(
    .dv_request(glue::glue("/datasets/{dataset_id}/unarchive")) |>
      httr2::req_method("POST"),
    "unarchive")
  cli::cli_alert_success("Dataset unarchived (status: published).")
  invisible(resp)
}


#' Permanently delete a dataset
#'
#' Soft-deletes the dataset immediately.  All files are purged after a 30-day
#' grace period — this is **irreversible** after the grace period expires.
#'
#' A `confirm = TRUE` argument is required as a deliberate safety guard.
#' Datasets with pending payouts cannot be deleted until the payout clears.
#'
#' @param dataset_id `character(1)`. The dataset ID.
#' @param confirm `logical(1)`. Must be `TRUE` to proceed.  Prevents
#'   accidental deletion.
#'
#' @return Invisibly returns the API response.
#'
#' @seealso [dv_archive()] for a reversible alternative, [dv_unpublish()]
#'
#' @export
#'
#' @examples
#' \dontrun{
#' # Will abort with a clear error:
#' dv_delete("ds_abc123")
#'
#' # Must pass confirm = TRUE:
#' dv_delete("ds_abc123", confirm = TRUE)
#' }
dv_delete <- function(dataset_id, confirm = FALSE) {
  checkmate::assert_string(dataset_id, min.chars = 1)
  checkmate::assert_flag(confirm)
  if (!confirm) {
    rlang::abort(c(
      "Deletion requires explicit confirmation.",
      "i" = "Call dv_delete(dataset_id, confirm = TRUE) to proceed.",
      "i" = "Files are purged after 30 days. This is irreversible."
    ))
  }
  resp <- .dv_perform(
    .dv_request(glue::glue("/datasets/{dataset_id}")) |>
      httr2::req_method("DELETE"),
    "delete")
  cli::cli_alert_warning(glue::glue(
    "Dataset {dataset_id} deleted. Files purged in 30 days."))
  invisible(resp)
}


#' Appeal a moderation decision
#'
#' Submits an appeal when a dataset has been `rejected` or `suspended`.  You
#' may appeal once per dataset.  Datavera will review within 5 business days
#' and notify you by email.
#'
#' @param dataset_id `character(1)`. The dataset ID.
#' @param appeal_note `character(1)`. Your appeal statement explaining why the
#'   moderation decision should be reconsidered.  Max 2,000 characters.
#'   Be specific: reference the relevant schema fields you have corrected
#'   or clarify the data source.
#'
#' @return Invisibly returns the API response.
#'
#' @seealso [dv_status()] to check `rejection_reason` and `rejection_detail`
#'   before writing your appeal.
#'
#' @export
#'
#' @examples
#' \dontrun{
#' # Check why it was rejected first:
#' dv_status("ds_abc123")
#'
#' # Then appeal:
#' dv_appeal("ds_abc123",
#'   appeal_note = paste(
#'     "The data source is the official World Bank Open Data API.",
#'     "I have expanded the methodology field to clarify the PPP",
#'     "adjustment process and added the source URL."
#'   )
#' )
#' }
dv_appeal <- function(dataset_id, appeal_note) {
  checkmate::assert_string(dataset_id,  min.chars = 1)
  checkmate::assert_string(appeal_note, min.chars = 10, max.chars = 2000)
  req  <- .dv_request(
    glue::glue("/datasets/{dataset_id}/appeal")) |>
    httr2::req_method("POST") |>
    httr2::req_body_json(list(appeal_note = appeal_note))
  resp <- .dv_perform(req, "appeal")
  cli::cli_alert_success(
    "Appeal submitted. Datavera will review within 5 business days.")
  invisible(resp)
}


# ══════════════════════════════════════════════════════════════════════════════
# READ OPERATIONS
# ══════════════════════════════════════════════════════════════════════════════

#' Get the lifecycle status of a dataset
#'
#' Returns the current status, version, and any moderation feedback for a
#' dataset you own.
#'
#' @param dataset_id `character(1)`. The dataset ID.
#'
#' @return Invisibly returns a named list with fields including:
#'   - `$status` — current lifecycle status (e.g. `"published"`,
#'     `"pending_review"`, `"rejected"`).
#'   - `$version` — current version number.
#'   - `$rejection_reason` — structured rejection code if `status = "rejected"`.
#'   - `$rejection_detail` — human-readable rejection explanation.
#'   - `$appeal_status` — current appeal state if applicable.
#'
#' @seealso [dv_appeal()], [dv_dashboard()]
#'
#' @export
#'
#' @examples
#' \dontrun{
#' info <- dv_status("ds_abc123")
#' cat("Status:", info$status, "\n")
#'
#' if (!is.null(info$rejection_reason)) {
#'   cat("Rejected:", info$rejection_reason, "-", info$rejection_detail, "\n")
#' }
#' }
dv_status <- function(dataset_id) {
  checkmate::assert_string(dataset_id, min.chars = 1)
  resp <- .dv_perform(
    .dv_request(glue::glue("/datasets/{dataset_id}/status")),
    "status")
  cli::cli_h2(glue::glue("Dataset: {dataset_id}"))
  cli::cli_bullets(c(
    "*" = glue::glue("Status:  {resp$status}"),
    "*" = glue::glue("Version: {resp$version}"),
    "*" = if (!is.null(resp$rejection_reason))
            glue::glue(
              "Rejection: {resp$rejection_reason} — {resp$rejection_detail}")
          else "No rejection on record."
  ))
  invisible(resp)
}


#' Get creator dashboard stats for a dataset
#'
#' Returns engagement metrics and earnings for a dataset you own.  These
#' fields are **private to the creator** and are not visible to other users.
#'
#' @param dataset_id `character(1)`. The dataset ID.
#'
#' @return Invisibly returns a named list with fields including:
#'   - `$total_views`, `$unique_viewers` — view counts.
#'   - `$total_reactions`, `$total_comments`, `$total_shares` — engagement.
#'   - `$total_downloads` — total downloads across all assets.
#'   - `$download_revenue` — gross revenue from paid downloads (USD).
#'   - `$creator_earnings` — net earnings after platform fee (USD).
#'   - `$pending_payout` — earnings not yet paid out (USD).
#'   - `$quality_score` — platform-computed quality score 0.0–1.0.
#'
#' @seealso [dv_status()], [dv_update_asset()]
#'
#' @export
#'
#' @examples
#' \dontrun{
#' stats <- dv_dashboard("ds_abc123")
#'
#' cat(sprintf("Views:     %d\n", stats$total_views))
#' cat(sprintf("Downloads: %d\n", stats$total_downloads))
#' cat(sprintf("Earnings:  $%.2f\n", stats$creator_earnings))
#' }
dv_dashboard <- function(dataset_id) {
  checkmate::assert_string(dataset_id, min.chars = 1)
  resp <- .dv_perform(
    .dv_request(glue::glue("/datasets/{dataset_id}/dashboard")),
    "dashboard")

  cli::cli_h1(glue::glue("Creator Dashboard: {dataset_id}"))
  cli::cli_h2("Engagement")
  cli::cli_bullets(c(
    "*" = glue::glue("Views:          {resp$total_views    %||% 0}"),
    "*" = glue::glue("Unique viewers: {resp$unique_viewers %||% 0}"),
    "*" = glue::glue("Reactions:      {resp$total_reactions %||% 0}"),
    "*" = glue::glue("Comments:       {resp$total_comments  %||% 0}"),
    "*" = glue::glue("Shares:         {resp$total_shares    %||% 0}"),
    "*" = glue::glue("Downloads:      {resp$total_downloads %||% 0}")
  ))
  cli::cli_h2("Earnings (creator-only)")
  cli::cli_bullets(c(
    "*" = glue::glue("Gross revenue:  ${resp$download_revenue %||% 0}"),
    "*" = glue::glue("Your earnings:  ${resp$creator_earnings  %||% 0}"),
    "*" = glue::glue("Pending payout: ${resp$pending_payout    %||% 0}")
  ))
  invisible(resp)
}


# ══════════════════════════════════════════════════════════════════════════════
# INTERNAL PAYLOAD BUILDERS
# ══════════════════════════════════════════════════════════════════════════════

.build_metadata <- function(title, tag, source, summary, ...,
                             charts, assets, as_draft = FALSE) {
  extra <- list(...)

  charts_meta <- lapply(charts, function(ch) {
    ch_out   <- unclass(ch)          # strip S3 class so jsonlite can serialise
    dr       <- ch_out$data_ref
    if (!is.null(dr$file_path)) {
      dr$file_name    <- basename(dr$file_path)
      dr$file_path    <- NULL
    }
    ch_out$data_ref <- dr
    ch_out
  })

  assets_meta <- if (!is.null(assets) && length(assets) > 0) {
    lapply(assets, function(a) {
      a_out            <- unclass(a)  # strip S3 class so jsonlite can serialise
      a_out$file_name  <- basename(a$file_path)
      a_out$file_path  <- NULL
      a_out
    })
  } else NULL

  Filter(Negate(is.null), c(
    list(
      schema_version = "2.1",
      access_tier    = extra$access_tier %||% "free",
      as_draft       = as_draft,
      title          = title,
      tag            = tag,
      source         = source,
      summary        = summary,
      charts         = charts_meta,
      assets         = assets_meta
    ),
    extra[!names(extra) %in% "access_tier"]
  ))
}

.collect_files <- function(charts, assets) {
  files <- list()
  for (i in seq_along(charts)) {
    fp <- charts[[i]]$data_ref$file_path
    if (!is.null(fp) && nzchar(fp) && fs::file_exists(fp)) {
      files[[glue::glue("chart_file_{i}")]] <- curl::form_file(fp)
    }
  }
  if (!is.null(assets)) {
    for (i in seq_along(assets)) {
      fp <- assets[[i]]$file_path
      if (!is.null(fp) && nzchar(fp) && fs::file_exists(fp)) {
        files[[glue::glue("asset_file_{i}")]] <- curl::form_file(fp)
      }
    }
  }
  files
}
