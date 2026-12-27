# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [0.2.0] - 2026-12-27

### Fixed

- The client ignored the port of the issuer URL, so a Keycloak on e.g. port 8080
  could not be used.
- The admin URL was wrong when `/realms` occurred more than once in the issuer,
  e.g. for a host or realm whose name starts with `realms`.
- `user_count` ignored all criteria and always counted every user.
- `group_members` ignored `brief`, `first` and `max`, so only the first 100 members
  could be read.
- `user_sessions` requested a URL with literal `{realm}` and `{id}` placeholders and
  could never succeed. It now returns an array, as the API does.
- Every request registered another callback on the HTTP client, so memory use and
  the time per request kept growing.
- `client_roles` of users and groups is a map of role name lists. Parsing a user or
  group that has client roles raised an error.
- Reading a collection such as `User#attributes` or `Group#sub_groups` did not
  compile.

## [0.1.2] - 2026-10-11

### Changed

- Bumped the `ameba` dev dependency from `~> 1.0.0` to `~> 1.7.0` and fixed all
  resulting `Lint/NotNil` and `Naming/BlockParameterName` violations.
- Refreshed the `oidc` dependency (unpinned `github` dependency) to pick up
  its own ameba 1.7.0 upgrade; no API changes were required on this side.
- Restructured the CI workflow into separate `lint` and `test` jobs, updated
  `actions/checkout` to `v4`, pinned Crystal to `1.20.2`, added shards
  caching and a compile check, and moved the `environment: ci` block (with
  the `CONFIG_NAME`/`CONFIG_URL`/`CONFIG_KEY` vars/secrets) onto the `test`
  job only.
- Normalized `.github/workflows/pages.yml` to `actions/checkout@v4`,
  `actions/upload-pages-artifact@v3`, `actions/deploy-pages@v4`, and added
  an explicit `actions/configure-pages@v5` step.
- Added `fmtcheck`, `fix`, `version`, `tag`, and `clean` targets to the
  `Makefile`, and fixed the `lib/ameba/bin/ameba` build rule to run
  `shards build ameba` explicitly, since ameba 1.7.0 no longer ships a
  `postinstall` hook.
- Re-resolved `oidc` to its newly tagged `0.1.6` release.
- The `test` job now only runs on manual `workflow_dispatch`: the entire
  spec suite requires a real, reachable Keycloak instance at `CONFIG_URL`
  (there are no pure-unit specs), and that instance isn't reachable from
  GitHub's hosted runners, so the job failed on every push/PR with no
  signal about this shard's own code. Run it manually from an environment
  that can reach the configured Keycloak instance.

## [0.1.1]

- See git history for changes prior to this changelog.
