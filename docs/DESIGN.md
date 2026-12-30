# Design notes

Built with the `anti-ui-slop` skill.

**Question the app answers:** how much budget is left, and what did I spend on this day?
**Main action:** record an expense.

## Rules
- One screen per question. Home leads with the remaining amount; the date control above it turns
  "today" into "any date". Laporan answers "how did this month, year or range go?".
- Ink on pale grey with one iridescent gradient (`Aura`), reserved for the budget, the record
  button and signing in. Everything else stays quiet so it keeps its meaning.
- The budget card has one tick per day of the month. Filled ticks are budget used and the dot is
  the day, so ticks past the dot mean money is going faster than the month.
- The budget gradient has five levels (`BudgetLevel`): unused mint, under 50% lilac, 50% yellow,
  80% orange, over the limit red. Each is also named in words. Red is otherwise only for
  destructive actions.
- Charts: blue is income, pink is spending, always with labels or exact amounts nearby.
- Split bars always sit above a list that names every part. No emoji.
- Motion lives in `core/widgets/motion.dart` and shares one curve. It shows where something came
  from or what changed: tabs slide the way you travel, the form grows out of its button, amounts
  count, and old data stays until new data arrives. It is off when the device reduces motion.
- The calendar shades a day by its spending; tapping it filters the list to that day.
- `InkCard` heads the secondary screens and `TintCard` holds their choices.
- `Glass` is only for what floats above other content: the dock, tab headers while scrolling, sheets,
  the calendar and questions. Fields and buttons on it are panes too (`OnGlass`). Tabs sit on
  `Ambient`, a faint wash of the brand colours, so the glass has something to bend.
- Compact scale: body 13.5 to 15, page titles 19, one large amount per page (34 to 38), fields and
  buttons 48 to 50 high, corners 14 to 20. Weight and space set the order, not size.
- The + button records everything: expense, income or bill. A wide window keeps the phone width.
- The dock folds and unfolds only when tapped, never by scrolling.
- Tapping a transaction shows it, with its whole note and photo. Editing or deleting is a second tap.
- Day and night switch from every tab header.
- Icons are Phosphor (MIT): regular for actions, fill for the selected tab, duotone for categories.
- A tab header holds three things: avatar, title and the day/night button. The open book is a line
  under the title; tapping it changes to the other book. Date bars have no box of their own.
- One of a few kinds is picked from icon tiles in the form (categories, asset kinds, wallets), never a dropdown.
- Home lists only bills that are overdue or due within 7 days; "Tagihan" has them all, grouped by urgency.
  Paying always goes through the sheet, because the amount often differs. Only "terlambat" is red.
- When an amount was not entered this month (a carried-over budget), the card says where it came from.
- Sign-in screens open with the gradient across the top edge and a one-line headline. Only login shows
  the budget arch: spending categories in mirrored shares around the app's name, opening once. Password rules tick while typing.
- The profile photo is changed by tapping it.
- The bundled font has its joined "fi" and "ffi" shapes removed, because they hide the dot of the i.
- "Transaksi" is an entry; "catatan" is only the note on one.
- The avatar at the top left opens the account from every tab. A date bar away from the present
  shows a chip that leads back.
- Assets are cards in a wallet, largest first. The tapped card always rises to the top and the
  previous one slides back.
- Tabs live in a floating dock; the button beside it records a transaction from any tab.
- Plus Jakarta Sans (bundled, OFL licence in `assets/fonts`), tabular figures for money.
- No invented content: no sample names, fake notifications or controls that do nothing.
- Every fetch has loading, empty, error-with-retry states; destructive actions ask first.
- Interface language: Indonesian.

Colours and component styles live in `lib/core/theme/app_theme.dart`.
