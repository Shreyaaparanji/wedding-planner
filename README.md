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

When opened from this GitHub link, the plan is saved **in your own browser only**. Nothing is sent anywhere. Each phone or computer keeps its own copy, so use **Backup** to keep a copy or to move the plan to another device. Clearing your browser data deletes the plan, so download a backup first.

Photo uploads and "Suggest materials" are only available in the Claude version of the app.

## Files

`index.html` is the whole app: one page, no build step. Fonts come from Google Fonts and the Excel backup uses [SheetJS](https://sheetjs.com/) from cdnjs.
