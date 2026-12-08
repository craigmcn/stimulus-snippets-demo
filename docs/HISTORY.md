# History

Dated write-ups of what each change did and why, newest first. CLAUDE.md keeps
only the current state; add new `/checkpoint` write-ups here instead.

## 2026-12-08 — unsaved-changes with form-confirm (source #67)

Synced `unsaved_changes_controller.js` from source PR #67 (issue #60): it now
marks a Turbo form clean on `turbo:submit-start`, other forms from a `window`
`submit` listener, and re-marks it dirty when a Turbo save fails. The demo
page gained a "With form-confirm" section with the two layouts from #60:
form-confirm on a wrapper, and both controllers on the form in the order
that used to lose the guard. Both post to `POST /demos/unsaved-changes/save`
(`DemosController#unsaved_changes_save`), which counts saves in the session
and 303-redirects back, so Turbo's redirect visit is exercised. The page sets
`turbo-cache-control: no-cache` because the count comes from the session.

Verified live via Playwright (system Chrome, real click and Enter): Cancel
keeps the guard in both layouts (a sidebar link prompts), Save counts one save
and redirects back with no prompt, the original form still prompts when dirty
and clears on Save, and there are zero console errors or warnings. With the
previous controller swapped back in, the same script reproduced both #60 bugs
(a prompt after a successful save in the wrapper layout; Cancel losing the
guard with both on the form).

## 2026-12-03 — cooldown demo (#34)

The first demo with a server round trip: `POST /demos/cooldown/resend`
(`DemosController#cooldown_resend`) records the send time in the session (no
database) and redirects back, and the view renders the seconds left into
`data-cooldown-seconds-value`, so a reload mid-countdown resumes instead of
restarting. The form uses `turbo:submit-start->cooldown#start`; a second
example is a `type="button"` that calls `start` directly, to show focus
staying on the button.

Review found that Turbo's snapshot kept the first-rendered seconds value, so
going to another demo and pressing Back restarted a stale countdown. The view
now sets `turbo-cache-control: no-cache`, so Back re-fetches the time left.

Verified live via Playwright (system Chrome): one send per click, repeats by
click, Enter and Space blocked, reload keeps the remaining time, Back shows the
server's remaining time, the ready message appears at zero, focus kept on the
local button, and zero console errors.

## 2026-08-14 — synced controller updates (#19)

