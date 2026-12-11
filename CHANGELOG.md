## [Unreleased]

### Added

- `preview_capture_regenerate_turbo.js` — regenerate preview captures via turbo streams when Active Admin uses `data-turbo=false` (tabs, variant memory, Action Cable updates).
- `preview_capture_regenerate_sync.js` for tabbed preview regenerate forms.
- `Kubik::AdminPreviewRecord` for version-aware admin preview member actions.
- `kubik_preview_capture_active_tab`, `kubik_preview_capture_regenerate_form_attrs`, and proportional viewport scaling helpers on `Kubik::PreviewCapturesAdminHelper`.

### Changed

- Regenerator enqueues **one job per screenshot variant** (e.g. desktop + mobile); multi-variant jobs fan out in `RegeneratePreviewScreenshotsJob`.
- Turbo broadcast re-renders preview panels with a fresh record association and path-only image URLs (no bogus `example.org` hosts from offline render).
- Admin preview partial uses turbo-stream-aware regenerate forms and scaled viewports per variant.

## [0.1.6] - 2026-11-04

### Changed

- Preview captures panel layout and styles for multi-breakpoint screenshots (desktop/tablet/mobile).
- Admin helper copy and capture status grouping when basic auth or async jobs are enabled.

## [0.1.5] - 2026-10-12

### Fixed

- Turbo Cable updates for preview screenshots: inner panel partial now keeps a stable DOM id across `broadcast_replace_to`, so “ready” captures refresh the admin UI after async jobs finish.
- Broadcast rendering includes `PreviewCapturesAdminHelper` on `ApplicationController` for background jobs.

## [0.1.4] - 2026-10-12

### Added

- `KubikPreviewable::CAPTURE_RENDER_PATH` for host-app HTTP Basic / host authorization skips.
- `KubikPreviewable::CaptureEndpoint` — default Ferrum loopback URL and capture request host from env (`KUBIK_PREVIEW_CAPTURE_*`, `PRIMARY_HOST`, `ASSET_HOST`).
- Engine initializer to use relative `/assets` URLs while `CaptureContext.rendering_screenshot` is set.
- `KubikPreviewable::CaptureRendererSupport` for host-app `ApplicationController.renderer` options.
- `rake kubik_previewable:preview_capture:debug` (uses `config.render_for_capture`).

### Fixed

- Signed capture tokens with `/` in the payload no longer 404 — token is passed as a query parameter.
- Ferrum capture: HTTP Basic auth, stylesheet wait, configurable timeout, optional debug artifacts.

## [0.1.0] - 2021-06-04

- Initial release
