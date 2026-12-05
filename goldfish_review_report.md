# Goldfish Review Report

**Target:** `/Users/christophschneider/git/worktrees/birthdays-widget/concepts_brief.md` (`1-158`, whole file)

## Reviewer Status

| Reviewer | Status |
| --- | --- |
| `egm-design` | completed |
| `egm-codebase-details` | completed |
| `egm-zoom-out` | completed |
| `egm-comprehension` | completed |
| `egm-implementation-readiness` | completed |
| `egm-structural` | completed |
| `egm-inventive-catalyst` | completed |

**Severity breakdown (after deduplication):** 2 Blocker, 18 Major, 15 Nit.

**Overall:** The diagnosis holds up against the code. The screenshot `🎉 2 · 🎂 Johannes` is version 3 at `LockWidgets.swift:29`, and the 12-item cut at `Entry.swift:23` is real. "Every tap opens the list" is the simplest answer to complaint 1, and no reviewer wants to reopen it. Most of the cited code references are correct.

The brief is not ready for drafting. It has two problems:
- Five decisions are still open, and the "Decided" list depends on two of them.
- Several premises are wrong against this worktree: the fallback for hidden people, the claim that the cake ambiguity is new, and the status of the search PR.

**Tension between reviewers:** `egm-zoom-out` wants less scope and less code-level detail: no VoiceOver work, no test target, no round-widget change, and a cap of 2 names. `egm-implementation-readiness` and `egm-design` want more specification: a generation rule, label templates, a file list and test expectations. Both views are recorded below. The author decides how much detail a concepts brief should carry.

Synthesizer spot-checks: `ListView.swift:88` is the undo-toast overlay. The link handler is at `ListView.swift:104-108`. `Store.swift:49` searches all birthdays, hidden ones included. `LockWidgets.swift:30` already renders a bare `🎂 <count>`. `DemoData.swift:29` writes `router.open`. `ListView.swift:29/44/158/175/197` already contain the `ScrollViewReader`, the `searchRow` id and the clear-search code.

## Prioritized Findings (Blockers -> Major -> Nits)

### B1. Open decisions block the next step (drafting) - Severity: Blocker
* **Reviewer Lens:** `egm-implementation-readiness` (supported by `egm-zoom-out`, `egm-inventive-catalyst`)
* **Affected Scope:** `Lines 143-148` (also 44-49, 71, 92, 103)
* **Discrepancy Description**: Each open question decides something that gets built:
  * Q1 (bare cake count) and Q4 (name cap) decide the inline version function and its table.
  * Q3 (Add/Edit/Sync on a list link) decides the reset logic in `ListView`.
  * Q2 decides what `CircularView` shows.
  * Q5 decides the test plan and whether `project.pbxproj` gets a test target.

  A design doc drafted now would have to make these choices itself. The brief itself labels them "to decide before drafting".
* **Rationale & Recommendation**: Settle all five and move each answer into "Decided". The reviewers already suggest answers:
  * Q1: option (a), or the wider fix in M2.
  * Q2: a Non-Goal, or derive the answer from the shared summary in M5.
  * Q3: close anyway, as the birthday link already does, or one of the options in M9.
  * Q4: 2 names (`egm-zoom-out`), or a fixed number of slots (M10).
  * Q5: previews and device checks only (`egm-zoom-out`), or a test target with the cases in M11.

### B2. The fallback for unknown people rests on a wrong premise and a wrong line reference - Severity: Blocker
* **Reviewer Lens:** `egm-codebase-details` (also `egm-design`, `egm-zoom-out`)
* **Affected Scope:** `Line 85` (also 114, 119, 152)
* **Discrepancy Description**: `ListView.swift:88` is the undo-toast overlay. The handler is at `ListView.swift:104-108` and runs `if store.birthday(id) != nil { sheet = .detail(id) }`. `Store.birthday(_:)` (`Store.swift:49`) searches all of `data.birthdays`, hidden people included. So a link to a hidden person opens their card. Only a deleted id does nothing.

  The same handler also serves notification taps (`SolaBirthdaysApp.swift:136`). The fallback would therefore change what a notification for a hidden or deleted person opens. That partly contradicts Non-Goal line 119.
