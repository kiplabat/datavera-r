#' datavera: Submit and Manage Datasets on the Datavera Platform
#'
#' @description
#' The \pkg{datavera} package provides a complete R client for the
#' [Datavera](https://datavera.io) data visualisation platform.
#'
#' ## Typical workflow
#'
#' ```r
#' library(datavera)
#' library(plotly)
#'
#' # 1. Authenticate (set DATAVERA_API_KEY in ~/.Renviron)
#' dv_auth()
#'
#' # 2. Build a chart from any R visualisation object
#' fig <- plot_ly(mtcars, x = ~wt, y = ~mpg, type = "scatter", mode = "markers")
#' chart1 <- dv_chart(viz = fig, order = 1, label = "MPG vs Weight",
#'                    caption = "Each point is one car model.")
#'
#' # 3. Optionally attach a downloadable raw-data asset
#' asset1 <- dv_asset("data/mtcars.csv", "raw_data", "Raw CSV",
#'                    access = "attribution")
#'
#' # 4. Validate locally before sending anything to the API
#' dv_validate(title = "Motor Trend Car Road Tests",
#'             tag = "Tech", source = "Henderson & Velleman (1981)",
#'             summary = "Fuel consumption and design for 32 cars.",
#'             charts = list(chart1))
#'
#' # 5. Submit
#' result <- dv_submit(
#'   title   = "Motor Trend Car Road Tests",
#'   tag     = "Tech",
#'   source  = "Henderson & Velleman (1981)",
#'   summary = "Fuel consumption and design for 32 cars.",
#'   charts  = list(chart1),
#'   assets  = list(asset1)
#' )
#' ```
#'
#' ## Package structure
#'
#' | Family | Functions |
#' |--------|-----------|
#' | **Auth** | [dv_auth()], [dv_set_api_key()], [dv_get_api_key()] |
#' | **Build** | [dv_chart()], [dv_asset()], [dv_table()], [dv_image()], [dv_map()], [dv_animation()], [dv_narrative()] |
#' | **Table** | [dv_col()] |
#' | **Live data** | [dv_stream_source()], [dv_stream()], [dv_live_snapshot()], [dv_fetch()], [dv_preview_stream()], [dv_schema()], [dv_set_stream_credential()], [dv_known_sources()] |
#' | **Validate** | [dv_validate()] |
#' | **Submit** | [dv_submit()], [dv_draft()] |
#' | **Update** | [dv_update()], [dv_update_chart()], [dv_reorder_charts()], [dv_remove_chart()], [dv_update_asset()] |
#' | **Lifecycle** | [dv_publish()], [dv_unpublish()], [dv_archive()], [dv_unarchive()], [dv_delete()], [dv_appeal()] |
#' | **Read** | [dv_status()], [dv_dashboard()], [dv_tags()] |
#'
#' ## Authentication
#'
#' Obtain an API key at <https://datavera.io/settings/api> and store it in
#' `~/.Renviron`:
#'
#' ```
#' DATAVERA_API_KEY=dv_sk_yourkey123
#' ```
#'
#' Then call `dv_auth()` once per session. API keys are stored only in the
#' R session environment and are **never** written to disk, logged, or
#' included in error messages by this package.
#'
#' ## Security notes
#'
#' * All inputs are validated locally before any network call is made.
#' * HTTPS (TLS) is enforced for all API requests.
#' * File sizes are checked before upload (25 MB per chart, 100 MB per asset).
#' * The `confirm = TRUE` guard on [dv_delete()] prevents accidental deletion.
#' * Sensitive fields (API key, earnings) are never printed to the console.
#'
#' @keywords internal
"_PACKAGE"
