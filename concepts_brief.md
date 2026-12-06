# Widgets: today's names first, and taps that open the list

* **Author:** Christoph Schneider
* **Date:** 2026-12-05
* **Status:** Implemented on branch `widget-today-first` after a second Goldfish review (`goldfish_review_report.md`). The five open questions were decided overnight by Claude, following the reviewers' suggestions; see "Decisions after the second review" at the end. Each is easy to reverse.

## Overview

A tester liked the line next to the date above the iPhone clock (the `accessoryInline` Lock Screen widget) and asked for two changes:

1. "Today two people have their birthday. When I tap it, the first one's card opens. It would be better to land on the main page when several people have a birthday."
2. "It would be better to show the names of the people whose birthday is today rather than the ones in the future. I can't see who has a birthday today, but I can see who's coming up."

The screenshot shows `Sun 22  🎉 2 · 🎂 Johannes`. That is version 3 of the five versions in `SolaBirthdaysWidget/LockWidgets.swift:26-32`. The code has no version that keeps today's name and drops the upcoming person's name, so the upcoming name outlasts today's. Complaint 2 is a bug in the order of the versions, not a lack of space. The line had room for "Johannes", so it would have had room for `🎉 Anna +1`.

The plan:

* **The line above the clock** names today's people first. Birthdays in the next 7 days show only as a count, and that count is the first thing dropped.
* **Every tap on every widget** opens the app on the main list: open cards closed, search cleared, scrolled to the top. That includes the rows of the medium and large Home Screen widgets, which open that person's card today.

This is for everyone who uses the Lock Screen or Home Screen widgets. The value: on a birthday day, a glance shows who it is, and a tap always does the same thing.

## Analysis

Seven reviewers looked at the plan, each starting without this conversation. None found a reason to stop. Their objections are about scope, about rules that were stated as a principle with exceptions, and about parts of the app the plan touches without saying so.

### The line above the clock

**The minimal fix is small.** Putting the "today's name" versions ahead of every version that names an upcoming person fixes the screenshot case. Everything beyond that (several names, the upcoming count) needs its own reason.

**There is very little space.** `🎉 2 · 🎂 Johannes` fit after "Sun 22", but `🎉 Anna +1 · 🎂 Johannes` did not. That leaves roughly 15–18 characters, and less in German ("So. 22."), with larger Lock Screen fonts, or with long names. Version 1 below (three names plus the count) will almost never be shown. "As many names as fit" sounds open-ended, but in practice it means two names, maybe three. The reviewers suggested capping it at 2–4 names, so the code tries a fixed, short list of versions instead of about 2n+2 of them.

**What the line shows, by case.** The longest version that fits is shown. "Upcoming" means days 1–7, not counting today.

| Today | Upcoming | Versions, longest first |
|---|---|---|
| 0 | 0 | nothing (as today) |
| 0 | 1+ | unchanged: `🎂 Ben in 3; +2` → `🎂 Ben +2` → `🎂 3` |
| 1 | 0 | `🎉 Anna` → `🎉 1` |
| 1 | 1+ | `🎉 Anna · 🎂 2` → `🎉 Anna` → `🎉 1 · 🎂 2` → `🎉 1` |
| 3 (Anna, Ben, Clara) | 2 | `🎉 Anna, Ben, Clara · 🎂 2` → `🎉 Anna, Ben, Clara` → `🎉 Anna, Ben +1` → `🎉 Anna +2` → `🎉 3 · 🎂 2` → `🎉 3` |

`🎉 Anna +2 · 🎂 2` never appears: once a name has been cut, the upcoming count is gone too. With short names, `🎉 3 · 🎂 2` is wider than `🎉 Anna +2` and will be skipped. That does no harm: it only shows when the names are long.

