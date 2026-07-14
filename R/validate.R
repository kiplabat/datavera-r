# ── datavera/R/validate.R ─────────────────────────────────────────────────────
# Local schema validation — runs entirely offline before any API call.
#
# Schema v2.1 changes
# -------------------
# - tag is now open: any string accepted; non-suggested tags generate warnings
# - chart_type is advisory: any string accepted; unknown types generate warnings
# - renderer_family is now checked — warning if missing or unknown
# - Hard limits raised; soft limits added — violations generate warnings, not errors
# - .DV_MAX_CHARTS raised to 50 hard / 12 soft
# ─────────────────────────────────────────────────────────────────────────────

#' Validate a dataset submission locally
#'
#' @description
#' Runs all schema checks **locally** — no network request is made.
#' Both blocking **errors** and non-blocking **warnings** are reported.
#'
#' Schema v2.1 changes:
#' - `tag` is open: any string accepted; non-suggested tags generate warnings
#' - `chart_type` is advisory: any string accepted
#' - `renderer_family` is now required per chart (binding rendering contract)
#' - Hard character limits raised; soft limits add warnings without blocking
#' - MAX_CHARTS: hard limit 50; soft ideal 12
#'
#' @param title `character(1)`. Dataset title.
#' @param tag `character(1)`. Primary category. Any string accepted.
#' @param source `character(1)`. Data source description.
#' @param summary `character(1)`. Short summary. Hard limit 2000 chars.
#' @param charts `list`. One or more `dv_chart` objects.
#' @param assets `list` or `NULL`. Optional `dv_asset` objects.
#' @param license `character(1)`. License identifier.
#' @param analysis `character(1)` or `NULL`. Long-form write-up.
#' @param visibility `character(1)`. Visibility level.
#' @param raise_on_error `logical(1)`. If `TRUE` (default), stop() on errors.
#'
#' @return A list with `$errors` and `$warnings` character vectors.
#'
#' @export
dv_validate <- function(
    title,
    tag,
    source,
    summary,
    charts,
    assets          = NULL,
    license         = "CC-BY-4.0",
    analysis        = NULL,
    visibility      = "public",
    raise_on_error  = TRUE
) {
  errors   <- character(0)
  warnings <- character(0)

  # ── title ──────────────────────────────────────────────────────────────
  if (!nzchar(trimws(title %||% ""))) {
    errors <- c(errors, "title is required and must not be blank.")
  } else if (nchar(title) > .DV_MAX_TITLE_CHARS) {
    errors <- c(errors, sprintf(
      "title is too long (%d chars). Hard limit: %d.",
      nchar(title), .DV_MAX_TITLE_CHARS
    ))
  } else if (nchar(title) > .DV_SOFT_MAX_TITLE_CHARS) {
    warnings <- c(warnings, sprintf(
      "title is %d chars (soft limit %d). Long titles may be truncated in the feed.",
      nchar(title), .DV_SOFT_MAX_TITLE_CHARS
    ))
  }

  # ── tag — open taxonomy ────────────────────────────────────────────────
  if (!nzchar(trimws(tag %||% ""))) {
    errors <- c(errors, "tag is required.")
  } else if (!tag %in% .DV_SUGGESTED_TAGS) {
    warnings <- c(warnings, sprintf(
      "tag %s is not in the platform-curated list. It will be accepted and stored as-is. Suggested tags: %s.",
      dQuote(tag), paste(sort(.DV_SUGGESTED_TAGS), collapse = ", ")
    ))
  }

  # ── source ─────────────────────────────────────────────────────────────
  if (!nzchar(trimws(source %||% ""))) {
    errors <- c(errors, "source is required and must not be blank.")
  }

  # ── summary ────────────────────────────────────────────────────────────
  if (!nzchar(trimws(summary %||% ""))) {
    errors <- c(errors, "summary is required and must not be blank.")
  } else if (nchar(summary) > .DV_MAX_SUMMARY_CHARS) {
    errors <- c(errors, sprintf(
      "summary is too long (%d chars). Hard limit: %d.",
      nchar(summary), .DV_MAX_SUMMARY_CHARS
    ))
  } else if (nchar(summary) > .DV_SOFT_MAX_SUMMARY_CHARS) {
    warnings <- c(warnings, sprintf(
      "summary is %d chars (soft limit %d). Consider trimming.",
      nchar(summary), .DV_SOFT_MAX_SUMMARY_CHARS
    ))
  }

  # ── analysis ───────────────────────────────────────────────────────────
  if (!is.null(analysis) && nchar(analysis) > .DV_MAX_ANALYSIS_CHARS) {
    errors <- c(errors, sprintf(
      "analysis is too long (%d chars). Hard limit: %d.",
      nchar(analysis), .DV_MAX_ANALYSIS_CHARS
    ))
  } else if (!is.null(analysis) && nchar(analysis) > .DV_SOFT_MAX_ANALYSIS_CHARS) {
    warnings <- c(warnings, sprintf(
      "analysis is %d chars (soft limit %d).",
      nchar(analysis), .DV_SOFT_MAX_ANALYSIS_CHARS
    ))
  }
  if (is.null(analysis) || !nzchar(trimws(analysis %||% ""))) {
    warnings <- c(warnings,
      "analysis is empty. Adding a write-up improves the quality score (+20) and feed ranking."
    )
  }

  # ── license ────────────────────────────────────────────────────────────
  if (!license %in% .DV_VALID_LICENSES) {
    errors <- c(errors, sprintf(
      "license %s is not valid. Must be one of: %s.",
      dQuote(license), paste(.DV_VALID_LICENSES, collapse = ", ")
    ))
  }

  # ── visibility ─────────────────────────────────────────────────────────
  if (!visibility %in% .DV_VALID_VISIBILITY) {
    errors <- c(errors, sprintf(
      "visibility %s is not valid. Must be one of: %s.",
      dQuote(visibility), paste(.DV_VALID_VISIBILITY, collapse = ", ")
    ))
  }

  # ── charts ─────────────────────────────────────────────────────────────
  if (length(charts) == 0L) {
    errors <- c(errors, "At least one dv_chart object is required.")
  } else if (length(charts) > .DV_MAX_CHARTS) {
    errors <- c(errors, sprintf(
      "%d charts provided. Hard limit: %d per dataset.",
      length(charts), .DV_MAX_CHARTS
    ))
  } else {
    if (length(charts) > .DV_SOFT_IDEAL_CHARTS) {
      warnings <- c(warnings, sprintf(
        "dataset has %d charts (soft ideal %d). Consider grouping or splitting.",
        length(charts), .DV_SOFT_IDEAL_CHARTS
      ))
    }

    orders <- integer(length(charts))
    for (i in seq_along(charts)) {
      ch <- charts[[i]]

      if (!inherits(ch, c("dv_chart", "dv_table", "dv_image", "dv_map",
                           "dv_animation", "dv_narrative", "dv_stream"))) {
        errors <- c(errors, sprintf(
          "charts[[%d]] is not a dv_chart/content-type object. Use dv_chart(), dv_table(), etc.",
          i
        ))
        next
      }

      orders[i] <- ch$order %||% 0L

      # renderer_family check — required in v2.1
      rf <- ch$renderer_family %||% NULL
      if (is.null(rf)) {
        warnings <- c(warnings, sprintf(
          "charts[[%d]] (label=%s) has no renderer_family. Add renderer_family to tell the platform how to render this block. Valid values: %s.",
          i, dQuote(ch$label %||% "?"),
          paste(.DV_VALID_RENDERER_FAMILIES, collapse = ", ")
        ))
      } else if (!rf %in% .DV_VALID_RENDERER_FAMILIES) {
        warnings <- c(warnings, sprintf(
          "charts[[%d]] renderer_family=%s is not a known value. Known values: %s.",
          i, dQuote(rf), paste(.DV_VALID_RENDERER_FAMILIES, collapse = ", ")
        ))
      }

      # chart_type advisory check
      ct <- ch$chart_type %||% NULL
      if (!is.null(ct) && !ct %in% .DV_VALID_CHART_TYPES) {
        warnings <- c(warnings, sprintf(
          "charts[[%d]] chart_type=%s is not in the known type list. It will be accepted as-is.",
          i, dQuote(ct)
        ))
      }

      # label soft limit
      lbl_len <- nchar(ch$label %||% "")
      if (lbl_len > .DV_SOFT_MAX_LABEL_CHARS) {
        warnings <- c(warnings, sprintf(
          "charts[[%d]] label is %d chars (soft limit %d). May be truncated on small screens.",
          i, lbl_len, .DV_SOFT_MAX_LABEL_CHARS
        ))
      }

      if (!nzchar(trimws(ch$caption %||% ""))) {
        warnings <- c(warnings, sprintf(
          "charts[[%d]] (label=%s) has no caption. Captions improve accessibility and quality score.",
          i, dQuote(ch$label %||% "?")
        ))
      }
    }

    if (anyDuplicated(orders) > 0L) {
      errors <- c(errors, "Chart order values must all be unique within a dataset.")
    }
  }

  # ── Type-specific checks ────────────────────────────────────────────────
  if (length(charts) > 0L) {
    for (i in seq_along(charts)) {
      ch <- charts[[i]]
      ct <- ch$chart_type %||% ""
      rf <- ch$renderer_family %||% ""

      if (ct == "image" || rf == "image") {
        im <- ch$image_meta %||% list()
        if (!nzchar(im$alt_text %||% "")) {
          warnings <- c(warnings, sprintf(
            "charts[[%d]] (image) has no alt_text. Alt text is required for accessibility.", i
          ))
        }
      }

      if (ct == "map" || rf == "html_widget" && ct == "map") {
        mm <- ch$map_meta %||% list()
        if (is.null(mm$bbox)) {
          warnings <- c(warnings, sprintf(
            "charts[[%d]] (map) has no bbox. A bounding box improves geographic discoverability.", i
          ))
        }
      }

      if (ct == "narrative" || rf == "narrative") {
        dr   <- ch$data_ref %||% list()
        body <- dr$body %||% ""
        if (!nzchar(trimws(body))) {
          errors <- c(errors, sprintf(
            "charts[[%d]] (narrative) has no body text. Use dv_narrative(body = '...').", i
          ))
        } else if (nchar(body) > .DV_MAX_NARRATIVE_CHARS) {
          errors <- c(errors, sprintf(
            "charts[[%d]] narrative body is too long (%d chars). Hard limit: %d.",
            i, nchar(body), .DV_MAX_NARRATIVE_CHARS
          ))
        }
      }

      if (rf == "table") {
        dr <- ch$data_ref %||% list()
        if (is.null(dr$columns)) {
          warnings <- c(warnings, sprintf(
            "charts[[%d]] has renderer_family='table' but data_ref is missing 'columns'.", i
          ))
        }
        if (is.null(dr$rows)) {
          warnings <- c(warnings, sprintf(
            "charts[[%d]] has renderer_family='table' but data_ref is missing 'rows'.", i
          ))
        }
      }
    }
  }

  # ── assets ─────────────────────────────────────────────────────────────
  if (!is.null(assets)) {
    for (i in seq_along(assets)) {
      if (!inherits(assets[[i]], "dv_asset")) {
        errors <- c(errors, sprintf(
          "assets[[%d]] is not a dv_asset object. Use dv_asset() to build it.", i
        ))
      }
    }
  }

  # ── Print report ───────────────────────────────────────────────────────
  .dv_print_validation_report(errors, warnings)

  if (length(errors) > 0L && raise_on_error) {
    stop(sprintf(
      "Validation failed with %d error(s). Fix them before submitting. ",
      length(errors)
    ), "Pass raise_on_error = FALSE to inspect the full report.",
    call. = FALSE)
  }

  invisible(list(errors = errors, warnings = warnings))
}


.dv_print_validation_report <- function(errors, warnings) {
  if (length(errors) == 0L && length(warnings) == 0L) {
    message("\u2714 Datavera validation passed. Ready to submit.")
    return(invisible(NULL))
  }
  if (length(warnings) > 0L) {
    message(sprintf("\u26a0 %d advisory warning(s):", length(warnings)))
    for (w in warnings) message("  ! ", w)
  }
  if (length(errors) > 0L) {
    message(sprintf("\u2717 %d error(s):", length(errors)))
    for (e in errors) message("  \u2717 ", e)
  }
  if (length(warnings) > 0L && length(errors) == 0L) {
    message("Warnings are advisory — submission will proceed.")
  }
}

# Helper: null coalescing operator (defined locally if not already available)
`%||%` <- function(x, y) if (!is.null(x)) x else y
