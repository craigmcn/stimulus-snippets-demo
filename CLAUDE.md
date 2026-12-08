# stimulus-snippets-demo

A minimal Rails app demonstrating every Stimulus controller from
[stimulus-snippets](https://github.com/craigmcn/stimulus-snippets) on a real,
working page. Built to manually verify a controller's behavior in a real
browser before/after changes in the source repo — not a production app.

This file is current state only. Dated write-ups (what a change did and why)
go in [docs/HISTORY.md](docs/HISTORY.md), which isn't auto-loaded: add new
`/checkpoint` narrative there, not here.

## What this is (and isn't)

- No database (`--skip-active-record`) — every controller here is stateless/client-side
- No JS bundler — Rails 8 importmap + Propshaft
- No test suite — this app exists to be looked at and clicked, not asserted against
- One route per component: `/demos/:id`, handled by `DemosController`; a demo
  that needs a server round trip adds a session-backed POST (see cooldown and
  unsaved-changes)

## Commands

```sh
bin/rails server -p 3200   # port from the table in ~/.claude/active_projects.md
bin/rubocop                # Omakase Ruby style
bin/brakeman               # security static analysis
bin/bundler-audit          # gem vulnerability scan
bin/importmap audit        # JS dependency vulnerability scan
```

The port is passed on the command line rather than changing `config/puma.rb`'s
3000 default, which the Docker image also uses (Thruster forwards to 3000).

CI (`.github/workflows/ci.yml`, Rails 8 default) runs rubocop, brakeman,
bundler-audit, and importmap audit on PRs to `main`, plus a weekly scheduled run on `main`.

## Project structure

```
app/javascript/controllers/   # straight copies of *_controller.js from stimulus-snippets/components/,
                              # plus demo-only demo_*_controller.js helpers
app/controllers/demos_controller.rb   # DEMOS array drives routing, nav, and view lookup
app/views/demos/[id].html.erb         # one view per component, id matches the source repo's directory name
app/views/layouts/application.html.erb # sidebar nav built from DemosController::DEMOS
docs/HISTORY.md                       # dated write-ups per change
```

## Adding a demo for a new controller

1. Copy `[name]_controller.js` from `stimulus-snippets/components/[name]/` into
   `app/javascript/controllers/`.
2. Add an explicit `import`/`application.register` pair to
   `app/javascript/controllers/index.js` using a **bare specifier**:
   `import X from "controllers/[name]_controller"`. Relative specifiers
   (`"./[name]_controller"`) bypass the importmap's digested URLs and 404 —
   this bit twice already, see Key decisions below.
3. Add `{ id: "[name]", title: "[Title]" }` to `DemosController::DEMOS`.
4. Add `app/views/demos/[name].html.erb` with markup adapted from the
   component's README usage example.
5. Verify it live (see Playwright below), then add a dated entry to
   `docs/HISTORY.md`.

## Key decisions

- **Relative imports break the importmap.** `bin/rails stimulus:manifest:update`
  regenerates `controllers/index.js` with relative imports. Propshaft serves
  controllers at digested filenames, and a relative specifier resolves against
  the importing module's URL, skipping the importmap, so the browser requests
  the undigested path and gets a silent 404: no controller registers. Keep
  every import in the bare form (`"controllers/[name]_controller"`), and
  re-check after running `stimulus:manifest:update`.
- **No CSS framework, just enough custom CSS to make each control legible.**
  `app/assets/stylesheets/application.css` has one block per component family.
  Generic `.demo-box button` styles (background, color, border-radius) cascade
  into component selectors of equal specificity, so a new component-specific
  button style must explicitly reset what it doesn't want inherited.
- **Accordion chevron is CSS-only**: a `::after` border-corner rotated via
  `[aria-expanded="true"]`, no extra markup.
- **Favicon matches the docs site's style**: the mustard rounded-square and
  monospace letter from `stimulus-snippets/docs/public/favicon.svg`, with "D"
  instead of "S". Regenerate `public/icon.png` from `public/icon.svg` with
  `rsvg-convert` whenever the SVG changes.
- **table-sort's "string" type uses `Intl.Collator({ numeric: true })`**, so
  pure digit strings sort the same as `"number"`. A visible
  `data-table-sort-type` override demo needs content that `Date.parse`
  misreads (e.g. `"3-15-24"`), not plain numbers.
- **Sort affordance is a text caption plus `▲`/`▼` on the sorted column only**;
  icon-only affordances weren't obvious enough.
- **Controller placement: actions and targets only resolve within a
  controller's own element and its descendants.** Put `data-controller` on
  the shared wrapper (e.g. `.demo-box`) when the output or target sits outside
  the form/input. responsive-disable in particular goes on the wrapper `<div>`
  with `data-responsive-disable-target="field"` on the input, since its
  visibility check stops at the controller's own element.
- **Demo-only simulator controllers stand in for Rails integrations this no-DB
  app can't run.** `demo_direct_upload_controller.js` dispatches the
  `direct-upload:*` events ActiveStorage would, on a fake timer (a filename
  containing "fail" triggers the error path), and shares one element with
  `direct-upload-progress`. When `file-preview` is on the same input, its
  `change` action must come before the simulator's in `data-action`, or it
  reads `input.files` after the simulator has cleared them. `demo_form_data_controller.js` renders submitted
  `FormData` so "not submitted" is visible. Use the same pattern for future
  ActiveStorage/ActionCable-driven controllers.
- **Server round trips use the session, not a database.** cooldown's
  `POST /demos/cooldown/resend` stores the send time in the session and
  303-redirects back; the view renders the seconds left. Pages whose rendered
  state depends on the session set `turbo-cache-control: no-cache`, or Back
  replays Turbo's stale snapshot.
- **No Playwright install lives in this repo** (no test suite by design).
  Verify JS-driven demos with a throwaway `npm install playwright` in a temp
  directory, using system Chrome (`channel: "chrome"`), and check for zero
  console errors. Don't expect a persistent `node_modules`.

## Status

As of 2026-12-03, all 23 stimulus-snippets controllers have demos (cooldown
was the latest, #34).
New work here starts when a controller is added or changed in the source
`stimulus-snippets` repo: copy it over and re-verify the affected demo.
