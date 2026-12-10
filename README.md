# Depot Job Tracker

A job tracker for HCT's depot: loading and transferring cargo between containers and trucks.
Up to 5 office users share one list of jobs, live.

- **App:** `index.html` (one page, plain HTML + JavaScript, no build step), served by GitHub Pages.
- **Data:** Supabase project `depot-job-tracker` (Frankfurt). The page only shows the data; every
  rule about who may read or change what is enforced by the database (Row Level Security).
- **Library:** `vendor/supabase-2.117.2.js` (supabase-js, copied into the repo and pinned with a
  Subresource Integrity hash, so nothing is loaded from a CDN).
- **Weather:** Open-Meteo, free, no key. Only the depot's coordinates are sent.

## Is it safe for this repo to be public?
Yes. The page contains the Supabase address and its **publishable** key, which are meant to be
public. They let a browser *ask*; the database decides. Without a login that an admin has switched
on, the database returns nothing (see `tests/rls-tests.sql`). No passwords, secret keys or job
data are in this repo. **Never commit the `service_role` / secret key.**

## Roles
| Role | Jobs, notes | Prices, invoice numbers, attachments | Users screen |
|---|---|---|---|
| admin | read / write | read / write | yes |
| office | read / write | read / write | no |
| depot (future) | read / write | **hidden** | no |
| not approved yet | nothing | nothing | no |

## Invoicing
`job_invoices` holds one invoice number per job (many jobs can share one), with the date it was
set. The **Invoicing** view lists jobs with filters (status, invoiced or not, client, project,
transporter, cargo, dates, invoice number); click rows to select (Shift+click for a range), type a
number and press *Set on selected*. Office + admin only, like prices; every change is in the job's
history.

## Phones and tablets

Touch screens have no mouse drag, so tiles drag after a short hold (about a third of a second): hold, then move. A quick swipe still scrolls. Dragging near the screen edge scrolls the view. On a phone the open-jobs panel hides while you drag from it and closes after the drop. Today's columns stack on narrow screens.

## Done e-mail to the depot

When a job with a shipping-line container is marked Done from Week or Today (drag to Done, or the editor), a popup offers an editable Greek message to depot@hct.gr (Emptied / Filled). **Send** calls the Edge Function `send-depot-mail` (supabase/functions), which sends through the hct.gr Google Workspace (smtp.gmail.com:465) with the secrets `SMTP_USER` / `SMTP_PASS` (an app password, set in the Supabase dashboard, never in code). It only accepts signed-in active users and @hct.gr recipients, and sets Reply-To to the user. Until the secrets exist it answers `not_configured` and the app opens the user's own e-mail app instead.

## Statuses

Open → In progress → Loading done, pending papers (`papers`) → Done, plus Cancelled. Until 2026-11-13 there was also Scheduled; it was merged into Open because the hour slots did not work in practice (the database still accepts `scheduled` from stale browser tabs and the app reads it as Open). A job that is "pending papers" is finished for the depot: it is left off the day sheet, cannot be picked into a planned load, and Cancel project leaves it alone, but it stays in the side panel until it is Done.

## Projects

- **Notes:** one free-text note per project (table `project_notes`), seen and edited by all users.
- **Cancel project:** every unfinished job of the project gets status Cancelled and its empty planned loads are removed; Done jobs stay. Cancelled jobs drop off Week, Today, the side panel and the day sheet. **Reopen cancelled** sets them back to Open.
- **Archive** (office/admin): a finished project disappears from the project list, the project suggestions and the side panel; nothing is deleted and its jobs still show in All jobs, Week and Today. Tick **Show archived** to see it again and **Unarchive** it. Table `archived_projects`.
- **☰ Columns** (All jobs and Projects, each its own layout): tick which columns show and order them with ▲ ▼; remembered per browser (`ui.cols` in localStorage), Reset to default. Price columns are only offered to office/admin.
- **✎ Edit in table** (All jobs and Projects): cells become inputs and each one saves when you leave it, with the same conflict check as the editor. Planned loads only allow date, time and status there.

## Help (user guides)

❓ Help (top bar) opens the user guide in a new tab, in Greek or English. The two PDFs are **not in
this repo**: their screenshots show real jobs (clients, containers, plates, prices) and the repo and
the site are public. They live in the private Storage bucket `guides` as `user-guide-el.pdf` and
`user-guide-en.pdf`, and the button asks for a link that works for one hour, so only someone signed
in can open them. Office + admin only, like prices (the screenshots show prices); a depot-only login
has no Help button yet.

To add or replace a guide, an admin uses **⋯ › Upload the Greek / English user guide (PDF)…** and
picks the file (PDF, up to 25 MB). It replaces the old one for everyone at once; no change to the
code is needed. Until a guide is uploaded, Help says it is not there yet.

## Suggestions
💡 Suggestions (top bar) is a board for ideas about the tracker: everyone approved can post and vote
👍 once per idea; authors edit or delete their own; only an admin sets the status (New / Planned /
Done / Not doing) and writes a reply. The badge counts New ones.

## Bulk import from Excel
All jobs › *Excel template* downloads an .xlsx with every job column (row 3) and an optional
project cell at the top (B1, used for rows with no project). *Import from Excel* reads the filled
file in the browser, shows a preview with warnings (dates, numbers, check digits, possible
duplicates) and creates the jobs only after *Create N jobs*. Up to 1000 rows per file.

## Attachments
Files dropped on a job (or on its card) go to the **private** Storage bucket `job-files`, under
`<job id>/<random>-<name>`; `job_files` holds one row per file with the real name, size and who
added it. Files open through links that expire after 5 minutes. Limits: 25 MB per file; PDF,
images, Office files, csv/txt, e-mails (.msg/.eml) and zip only (enforced by the bucket, not just
the page). Free plan storage: 1 GB in total. Attachments are hidden from the depot role because
quotes and invoices can carry prices. Deleting a job deletes its files.

New logins are created in the Supabase dashboard (Authentication › Users › Add user) and start
switched off; an admin switches them on in the app's **Users** screen.

## Database changes
Every change is a file in `supabase/migrations/` (applied in name order). Each job change is also
recorded in `job_history` by a trigger, so the editor can show who changed what.

## Tests
- **Self-test in the page:** ⋯ › Run self-test (logic: container check digit, dates, Excel writer…).
- **Database rules:** paste `tests/rls-tests.sql` into the Supabase SQL editor; every row must say
  `ok = true` (21 + 8 attachment + 9 invoice + 7 suggestion + 11 guide checks, five result tables; nothing is left behind).
- **UI with two users:** `tests/ui/run.mjs` drives the page in Chromium with a stand-in for
  Supabase (`tests/ui/fake-supabase.js`): login, live updates between two users, edit conflicts,
  day notes, drag & drop, printable day sheet (no prices), Excel template filled by openpyxl
  and imported, Invoicing (select range, set/remove invoice no, filters), attachments (pick, drop on a card, open, download, remove, queued on a
  new job, removed with the job, hidden from depot), Help (guide opens in a new tab for office, only an
  admin can upload or replace it, wrong files refused, hidden from depot, menus fit a phone), approving a user, hiding prices, Excel export,
  delete, sign out.
  ```
  npm i playwright          # once
  python3 -m http.server 8765 &
  node tests/ui/run.mjs http://127.0.0.1:8765/index.html
  ```