* **Rationale & Recommendation**: Correct the reference to `:104-108`. Define "unknown":
  * If it means deleted only, the code needs no new visibility check.
  * If it also means hidden, check `store.visible` or `!birthday.hidden`.

  Say explicitly that notification taps for unknown people also fall back to the list, and adjust line 119 to match. This goal is in the Decided scope (line 114), so an implementer following the brief as written would build the wrong check.

### M1. The stated drop rule contradicts the table - Severity: Major
* **Reviewer Lens:** `egm-design`, `egm-comprehension`, `egm-implementation-readiness`
* **Affected Scope:** `Lines 17, 32, 34, 37, 39-42, 111, 139`
* **Discrepancy Description**: The brief states the rule two ways. Line 17 says the upcoming count "is the first thing dropped". Line 42 says "once a name has been cut, the upcoming count is gone too". But rows 39-40 bring the count back after the names are gone (`🎉 1 · 🎂 2`, `🎉 3 · 🎂 2`). A one-person day with a long name shows `🎉 1 · 🎂 2` instead of `🎉 1`.

  There are two more problems:
  * Line 32 ("the longest version that fits") misdescribes `ViewThatFits`, which shows the first entry in list order that fits. Line 42 concedes the list is not sorted by length.
  * Lines 17 and 111 say upcoming birthdays "show only as a count". Row 37 keeps the names on days with no birthday today, so that is only true on birthday days.
* **Rationale & Recommendation**: Either delete the `🎉 N · 🎂 M` versions so the table follows the rule, or restate the rule: names come first, and the upcoming count only appears alongside bare counts. Change the wording to "first version in this order that fits". Rename the column to "Versions, in order of preference". Qualify lines 17 and 111 with "on days with a birthday today".

### M2. The cake-ambiguity premise is false: a bare cake count already exists - Severity: Major
* **Reviewer Lens:** `egm-design`, `egm-inventive-catalyst`
* **Affected Scope:** `Lines 44-49, 37, 144`
* **Discrepancy Description**: Line 44 says "everywhere else, a number next to the cake means days". The current inline widget already shows `🎂 3` as a people count (version 4, `LockWidgets.swift:30`) and `🎂 Ben +2` (version 2, `:28`, built at `:19-20`). The brief's own row 37 keeps both as "unchanged". `README.md:50` already documents "+N" after the popper next to "+N" after the cake. Option (a) therefore only removes half of the ambiguity.
* **Rationale & Recommendation**: Describe the ambiguity as already present, and decide on it for all rows. `egm-inventive-catalyst` proposes one grammar for the line: names, "in N" and "+N" appear on screen, and bare upcoming counts never do. The counts move into the accessibility label.
  * Birthday days: `🎉 Anna, Ben +1` → `🎉 Anna +2` → `🎉 3`.
  * Days with no birthday today: `🎂 Ben in 3; +2` → `🎂 Ben +2` → `🎂 Ben`.

  This also makes lines 17 and 111 true. It costs a release note, because it changes behavior on days with no birthday. `egm-zoom-out` prefers the smaller step: option (a) on birthday days only.

### M3. "Decided" depends on questions that are still open - Severity: Major
* **Reviewer Lens:** `egm-structural`, `egm-comprehension`, `egm-implementation-readiness`, `egm-design`
* **Affected Scope:** `Line 139` against `Lines 34-40, 144, 147`
* **Discrepancy Description**: "The line order as in the table above" is marked decided. But row 40 assumes 3 names (Q4 is still open), and rows 39-40 contain `🎂 2`, which Q1 (a) would remove and Q1 (b) would extend.
* **Rationale & Recommendation**: Settle Q1 and Q4 and redraw the table. Until then, mark line 139 "decided: names before the upcoming count; table rows subject to Q1 and Q4".

### M4. The table gives examples, not a rule for building versions - Severity: Major
* **Reviewer Lens:** `egm-implementation-readiness`, `egm-design`
* **Affected Scope:** `Lines 32-42`
* **Discrepancy Description**: Five rows are not enough to implement from. Missing cases:
  * 2 today with 1+ upcoming, which is the tester's own screenshot case. On that day Johannes is now never named, even when there is room.
  * 2+ today with 0 upcoming.
  * More people today than the cap.

  The name separator is also unspecified. "Anna, Ben, Clara" uses commas, while the VoiceOver example uses "und". `HomeWidgets.swift:200` uses `.formatted(.list(type: .and))`, which is wider in German.
