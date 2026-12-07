# Wedding Planner

A mobile-friendly planner for a Kannada wedding. Write in English or ಕನ್ನಡ anywhere.

**Open the app:** https://shreyaaparanji.github.io/wedding-planner/

## What it does

- **Events:** add, edit and delete functions (engagement, haldi, muhoortha, reception…), or add the typical Kannada wedding events in one tap.
- **Tasks per event:** things to prepare, buy, arrange or book, with who gets it, who prepares it, due date, vendor, and status (to do, in progress, done).
- **Raw materials:** for each task, with quantity, price, who brings it, and whether it is to buy, to book or already available.
- **Inspiration:** Instagram, Pinterest or any links on each task, collected on the Ideas board.
- **Costs:** estimated, final and paid amounts per task, totalled per event and against your budget.
- **People:** each person's list of things to get, prepare and bring, with a button to send it on WhatsApp.
- **Guest list:** side, group, phone, number of people, which events they're invited to, an "invited" tick and their reply. Add many at once, or download as CSV.
- **Dashboard:** countdown, progress by event, who is doing what, money by event, materials status, due this week, and guests.
- **Backup & restore:** download the whole plan as one Excel file (tabs for Events, Tasks, Materials, Guests and Settings) and load it back later.

## Where your data is saved

Until the app is connected to Supabase, the plan is saved **in your own browser only**. Nothing is sent anywhere. Each phone or computer keeps its own copy, so use **Backup** to keep a copy or to move the plan to another device. Clearing your browser data deletes the plan, so download a backup first.

Once it is connected to Supabase (below), everyone signs in with a **username and password** and works on **one shared plan**. Changes show up on everyone's phone straight away.

Photo uploads and "Suggest materials" are only available in the Claude version of the app.

## Sharing the plan with family (Supabase)

One-time setup, about 10 minutes. Supabase's free plan is enough.

1. **Create the project.** Go to [supabase.com](https://supabase.com), sign up, and click **New project**. Any name works (for example `wedding-planner`). Pick the region closest to you (Mumbai for India) and save the database password somewhere safe; the app doesn't need it.
2. **Create the tables.** In the project, open **SQL Editor**, click **New query**, paste everything from [`supabase/schema.sql`](supabase/schema.sql), and click **Run**. It should say "Success. No rows returned".
3. **Turn on username sign-in.** Open **Authentication > Sign In / Providers > Email**. Keep **Email** turned on and **Allow new users to sign up** on, and turn **Confirm email** **off**. Click **Save**. (Supabase needs an email address for every account, so the app quietly stores each username as `username@shreyaaparanji.github.io`. No email is ever sent.)
4. **Copy the two keys.** Open **Project Settings > API** (or the **Connect** button). Copy the **Project URL** and the **anon / publishable** key. Both are safe to put in a public page. Never use the `service_role` or secret key here.
5. **Connect the app.** In `index.html`, find `const SUPA={...}` and paste them in as `url` and `key`. Leave `userDomain` as it is. Commit, and GitHub Pages updates in a minute or two.
6. **Start the plan.** Open the app on the phone or computer that has your current plan, tap **Create an account**, and pick a username and password. Tap **Start a new shared plan**: everything saved in that browser is copied in, and you become the owner. (You can also load an Excel backup later with **Backup > Restore**.)
7. **Invite family.** Tap **Family & sign-in**, type a username for each person (for example `ravi`) and choose **Can edit** or **Can only view**, then tap **Send app link on WhatsApp** and tell them their username. They open the link, tap **Create an account** with that username and a password of their own, and see the plan.

### Who can do what

- **Owner** (whoever started the plan): edits everything, invites people, changes their access, removes them.
- **Can edit**: adds and changes events, tasks, materials, guests and wedding details.
- **Can only view**: sees everything, changes nothing.
- Anyone else who creates an account sees an empty screen and none of your data. This is enforced by the database's row-level security, not just by the app.

### Good to know

- **Invited usernames are first come, first served.** Whoever creates an account with an invited username joins the plan, so send each person their username yourself and ask them to sign up soon. If the wrong person took it, remove them in **Family & sign-in** and invite a different username.
- **Forgotten passwords.** There's no email to reset with. Anyone signed in can change their own password in **Family & sign-in**. If someone is locked out, the owner can set a new one in Supabase's **SQL Editor** (replace the username and password):
  ```sql
  update auth.users set encrypted_password = extensions.crypt('new-password', extensions.gen_salt('bf'))
  where email = 'ravi@shreyaaparanji.github.io';
  ```
- **Free projects pause after a week with no use.** If the app says it can't reach the plan after a long break, open the Supabase dashboard and click **Restore project**. Nothing is lost.
- **Keep downloading backups.** The Excel backup works the same in the shared plan and is the easiest way to keep your own copy.
- If two people edit the **same** task at the same moment, the last save wins for that task. Different tasks never overwrite each other.

### How the data is stored

`supabase/schema.sql` creates four tables:

| Table | What's in it |
|---|---|
| `plans` | One row per wedding plan. |
| `plan_members` | Who is in a plan and their role (`owner`, `editor`, `viewer`). |
| `plan_invites` | Usernames the owner invited (stored as `username@shreyaaparanji.github.io`). They join the plan the first time that username signs in. |
| `entries` | The plan itself: one row per event, task (with its materials and links), guest, and the wedding details, with the app's fields kept as JSON, the same shape as the backup. |

Row-level security lets members read their plan's entries, lets owners and editors change them, and lets only the owner manage people. Changes to `entries` are sent live to everyone with the app open.

## Files

`index.html` is the whole app: one page, no build step. Fonts come from Google Fonts, the Excel backup uses [SheetJS](https://sheetjs.com/) from cdnjs, and the shared plan uses [supabase-js](https://supabase.com/docs/reference/javascript/introduction) from jsDelivr (loaded only once Supabase is connected). `supabase/schema.sql` sets up the database.
