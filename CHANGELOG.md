# Changelog

All notable changes to this package are listed here, newest first. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and the versions follow
[Semantic Versioning](https://semver.org).

## [1.0.0] — First production release

The first production version of the SDK. From here on, patch and minor versions do not
break your code; breaking changes come only in a new major version.

### Public API

- The SDK shows the camera scan and its results. The Shortcut and the floor and room are
  the host app's: `GuruConfiguration.flow`, `GuruScreens.installShortcut` and
  `GuruScreens.guidance` are no longer public.
- Host authentication: `GuruConfiguration.hostAuthenticated(apiKey:apiSecret:customerID:environment:)`.
  There is no sign-in screen.

## [0.1.0-alpha.26] — First public pre-release

First version published in this repository. The SDK was available privately as
`0.1.0-alpha.1` to `0.1.0-alpha.25`. Versions `0.1.0-alpha.27` to `0.1.0-alpha.32` were
private.