* **Rationale & Recommendation**: Write the rule as an ordered algorithm over `(names[0..<cap], todayCount, soonCount)`. Fix the separator: a plain ", " join is narrower. Add the missing rows. The algorithm then doubles as the test oracle for the planned pure function.

### M5. One summary is needed from the uncut list, not just corrected counts - Severity: Major
* **Reviewer Lens:** `egm-inventive-catalyst`, `egm-implementation-readiness`, `egm-design`
* **Affected Scope:** `Lines 51, 55, 71, 114, 153`
* **Discrepancy Description**: Line 55 says the spoken label names everyone. Step 3 only fixes the counts before `prefix(12)` (`Entry.swift:23`), so with more than 12 people today the label cannot name them all. `InlineView`, `CircularView` and `RectangularView` each derive their own summary from `entry.items`. Four related problems get fixed in four places: the counts, the label, the round widget hiding people, and the inline versions.
* **Rationale & Recommendation**: In `BirthdayEntry.init`, build one data-only summary from the full list: all of today's people, the upcoming count, and the next upcoming person with their days. The inline versions, the round badge and the spoken sentence all read from it. Keep it free of formatting and WidgetKit. Alternatively, cap the spoken names and say so.

### M6. VoiceOver labels are unspecified, and they extend the scope - Severity: Major
* **Reviewer Lens:** `egm-implementation-readiness` (specification), `egm-zoom-out` (scope)
* **Affected Scope:** `Lines 55, 105, 115`
* **Discrepancy Description**: Line 55 extends the labels to the round and rectangular widgets, but gives wording (English and German) only for the inline widget. It doesn't say how labels attach (one combined element, or one label per row), and it doesn't name `Shared/Localizable.xcstrings`. The widgets have no accessibility modifiers today, and neither complaint asks for them.
* **Rationale & Recommendation**: Either specify an English and German template for each family plus the attachment method, or (`egm-zoom-out`) limit this change to the inline label and move the other families to a follow-up.

### M7. The search PR #7 premise is stale for this worktree - Severity: Major
* **Reviewer Lens:** `egm-codebase-details` (proposed Blocker), `egm-zoom-out`, `egm-design`, `egm-implementation-readiness`, `egm-inventive-catalyst`
* **Affected Scope:** `Lines 93-94, 151`
* **Discrepancy Description**: The worktree already has what the brief attributes to the open PR #7:
  * the plain `TextField` with `query` and `@FocusState searching` (`ListView.swift:11-12, 160-191`)
  * a `ScrollViewReader` (`:29-34`)
  * the `searchRow` id (`:44, :158`)
  * the Mac's ⌘F `proxy.scrollTo` (`:195-205`)
  * the clear-and-unfocus code (`.onExitCommand { query = ""; searching = false }`, `:175`)

  Step 1 "Merge the search PR" looks stale. The actual work is undescribed:
  * The router handler sits in `list` (`:104`), outside the `ScrollViewReader` closure, so the proxy has to be passed in or the handler moved.
  * The header row (`:144-156`) has no id.

  The GitHub status of the PR itself could not be checked.
* **Rationale & Recommendation**: Say which branch the brief builds on, and drop or reword step 1. Reuse the existing reader and clear code. Add a header-row id and describe how the proxy reaches the handler.

### M8. Files and call sites are missing from the scope - Severity: Major
* **Reviewer Lens:** `egm-codebase-details`, `egm-implementation-readiness`, `egm-design`, `egm-zoom-out`
* **Affected Scope:** `Lines 69, 81-85, 150-157`
* **Discrepancy Description**: The brief has no file list. These are missing:
  * `DemoData.swift:29` (`router.open = …`, the DEBUG screenshot path). Renaming the property to `Router.route` breaks the build there.
  * `README.md:48` ("jede Zeile öffnet ihren Geburtstag"), which goes stale when the row links go.
  * `README.md:52`, if Q2 changes the round widget.
  * The `DeepLink` doc comment at `Storage.swift:125`.
  * The variant comments at `LockWidgets.swift:13, 16-17`.
  * `Shared/Localizable.xcstrings`.
  * `Shared/Storage.swift:125-135`, where the new link parsing belongs. The brief only says "plain functions in `Shared/`".
