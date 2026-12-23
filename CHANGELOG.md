Changelog
=========

All notable changes to Unitt are recorded here.


4.1.0-rc.1
----------

### Added

 -  Suite-wide async, sync, skip, tags, and categories, with case-level
    scheduling overrides.
 -  Standalone `examples` tables with a `~>` return marker and `throws?` rows.
 -  `regression` references and optional metadata lookup for GitHub and GitLab.
 -  Plugin-defined assertion matchers and namespaced CLI commands.
 -  Compatibility checks for Artcism, BDD, Snapshot, and envy.
 -  Windows ARM64 and FreeBSD ARM64 release bundles.

### Changed

 -  Build and publish release bundles on version-tag pushes. Use pinned
    prebuilt tools on Intel macOS and cache prepared FreeBSD environments.


4.0.1
-----

 -  Publish native Unitt launchers with their matching worker sources.
 -  Use `--binary` with a release launcher to run tests under a freshly built
    Arturo interpreter.


4.0.0
-----

### Highlights

 -  Run test files concurrently with bounded workers and fail-fast support.
 -  Define parameterized and asynchronous cases, scoped fixtures, and scratch
    directories.
 -  Load plugins and custom reporters through configuration or the programmatic
    API.
 -  Consume versioned JSON reports and lifecycle events in integrations.
 -  Use Arturo 0.11 or later.

### Added

 -  Case tags and categories through `.tags:` and `.category:` on `it` and
    `test`.
 -  `--only` and `--with` filters that include cases with matching labels, plus
    `--exclude` to omit matching cases.
 -  `--unskip` to run skipped cases selected by the active filters.
 -  Filter support for a specific file, a case ID, parallel runs, JSON reports,
    and watch mode.

### Changed

 -  Filtered-out cases and their per-case fixtures do not run or contribute to
    the report. File and suite declarations still execute.
 -  A filter that selects no cases is reported as a selection error with exit
    code 2.

### Fixed

 -  Failure rerun commands retain `--unskip` when the failed case was selected
    by overriding its skip state.