**A cake with a bare number is ambiguous.** (The second review found that the current line already shows `🎂 3` and `🎂 Ben +2`, so this ambiguity is not new.) Elsewhere in the widgets, a number next to the cake means days (`🎂 Ben in 3`, and the round widget's cake with a number). It can also read as an age. "+2" means "2 more people today" after the party popper but "2 more in the next 7 days" after the cake. There are three ways to handle it:
* (a) drop the upcoming part entirely on days with a birthday today
* (b) on a one-person day, try `🎉 Anna · 🎂 Ben in 3` first
* (c) keep the bare count and accept the ambiguity

This needs a decision.

**The counts would be wrong on busy days.** `Entry.swift:23` keeps only the next 12 birthdays, and `today`/`soon` are filtered from that shortened list. With more than 12 people today plus the next 7 days, "+X" and the cake count come out too low. Today nobody notices. Once the counts are the main thing the line shows, they need to be computed before the cut.

**Names follow the list's order** (by date, then by full name; `Models.swift:103`), so the people who get named are the ones on the first TodayCards. Two people with the same first name read as "Anna, Anna", which is acceptable.

**VoiceOver reads the icons as "party popper 3, birthday cake 2".** The widgets have no accessibility labels. The sentence rejected for the screen can become the spoken label instead, naming everyone whichever version is shown. For example: "Birthday today: Anna, Ben and Clara. 2 more in the next 7 days." / "Heute Geburtstag: Anna, Ben und Clara. 2 weitere in den nächsten 7 Tagen." This also applies to the round and rectangular widgets.

**Unproven in code:** building a variable number of versions with `ForEach` inside `ViewThatFits` in an inline widget. Only fixed versions are proven to work there. A cap on the number of names (see above) avoids the question. Otherwise, check it on a device first.

### Taps

**One rule: every tap opens the list.** That holds for every widget, every day and every state, including "no birthdays", "all hidden" and "locked after restart" (today those reopen the app as it was left). Rows in the medium and large widgets lose their own links (`HomeWidgets.swift:76`).

Before, the reviewers objected to a rule with exceptions. Two of their objections no longer apply:
* **Taps that change with the day.** There aren't any now.
* **The round widget's tap opening one of several people.** It opens the list now.

This also removes most of the code risk: no tap table, no group check per widget, no tap logic to test. Each widget gets the same `widgetURL`.

**What it costs.** Reaching a person's card always takes two taps, including on a birthday day, when the card is the likely goal (to call or send a message). Today's people are the first cards in the list, so the second tap is at the top of the screen. The medium and large rows, where iOS can tell rows apart, give up a working shortcut. `README.md:54` says a tap opens the birthday and needs updating.

**Still open for the round widget: what it shows.** On a day with two birthdays, it shows the party popper and Anna, and Ben is not shown at all. That is complaint 2 in a different widget. One more check would fix it: show "+1", or the count, when two or more people share the date.

**Notifications are not widgets.** Tapping a birthday notification keeps opening that person's card (`SolaBirthdaysApp.swift:136`).

### macOS is affected

The Home Screen widget, the link handling, `Router` and `ListView` are shared with the Mac (`Provider.swift:40-57`, `SolaBirthdaysApp.swift:47-49`). The tap change ships there too, unless it is fenced off with `#if os(iOS)`. That includes the rows losing their links. The reviewers prefer the same behavior on both platforms. That means adding Mac checks: a link arriving while the window is closed, and while a sheet is open.

### The link and the app

**A new link, the old one kept.** Add `solabirthdays://list` next to `solabirthdays://birthday/<id>`, parsed into one value: either a birthday or the list. The widgets stop sending the old link, but the app has to keep accepting it. Widget timelines already handed to iOS hold it for up to 7 days after the update, and other links to the app may use it. Nothing is stored, so rolling back is safe.

**One route, not two flags.** `Router.open: UUID?` becomes `Router.route` (birthday or list). It is set, handled with `onChange(…, initial: true)` and cleared, like today. One property means a notification tap and a widget tap can't fight over which wins. A true/false flag that is never reset would fail: a second tap changes nothing, so nothing fires.

**Unknown people fall back to the list.** Once the widgets only send the list link, this matters only for old timelines and other old links. If a link names someone who has been deleted, the handler (`ListView.swift:104-108` before this change) does nothing at all and leaves any open sheet open; a hidden person's card opened anyway, because `Store.birthday` finds hidden people too. Opening the list instead is the safe choice.

**What "main list" resets:**

| State | On a list link |
|---|---|
| Open card, settings, hidden list | closed |
| Add, Edit (inside a card), Sync in progress | **open question**: closing them throws away what was typed or selected, without a warning. The birthday link already does this today. |
| Search text | cleared. The field is a plain `TextField` in `ListView` (open PR #7), so clearing it is `query = ""` plus dropping focus. It has to run inside `ListView`. |
| Scroll position | back to the top. This needs a `ScrollViewReader` and an id on the header row (PR #7 adds one for the search field). |
| Undo toast | left alone |

On a cold start, the list is already at the top with nothing open, so the reset only matters when the app is still running.

### Where the logic lives and how to test it

With one tap rule, the widgets need no tap logic: each sets `widgetURL(DeepLink.listURL)`. What is left to put into plain functions in `Shared/`, where they can be tested without a device, is the list of line versions and the building and parsing of links.

The project has no test target. Whether to add one (Swift Testing) for this is open. All reviewers agree on:
* previews of every widget size with 1, 2, 3 and 12 people today and long German names
* device checks on the smallest and largest iPhone in English and German, with large Lock Screen fonts and VoiceOver
* `xcrun simctl openurl booted solabirthdays://list` with the app cold and running: nothing open, a card open, Edit open, Add with text typed, search active, scrolled down

## Goals vs. Non-Goals

* **In-Scope Goals:**
  * The line above the clock names today's people first and shows upcoming birthdays only as a count, dropped first.
  * A new list link. Every tap on every widget opens it, including the medium and large rows.
  * The app handles the list link: closes cards, clears the search, scrolls to the top.
  * Counts are correct beyond 12 people. Unknown people fall back to the list.
  * VoiceOver labels for the Lock Screen widgets.
  * Same behavior on the Mac's Home Screen widget, no Mac-specific design work.
* **Out-of-Scope Non-Goals:**
  * Opening a person's card from any widget.
  * Changing what a notification tap opens. It still opens that person's card.
  * A separate "today" screen. The list already starts with today's people.
  * Showing more than three rows in the rectangular widget.

## Alternatives Weighed

* **Words such as "2 birthdays today" on the line.** Rejected by author: icons are enough, and the sentence is longer than the name it would replace. It moves to the VoiceOver label instead.
* **The upcoming count before the second name.** Rejected by author: names beat the upcoming count.
* **A card when the tapped area shows one person, the list when it shows several.** Rejected by author: a tap always does the same thing. Day-dependent targets are hard to learn, and the round widget hides other people on the same day.
* **A card only where a spot can only ever show one person (the medium/large rows), the list everywhere else.** Rejected by author for the same reason: one rule for every widget.
* **Each person in a medium or large widget's top area separately tappable.** Not needed once every tap opens the list, and it would have needed a redesign of that area.
* **Reorder the existing versions only.** Fixes the screenshot, but still shows only one name plus "+1" and keeps the upcoming person's name on birthday days. Kept as the fallback if the rest slips.
* **No link at all (`widgetURL` nil) instead of a list link.** It costs nothing, but a running app reopens as it was left, with a card open. That fails complaint 1.
* **A list link that carries the date.** Not needed: the list is sorted by next date, so that group is already at the top.
* **Letting the app decide between card and list.** Rejected: the app could disagree with what the widget showed.
* **Rotating which name is shown across the day's timeline entries.** Rejected: on a random glance it looks like a bug.

## Key Decisions & Staging for Next Steps

**Decided**
* The line order as in the table above. Names before the upcoming count, icons instead of words.
* Every tap on every widget opens the list, rows included. Notifications still open the person.
* "Main list" means cards closed, search cleared, scrolled to the top.

**Open, to decide before drafting**
1. A cake with a bare count on birthday days: keep it, drop the upcoming part, or try `🎂 Ben in 3` first?
2. The round widget on a day with 2+ birthdays: show "+1" or the count, or keep showing only the first person?
3. A list link that arrives while Add, Edit or Sync is open: close it anyway, or leave it open?
4. How many names at most: 2, 3 or 4?
5. A test target now, or previews and device checks only?

**Suggested order** (each step builds and can ship):
1. Merge the search PR (#7).
2. Link and router: `solabirthdays://list`, `Router.route`, the reset in `ListView`, unknown people fall back to the list. No widget sends the new link yet.
3. Count fix in `BirthdayEntry`, plus the plain function for the line versions.
4. Every widget sends the list link; the row links go.
5. The new line order and the VoiceOver labels.
6. German strings, README (`:50`, `:54`), the widget description at `Provider.swift:66`, stale comments (`HomeWidgets.swift:41`, `LockWidgets.swift:5-6`).
7. Device checks, release notes.

## Decisions after the second review

The second Goldfish review (7 of 7 reviewers, `goldfish_review_report.md`) found two blockers: the five open questions, and the wrong premise about unknown people. Decided as follows, each with the reviewers' suggested answer; all are cheap to change.

1. **Bare cake count: keep it (c).** The current line already shows `🎂 3`, so it is not a new ambiguity. The VoiceOver label says it in words. The rule, restated so it matches the table: on a day with birthdays, the upcoming count appears only next to *all* of today's names or next to the bare count of today's people; once a name is cut, it is gone. `ViewThatFits` shows the *first* version in this order that fits.
2. **Round widget with 2+ people on the first date: "Anna +1".** One line of code, also covers a shared future date (review N6). VoiceOver names everyone on that date.
3. **A list link while Add, Edit or Sync is open: close anyway**, as the birthday link always did. Revisit if anyone complains (review M9 has two ways to keep drafts).
4. **At most 3 names**, built by a plain function (`SolaBirthdaysWidget/InlineLine.swift`) into at most 6 versions, which fill 6 fixed `ViewThatFits` slots. Unused slots repeat the shortest version. This avoids the unproven `ForEach` inside `ViewThatFits`.
5. **No test target.** `tools/check_inline_line.sh` compiles `InlineLine.swift` with a small test (every table row, the tester's 2-today case, more people than names, more than 12 people) and runs without a device.

Also decided:

* **"Unknown" means deleted or hidden.** Both open the list. This applies to notification taps too, so a stale notification for a person who has since been hidden opens the list rather than their card (hidden people get no new reminders).
* **The counts come from the full list.** `BirthdayEntry` keeps `today`, `nextSoon`, `soonCount` and `firstGroupCount` from the whole list before the 12-item cut.
* **VoiceOver:** labels for the line above the clock and the round widget (where icons and bare numbers stand alone). The rectangular and Home Screen widgets already show names and words.
* **Mac:** same behavior (one widget, list link). The Mac app compiles; the Mac checks below are still to do.
* **Search PR #7** is already merged; the reset reuses its `ScrollViewReader`, plus an id on the header row.
* **Undo toast and Mac menu sheets:** the toast stays; a pending menu sheet (`router.sheet`) is dropped.

Checked: `tools/check_inline_line.sh` (10 cases pass); iPhone simulator and Mac build; in the simulator, a list link with a card open closes it and shows the list from the top, and a birthday link with a broken id opens the list (`-demoLink`, a debug launch argument, because `simctl openurl` stops at an "Open in …?" prompt).

Still to check on a device: the line above the clock in English and German on the smallest and largest iPhone with large Lock Screen text; VoiceOver on both Lock Screen widgets; a list link while searching and scrolled down; Add with text typed; the Mac desktop widget with the window closed.