* **Rationale & Recommendation**: Add a file list (path → change) to Staging, and add `DemoData.swift` to step 2. Note that `Shared/` is a synchronized group, so a new file there needs no pbxproj edit, but a test target does.

### M9. Q3 (Add/Edit/Sync) offers only "close and lose" or "leave open" - Severity: Major
* **Reviewer Lens:** `egm-inventive-catalyst`, `egm-zoom-out`
* **Affected Scope:** `Line 92, Line 146`
* **Discrepancy Description**: Closing throws away input held in `@State` without warning (EditView `name`/`date`/`knowsYear`, SyncView `chosen`). Leaving sheets open breaks the one rule. The plan also makes this more frequent: the empty, locked and all-hidden states will now send a link where they send nil today (line 61).
* **Rationale & Recommendation**: Three ways to resolve it:
  * Simplest (`egm-zoom-out`): close anyway with `sheet = nil`, exactly as the birthday link does today (`ListView.swift:106`). Revisit if users complain.
  * Inventive A (`egm-inventive-catalyst`): close only sheets that can be reopened without loss. EditView and SyncView report a dirty flag, and dirty sheets stay open.
  * Inventive B (`egm-inventive-catalyst`): persist drafts in `@SceneStorage` or the Store, so every sheet can close without loss.

  Whichever you choose, apply it to both link types.

### M10. The brief's analysis already answers the name cap; fixed slots avoid the ForEach risk - Severity: Major
* **Reviewer Lens:** `egm-zoom-out`, `egm-inventive-catalyst`
* **Affected Scope:** `Lines 30, 40, 57, 147`
* **Discrepancy Description**: The brief says the three-name version "will almost never be shown", and that "as many as fit" in practice means two names, maybe three. Yet Q4 stays open, and the unproven `ForEach`-in-`ViewThatFits` risk is kept alive. A product cap is being used to work around a technical unknown.
* **Rationale & Recommendation**: Either decide on 2 names with a fixed list (`egm-zoom-out`), or have the pure function return an ordered array that fills a fixed number of `ViewThatFits` slots (`line(v[0])`…`line(v[5])`, with unused slots repeating the shortest version). That keeps the proven form and turns the cap into one constant. Then delete the paragraph at line 57.

### M11. The test plan has no expected results, and code placement depends on Q5 - Severity: Major
* **Reviewer Lens:** `egm-implementation-readiness`, `egm-zoom-out`
* **Affected Scope:** `Lines 99-106, 148, 153`
* **Discrepancy Description**: Previews and device checks are listed, but none has a pass/fail criterion. Missing expectations include:
  * each table row, more people than the cap, and more than 12 people
  * link parsing for `list`, a valid `birthday/<uuid>`, an invalid uuid, an unknown host and another scheme
  * the Mac with its window closed

  The line versions move to `Shared/` only to be testable, but whether a test target exists is still open. The versions are also used only by the widget.
* **Rationale & Recommendation**: Settle Q5 and list the expected results either way. Options:
  * `egm-zoom-out`: keep the versions in the widget target, and put only `DeepLink` in `Shared/`.
  * The M5 summary approach: a pure function in `Shared/` with tests.

### M12. The brief never lists which widgets exist - Severity: Major
* **Reviewer Lens:** `egm-comprehension`
* **Affected Scope:** `Lines 18, 44, 55, 60, 69, 71, 77, 112, 121, 129`
* **Discrepancy Description**: "Every tap on every widget" is the central rule, but the widget set is never listed. The small Home Screen widget is never named. "Round" and "rectangular" are never tied to `accessoryCircular` and `accessoryRectangular`, and "top area" (line 129) is undefined. It is also unclear whether the VoiceOver labels cover the Home Screen widgets.
* **Rationale & Recommendation**: Add an early table with one row per widget: family, location, what it shows, current tap, new tap.