Pulled in two upstream source-repo changes that had drifted from this app's
copies: `responsive-disable` gained a debounced resize handler, scoped
visibility detection, and same-name-field sync (source PRs #30/#31), and
`file-preview` gained a missing `·` separator between the filename and size
spans (an earlier source fix that had never been copied over).

The responsive-disable change broke the demo. The upstream fix scoped
`_isHidden` to stop climbing ancestors once it reaches `this.element`, so a
controller placed directly on the `<input>` could no longer see a hiding class
on a wrapper `<div>`. The demo had put `data-controller` on the input while
`@media` hid the wrapper: fine under the old unbounded walk, silently broken
under the new one (the field just stayed enabled at any width). Fixed by
moving `data-controller="responsive-disable"` to the wrapper
`<div class="responsive-disable-field">` and adding
`data-responsive-disable-target="field"` on the input, matching the source
README's "wrapper" pattern. Caught by re-verifying live rather than assuming
an unrelated-looking upstream fix couldn't affect this app's markup.
The 150ms debounce (overridable via a `delay` value) was also checked; the
demo has no same-name field pair, so that part wasn't exercised. Both
controllers re-verified via Playwright with zero console errors.

## 2026-08-14 — responsive-disable demo (#18)

A form with a `promo_code` field hidden below 700px width by a plain `@media`
rule (no Bootstrap/Tailwind dependency; the source README documents that plain
media queries work the same as utility classes). Submitting the form renders
the actual `FormData` key/value pairs on the page via a demo-only
`demo_form_data_controller.js`, so "the hidden field isn't submitted" is
directly visible.

The first draft put `data-controller="demo-form-data"` on the `<form>` with
the output `<pre>` as its sibling outside the form: silently broken
(`Missing target element "output"`), caught live via Playwright. Fixed by
moving `data-controller` up to the shared `.demo-box` wrapper. Verified at two
widths: 900px shows the promo field and includes `user[promo_code]` in the
output; 500px hides it and the output has only `user[name]`. Zero console
errors.

## 2026-06-26 — direct-upload-progress demo (#13)

The source controller only listens for the `direct-upload:*` events that
ActiveStorage's direct-upload JS dispatches on the file input, and this app
has no database to upload to. Added a demo-only
`demo_direct_upload_controller.js` that dispatches the same events on a fake
timer when a file is selected. Both controllers share one element
(`data-controller="demo-direct-upload direct-upload-progress"`), since
Stimulus actions only resolve against controllers on the action element or its
ancestors: putting them on separate nested elements silently no-ops the
action. A filename containing "fail" deterministically triggers the error
path.

A second example adds `file-preview` on the same input for a more realistic
form. The two controllers don't reference each other; `file-preview`'s
`change` action must come before the simulator's in `data-action` so it reads
`input.files` before the simulator clears the value. Verified via Playwright:
preview renders an image thumbnail and a non-image filename/size item on
selection; the upload simulation ends with one `done` item at 100% and one
`error` item; the preview's `Clear` resets only the preview list; zero
console errors.

## 2026-06-26 — match-validator demo (#12)

Two examples: a password/confirm-password pair (default case-sensitive) and an
email/confirm-email pair with
`data-match-validator-case-sensitive-value="false"`. Verified via Playwright:
a mismatch shows the error text and sets `aria-invalid="true"` on the
confirmation field, fixing it clears both, and the case-insensitive example
treats `Name@Example.com` / `name@example.com` as a match but still flags a
genuine mismatch. Zero console errors.

## 2026-06-26 — relative-time demo (#11)

Four `<time>` elements: a past timestamp, a future timestamp, the
`numeric: "always"` override ("1 day ago" instead of "yesterday"), and a
5-second `interval` override for a live-feed-style re-render. All datetimes
are computed from `Time.now` in the view, so the demo stays meaningful
whenever it's loaded instead of drifting like hardcoded ISO strings would.
Verified via Playwright: text content, `aria-live="polite"`, zero console
errors.

## 2026-06-25 — unsaved-changes demo (#10)

A single-field form; the page tells you to click a sidebar link (a Turbo Drive
visit) without saving to trigger the confirmation prompt, and explains that the
native `beforeunload` dialog can't be shown from within the page (browsers
only show it for a real, user-initiated navigation). Verified via Playwright
with `page.on("dialog")`: declining keeps you on the page, accepting navigates
away, and clicking "Save" first clears the guard. Zero console errors.

## 2026-06-25 — row-select demo (#8)

A 5-row table whose "Delete selected" button removes checked rows from the
page (no database to persist to). Verified via Playwright: range select,
delete, and a post-delete shift-click all behaved correctly, zero console
errors.

## 2026-06-22 — table-sort demo (#7)

Two tables: a basic 3-column demo (string/number/date auto-detection) and an
"advanced" table exercising `data-table-sort-type` (a string override on
date-shaped batch codes) and `data-table-sort-value` (sorting month names by a
hidden numeric key). Verified via Playwright: actual row reordering and
`aria-sort` state, not just rendering.

The sort affordance first used Unicode triangle-headed arrows (`⭡`/`⭣`) plus a
muted `⭥` on unsorted columns; not obvious enough. Reverted to `▲`/`▼` shown
only on the sorted column, plus a `<caption>` saying "Click a column header to
sort by that column."

## 2026-06-18 to 2026-06-21 — initial app and first demos (#4–#6)

The initial Rails app and its first batch of demos were committed directly
(no PR). Then came dependent-select (#4),
datetime-local (#5) and number-format (#6); with table-sort (#7) that covered
all 16 controllers the source repo had at the time. Early on, the tabs underline
picked up an unwanted border-radius and the tab labels rendered
white-on-white, because generic `.demo-box button` styles cascaded into the
tab selectors (see the CSS rule in CLAUDE.md).
