# ── datavera/R/templates.R ────────────────────────────────────────────────────
# Helper for copying the submission template to the user's working directory.
# ─────────────────────────────────────────────────────────────────────────────

#' Copy the Datavera submission template to your working directory
#'
#' @description
#' Copies the fully commented submission template script to a location of
#' your choice. The template covers every field, chart type, table option,
#' asset type, and lifecycle command available in v0.6.0.
#'
#' @param dest `character(1)` or `NULL`. Destination path for the copied file.
#'   Defaults to `datavera_submission_template_v0.6.0.R` in the current
#'   working directory.
#'
#' @return Invisibly returns the path to the copied file.
#'
#' @export
#'
#' @examples
#' \dontrun{
#' # Copy to current working directory
#' dv_template()
#'
#' # Copy to a specific path
#' dv_template("scripts/my_submission.R")
#' }
dv_template <- function(dest = NULL) {
  src <- system.file(
    "templates", "submission_template_v0.6.0.R",
    package = "datavera"
  )
  if (!nzchar(src)) {
    rlang::abort(c(
      "Template file not found inside the datavera package.",
      "i" = "Re-install: install.packages('datavera-r-0.6.0.tar.gz', repos = NULL, type = 'source')"
    ))
  }
  if (is.null(dest)) {
    dest <- file.path(getwd(), "datavera_submission_template_v0.6.0.R")
  }
  file.copy(src, dest, overwrite = TRUE)
  cli::cli_alert_success("Template copied to: {.path {normalizePath(dest)}}")
  invisible(normalizePath(dest))
}