### M13. Goals, Decided and Open don't map onto each other - Severity: Major
* **Reviewer Lens:** `egm-structural`, `egm-comprehension`, `egm-implementation-readiness`, `egm-zoom-out`
* **Affected Scope:** `Lines 71, 110-121, 138-148`
* **Discrepancy Description**: Several Goals have no Decided entry:
  * the same behavior on the Mac (line 77 says only "the reviewers prefer")
  * keeping the old link
  * `Router.route`
  * the unknown-person fallback
  * counts computed before the cut
  * the VoiceOver labels

  The round-widget display change (line 71, Q2) is in neither Goals nor Non-Goals. Non-Goal line 121 (rectangular rows) is never discussed. Line 114 bundles two unrelated goals.
* **Rationale & Recommendation**: Map every Goal to exactly one Decided or Open item. Place the round widget in Goals (conditional on Q2) or in Non-Goals (`egm-zoom-out` recommends Non-Goals). Explain or drop line 121.

### M14. No Risks & Mitigations section - Severity: Major
* **Reviewer Lens:** `egm-structural`, `egm-design`, `egm-codebase-details`
* **Affected Scope:** Whole document (risks scattered at lines 51, 57, 69, 77, 81, 85, 92)
* **Discrepancy Description**: The standard requires risks to be stated with their mitigations. Here they appear only as bold lead-ins inside Analysis. Security is never mentioned, although `solabirthdays://list` can be called by any app or web page and triggers a reset that discards typed input.
* **Rationale & Recommendation**: Add a short H2 between Alternatives and Key Decisions. Give each risk an impact, a mitigation and an owning step, and include one line on deep-link input.

### M15. Alternatives are attributed to the author, lack trade-offs, and have no common format - Severity: Major
* **Reviewer Lens:** `egm-structural`, `egm-design`, `egm-codebase-details`
* **Affected Scope:** `Lines 125-134`
* **Discrepancy Description**: Four entries say "Rejected by author" with no link. Line 126 ("names beat the upcoming count") is a preference, not a trade-off. Line 128 restates the principle instead of weighing the cost the brief admits at line 69. Entries start in four different ways, and line 130 is a fallback, not a rejection.
* **Rationale & Recommendation**: Drop "by author". Give each entry the same shape: Option, Status (Rejected / Superseded / Fallback), Reason. For line 126, a possible reason: in 15-18 characters, a second name answers complaint 2 and a count does not. Move the line-130 fallback into Staging (see N1).

### M16. The proposed design is spread through "Analysis" - Severity: Major
* **Reviewer Lens:** `egm-structural`
* **Affected Scope:** `Lines 22-106`
* **Discrepancy Description**: The design is scattered through what reads as review commentary ("Seven reviewers looked at the plan…"). Its parts are the `DeepLink` value (81), `Router.route` (83), the `ListView` reset (87-97), the pure functions (101) and the count fix (51, 153).
* **Rationale & Recommendation**: Add a "Proposed Design" section that states the components and the flow: widget → URL → `onOpenURL` → `Router` → `ListView`. Keep the reviewer discussion and the risks separate from it.

### M17. Text that depends on an earlier conversation or draft - Severity: Major
* **Reviewer Lens:** `egm-comprehension`, `egm-structural` (also `egm-zoom-out`, `egm-design`)
* **Affected Scope:** `Lines 24, 30, 63-67, 83`
* **Discrepancy Description**: "each starting without this conversation", "rules stated as a principle with exceptions", "'As many names as fit'" (quoted, but never stated in this document), "Before, the reviewers objected… Two of their objections no longer apply", "no tap table, no group check" and "two flags" all answer a draft that the reader never sees.
* **Rationale & Recommendation**: Remove the history, or restate it as properties of the design ("no tap target depends on the day; the round widget never opens one of several people"). Point to Alternatives lines 127-128.

### M18. "Today" has two meanings - Severity: Major
* **Reviewer Lens:** `egm-comprehension`
* **Affected Scope:** `Lines 18, 36, 51, 60, 92`
* **Discrepancy Description**: "Today" means both the birthday date and "in the current app". Line 18 ("which open that person's card today") can be read as "the person whose birthday is today".
* **Rationale & Recommendation**: Use "currently" for existing behavior. Keep "today" for the date only. In row 36, write "(unchanged)".

