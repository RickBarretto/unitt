# Changelog

All notable changes to Unitt are recorded here.

## Unreleased

### Added

- Case tags and categories through `.tags:` and `.category:` on `it` and `test`.
- `--only` and `--with` filters that include cases with matching labels, plus `--exclude` to omit matching cases.
- `--unskip` to run skipped cases selected by the active filters.
- Filter support for a specific file, a case ID, parallel runs, JSON reports, and watch mode.

### Changed

- Filtered-out cases and their per-case fixtures do not run or contribute to the report. File and suite declarations still execute.
- A filter that selects no cases is reported as a selection error with exit code 2.

### Fixed

- Failure rerun commands retain `--unskip` when the failed case was selected by overriding its skip state.