### N1. The minimal fix for the tester ships last - Severity: Nit
* **Reviewer Lens:** `egm-inventive-catalyst`, `egm-structural`
* **Affected Scope:** `Lines 130, 150-157`
* **Discrepancy Description**: Reordering the five existing versions fixes complaint 2 and depends on nothing else. It is only a "fallback" and only arrives at step 5.
* **Rationale & Recommendation**: Ship the reorder as step 0, and let the full redesign replace it later. The cost is one extra round of device checks.

### N2. The two-tap cost is overstated - Severity: Nit
* **Reviewer Lens:** `egm-inventive-catalyst`
* **Affected Scope:** `Line 69`
* **Discrepancy Description**: The brief calls the card "the likely goal (to call or send a message)". `DetailView` has no call or message action. TodayCard already shows the name, "Today" and the age (`ListView.swift:421-451`).
* **Rationale & Recommendation**: State what is actually lost: reminder settings and the birth date move one tap further away. If calling or messaging becomes a goal, put the action on the TodayCard itself.

### N3. The old link's lifetime and the rollback case - Severity: Nit
* **Reviewer Lens:** `egm-design`, `egm-codebase-details`, `egm-implementation-readiness`
* **Affected Scope:** `Line 81`
* **Discrepancy Description**: Seven days is the upper bound. In practice the timeline refreshes one minute after the first midnight (`Provider.swift:28`), and `Store.reload()` reloads all timelines when the app becomes active (`Store.swift:62`, `SolaBirthdaysApp.swift:51-54`). After a rollback, the new timelines keep sending `list`, which the old app ignores (`Storage.swift:131-134`). The app then reopens as it was left.
* **Rationale & Recommendation**: Add one clause on each point, and state the rollback behavior as accepted.

### N4. `Router.sheet` is a second routing channel - Severity: Nit
* **Reviewer Lens:** `egm-codebase-details`, `egm-design`
* **Affected Scope:** `Line 83`
* **Discrepancy Description**: `Router.sheet` (`SolaBirthdaysApp.swift:71`) is set by the Mac menu commands (`:81-88`) and handled at `ListView.swift:98-102`. "One property means … can't fight" only covers notification against widget.
* **Rationale & Recommendation**: Say whether a list link clears a pending `router.sheet`, or fold the menu sheets into `route`.

### N5. iPad is not covered - Severity: Nit
* **Reviewer Lens:** `egm-design`
* **Affected Scope:** `Line 105`
* **Discrepancy Description**: The app sets `TARGETED_DEVICE_FAMILY = "1,2"` (`project.pbxproj:272/314`), and iPadOS has Lock Screen inline widgets. The device checks cover iPhones only.
* **Rationale & Recommendation**: Add an iPad check, or exclude iPad explicitly.

### N6. The round widget also hides people who share a future date - Severity: Nit
* **Reviewer Lens:** `egm-codebase-details`
* **Affected Scope:** `Line 71, Line 145`
* **Discrepancy Description**: `CircularView` shows only `entry.items.first` whatever the day count (`LockWidgets.swift:108-122`).
* **Rationale & Recommendation**: Widen Q2 to cover this, or mark it out of scope.

### N7. Name order is not locale-aware - Severity: Nit
* **Reviewer Lens:** `egm-codebase-details`
* **Affected Scope:** `Line 53`
* **Discrepancy Description**: `Models.swift:103` sorts by plain `String <` on the full name, while the line shows `shortName`s. Ä/Ö/Ü sort after Z. The brief's claim itself is correct, and the list uses the same order.
* **Rationale & Recommendation**: Note it, or switch to a localized comparison in a separate change.

### N8. Existing code to reuse - Severity: Nit
* **Reviewer Lens:** `egm-codebase-details`
* **Affected Scope:** `Lines 55, 81, 101`
* **Discrepancy Description**: The brief doesn't mention code it can reuse:
  * `[Upcoming].names` (`HomeWidgets.swift:197-201`) already builds "Anna, Ben and Clara" / "Anna, Ben und Clara".
  * `Shared/Texts.swift` holds the shared localized helpers.
  * `DeepLink.url`/`id(from:)` already exist (`Storage.swift:126-135`).
  * The `solabirthdays` scheme is already registered (`Config/SolaBirthdays-Info.plist:18`, `Config/SolaBirthdays-macOS-Info.plist:14`), so `list` needs no plist change.
* **Rationale & Recommendation**: Name these as the places to extend.

### N9. The count fix is an independent, existing bug - Severity: Nit
* **Reviewer Lens:** `egm-zoom-out`
* **Affected Scope:** `Line 51, Line 114, Line 153`
* **Discrepancy Description**: The `prefix(12)` bug already makes "+X" too low today. It does not depend on the redesign.
* **Rationale & Recommendation**: Keep it, but frame it as a separate fix so it doesn't hold up the rest.

### N10. Implementation detail at the wrong level for a concepts brief - Severity: Nit
* **Reviewer Lens:** `egm-zoom-out` (opposed in part by `egm-implementation-readiness`)
* **Affected Scope:** `Lines 57, 83, 93-94, 106`
* **Discrepancy Description**: `onChange(…, initial: true)`, the flag-failure argument, `query = ""` plus dropping focus, `ScrollViewReader` ids and the exact `simctl` command are code-level choices.
* **Rationale & Recommendation**: Compress each to one sentence in the brief, and carry the detail into the design doc.

### N11. Ambiguous numbering, labels and figures - Severity: Nit
* **Reviewer Lens:** `egm-structural`, `egm-comprehension`
* **Affected Scope:** `Lines 13, 30, 44-49, 81, 144`
* **Discrepancy Description**:
  * "Version 3" (line 13) counts the current code, while "Version 1 below" (line 30) refers to the new table, which has no numbers.
  * Q1 lists options (a)/(b)/(c) without labels and in a different order.
  * "2n+2" leaves n undefined.
  * "up to 7 days" gives no source.
* **Rationale & Recommendation**: Define "versions" as `ViewThatFits` fallbacks at first use, and refer to table rows instead of numbers. Reuse the (a)/(b)/(c) labels in Q1. Define n and give the source of the 7 days.

### N12. App concepts and identifiers are never introduced - Severity: Nit
* **Reviewer Lens:** `egm-comprehension`
* **Affected Scope:** `Lines 51, 53, 60, 69, 77, 92, 95, 101, 132, 153, 156`
* **Discrepancy Description**: These are used without introduction: TodayCards, "all hidden", the hidden list, "locked after restart", Sync, the Undo toast, "that group", `Router` (used at 77, defined at 83), `DeepLink.listURL`, `today`/`soon`, and `BirthdayEntry` versus `Entry.swift`. Line 69 also assumes the reader knows that per-element `Link` works only in medium and large widgets.
* **Rationale & Recommendation**: Add one clause for each at first use.

### N13. Mac terminology - Severity: Nit
* **Reviewer Lens:** `egm-comprehension`
* **Affected Scope:** `Lines 77, 116`
* **Discrepancy Description**: macOS has no "Home Screen".
* **Rationale & Recommendation**: Use the macOS term (desktop / Notification Center widgets).

### N14. Row links: the cheapest exception if scope needs trimming - Severity: Nit
* **Reviewer Lens:** `egm-zoom-out`
* **Affected Scope:** `Lines 18, 61, 69, 112, 128`
* **Discrepancy Description**: A medium or large row always shows exactly one person, so complaint 1 cannot occur there. Removing `Link` (`HomeWidgets.swift:76`) gives up a working shortcut that nobody complained about. This is noted for the record, not to reopen the decision.
* **Rationale & Recommendation**: If the decision stands, add `README.md:48` to step 6 (see M8).

### N15. Markdown and formatting - Severity: Nit
* **Reviewer Lens:** `egm-structural`
* **Affected Scope:** `Lines 3-4, 44-45, 63-64, 93, 103-104, 138, 143, 150, 156`
* **Discrepancy Description**:
  * Bold pseudo-headings stand in for H3s in Key Decisions.
  * H3 titles mix styles ("macOS is affected").
  * Lists start without a blank line before them.
  * PR #7 is never linked.
  * `README.md:50` appears only in step 6, with no reason given.
  * The metadata has no Status field.
* **Rationale & Recommendation**: Turn the pseudo-headings into H3s and use one style for H3 titles. Add the blank lines. Link the PR once. Say what is wrong at `README.md:50`. Add "Status: Concept, open decisions".
