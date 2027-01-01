# NetScope — Batch 1 Product Usability Audit

**Audience:** Product owner, design, engineering  
**Baseline:** `feature/usability-product-clarity` at commit `7058313`  
**Audit date:** 1 January 2027  
**Status:** READ-ONLY audit. No application, test, schema, dependency, configuration, or branch changes were made. This report is the only new file.

---

## 1. Executive summary

This audit reviews NetScope from the perspective of a non-technical dorm resident: someone who wants to know how much Wi-Fi data they have used, label usage by network, add missed usage, and trust a daily limit alert without understanding networking or Android internals.

**Bottom line:** No P0 blocker was found. The core monitoring, recovery, reporting-day, and alert rules are present and coherent in code. The highest-risk problems are not missing calculations; they are **trust and comprehension gaps between what the app shows and what it actually means or guarantees**.

There are **23 findings**:

- **P0 blockers:** 0
- **P1 high:** 9
- **P2 medium:** 13
- **P3 low:** 1

The P1 themes are:

1. **Recovered usage can be reassigned like verified usage** even though recovered records are defined as unverified and Unassigned. This needs an explicit product decision before implementation.
2. **Date-only manual entries are displayed as impossible noon-to-noon, zero-duration sessions** in History, contradicting the cleaner Session Details view.
3. **“Today” means different things in different places** without scope labels: the Dashboard overview includes manual entries, while Daily Alerts count only Measured + Recovered and exclude Manual.
4. **Alert availability is not honestly surfaced.** The Dashboard alert card does not know whether notifications are allowed; the Alerts page never requests notification permission in context; and “permission denied” is shown even when the user was never asked.
5. **The background limitation is not disclosed.** Copy says alerts “can be delivered on this device,” but evaluation only reconciles when Flutter resumes or syncs. Some sync paths, such as History refresh, do not evaluate alerts at all.
6. **Stale data across tabs and after manual entry.** History is built once and kept alive in an `IndexedStack`; returning to Dashboard after adding manual usage does not refresh its overview; Usage Analysis does not reload when shown.
7. **Wi-Fi network name failure is silent.** If location permission is denied or the SSID cannot be read, the UI still says only “Wi-Fi: Connected,” without the Stitch-required “network name unavailable” state or a recovery action.
8. **History groups sessions by device-local day** while filters, session times, native rotation, and alert reporting days use Africa/Cairo.
9. **Alert thresholds are hard to use.** The user sees “50% / 80% / 100%” chips with no computed GB amounts, no “next/hit” state, no explanation that each threshold fires once per day per threshold, and no 2/5/10 GB limit presets from the Stitch reference.

The remaining P2/P3 work covers alert-settings friction, manual-entry copy, first-launch orientation, label-only network explanation, inconsistent period controls, chart legibility, Dashboard card hierarchy, History group headers, Session Details clutter, terminology, native notification wording, Arabic/RTL, sync consistency, and dark mode.

**Recommended order:** approve the product decisions in Section 9.3, then run **Batch 2 (trust and data clarity)**, **Batch 3 (flow simplification and Stitch alignment)**, and **Batch 4 (Arabic/RTL, dark mode, cross-platform polish)** as detailed in Section 13.

The report stops here. No implementation should start until the product owner approves the scope, the product decisions, and the Batch 2 entry criteria.

---

## 2. Scope, evidence, and method

### In scope

- Static review of Flutter UI, cubits, repositories, utilities, and routing.
- Native Android Kotlin monitoring, notification, permission, and channel code.
- `AndroidManifest.xml` and `pubspec.yaml`.
- Comparison with the approved **six Stitch Light reference screens** in `D:\p\NetScopeBuild\`:
  - Dashboard
  - Session History
  - Session Details
  - Manual Usage Entry
  - Usage Analysis
  - Daily Usage Alerts
- Current implementation, not the older `NETSCOPE_LEARNING_GUIDE.md`.

### Out of scope / not performed

- No on-device runtime inspection, automated accessibility scan, performance profiling, or battery measurement.
- No moderated resident testing; real-user questions are specified in Section 12.
- No security or penetration review.
- No dark-mode Stitch references were available. The Design System document was not present in the repository.
- This audit did not re-verify network packet measurement itself; it audited what the product tells the user about that measurement.

### Evidence standard

- Every finding below is grounded in current source files and/or a direct comparison with the approved Stitch Light references.
- File references use `path:line` notation relative to the project root.
- Findings that depend on on-device behavior or user interpretation are separated as **potential risks / validation questions** in Sections 9 and 12. They were not upgraded to confirmed defects without evidence.

---

## 3. Product truths and do-not-change guardrails

These are non-negotiable product behaviors for any follow-up batch unless the product owner explicitly reopens them. Several proposed UI improvements must not accidentally change them.

| # | Product truth | What must not change |
|---|---|---|
| G1 | **Wi-Fi measurement is interface-level, not per-SSID.** | Do not imply that a saved network isolates or measures only that network’s traffic. Keep the interface-wide explanation. Saved networks classify sessions; they do not split the measurement. |
| G2 | **Networks are manual labels for sessions.** | Selecting or adding a network must never be presented as connecting the device to Wi-Fi or changing Wi-Fi state. Keep label-only behavior and make it clearer. |
| G3 | **Recovered usage is unverified and Unassigned.** | Do not present recovered data as verified measured usage. Keep recovery strictness, and do not alter recovery rules to improve UI convenience. Session Details must continue to disclose the unverified status. |
| G4 | **Manual entries are separate from measured usage.** | Do not merge manual into measured totals or make manual entries look like measured sessions. Keep manual edit/delete. |
| G5 | **Daily Alerts count Measured + Recovered and exclude Manual.** | Do not change alert calculation to include manual entries as part of a copy fix. The UI must make this scope explicit. |
| G6 | **Reporting days use Africa/Cairo boundaries.** | Do not switch reporting calculations, daily filters, History grouping, or copy to device-local midnight to match a Stitch footnote. If Stitch says “local midnight,” treat that as a design copy conflict requiring approval. |
| G7 | **Alert evaluation reconciles only on Flutter resume/sync.** | Do not claim guaranteed, exact-time, or background delivery while the isolate is stopped. Any copy must describe when checks actually happen. Do not add a background-delivery promise in a UI-only batch. |
| G8 | **Alert delivery is deduplicated per (Africa/Cairo reporting day, threshold).** | Preserve once-per-day-per-threshold delivery and retry of failed/permission-denied notifications. Do not mark failed notifications as delivered. |
| G9 | **Recovery is intentionally strict.** | Preserve same-boot monotonic proof, bounded wall drift, same Cairo day, and plausible rate checks. Do not relax these for UX. |
| G10 | **Stored data should not be destructively migrated for presentation fixes.** | For date-only manual entries, fix display first. Do not change stored noon anchors or schema without an explicit migration plan and regression coverage. |
| G11 | **Approved Stitch light visual language remains the baseline.** | Depart from Stitch only for a usability reason or approved product decision; document the reason. In particular, fix the “local midnight” vs Africa/Cairo conflict in favor of the product truth, with design approval. |
| G12 | **Batch 1 is report-only.** | No implementation, refactoring, formatting, dependency, or branch changes before approval. |

---

## 4. Navigation and user-flow map

### Current navigation structure

```text
App launch
└─ AppShell
   ├─ Dashboard (default tab)
   │  ├─ Current Session card (Start Monitoring / Stop Monitoring)
   │  ├─ Idle network selector card (only while not monitoring)
   │  ├─ Detected-network confirmation card (when a new SSID is detected)
   │  ├─ Error banner
   │  ├─ Network Assignment card (while monitoring)
   │  ├─ Scope note: interface-level, not per-SSID
   │  ├─ Usage Overview card (period dropdown)
   │  └─ Daily Usage Alert card → Daily Usage Alerts page
   │     └─ Open Android notification settings (external)
   ├─ History (second bottom-nav tab)
   │  ├─ Sessions sub-tab
   │  │  ├─ Network + date filters
   │  │  ├─ Day-grouped session list
   │  │  ├─ Session card → Session Details sheet
   │  │  ├─ Unassigned multi-select → Reassign sheet
   │  │  └─ App-bar history icon → Classification Changes sheet
   │  └─ Usage Analysis sub-tab (period/network filter + chart)
   └─ Add Manual Usage FAB on History scaffold → Manual Usage Entry sheet
Android notifications
├─ Monitoring foreground notification
├─ Classification notification (Add new / Choose network) → returns to Dashboard/Add Network
└─ Daily alert notification
```

### Navigation observations

- **Two bottom tabs only:** Dashboard and History. Alerts settings is reached from the Dashboard bell or alert card. Usage Analysis is a sub-tab inside History. This structure matches the Stitch intent and should be preserved.
- **Alerts are discoverable from two Dashboard entry points**, but the alert card sits after Usage Overview even though Stitch places it directly below Current Session. That weakens the “today’s limit” at-a-glance journey (`dashboard_page.dart:502-522`).
- **The Add Manual Usage FAB belongs to the History scaffold**, so it remains visible on the Usage Analysis tab as well. This is acceptable but should be covered by validation when the Analysis tab is reworked.
- **Network labeling has two competing mental models:** idle users choose a label before Start, while active users see a separate Network Assignment card below detection/errors. Stitch places classification above Stop with the current session. The current split makes the flow harder to learn (`dashboard_page.dart:393-406,473-483`).
- **Session Details and Reassignment/Classification sheets are modal bottom sheets**, not separate routes. That is appropriate for the task, but the details sheet needs clearer structure (Section 6.3 and UX-18).

---

## 5. First-time journey

No first-launch onboarding or welcome explanation exists. The user lands on the Dashboard and must infer the model from small notes and labels.

| Step | What the resident sees today | Friction / risk | Desired simple journey | Findings |
|---|---|---|---|---|
| 1. Open app | Dashboard with Current Session, Start button, idle network selector, usage overview and alert card further down. | No explanation of what NetScope measures, what a “network label” is, or whether choosing a network connects Wi-Fi. | One-time, dismissible “How NetScope works” card on Dashboard: measure the whole Wi-Fi connection, labels organize history, manual entries are for missed usage and do not affect alerts. | UX-12, UX-13, UX-19 |
| 2. Choose a label before starting | Idle selector appears *below* Start. A tiny note says labels sessions and does not connect to Wi-Fi. Add Network dialog does not repeat that. | “Choose network” sounds like connecting to Wi-Fi. The note is easy to miss. | Put classification in the same visual group as the session, repeat “This only labels usage — it does not connect you to Wi-Fi” in the picker and Add dialog. | UX-13, UX-19 |
| 3. Tap Start Monitoring | Native code requests notification and location permissions together without an in-app explanation. If location is denied, network name silently disappears. | A resident may deny location because they do not understand why a data app needs it; the app then looks broken or hides the network name. | Explain location is needed only to show the Wi-Fi network name; request in context; show “Network name unavailable” with a recovery action if denied. | UX-04, UX-07, UX-12 |
| 4. Monitoring starts | Current Session shows status and live usage. Network Assignment card appears further down; network detection can appear above it. Alert card is far below Overview. | User cannot tell whether the current session is measured or unclassified, or what the alert card has to do with the session. | Keep current network label + change action next to the session; show daily alert status directly below the session; surface scope labels for usage figures. | UX-03, UX-13, UX-16 |
| 5. Stop monitoring | Session completes. History may not refresh on tab switch because History is initialized once. | User opens History and may not see the just-completed session unless they pull to refresh. | Refresh History when shown and after data mutations; refresh Dashboard overview and alert card when returning from History. | UX-06 |
| 6. Review a session | History groups by device-local day. Date-only manual entries show a noon-to-noon time range and `00:00` duration. Details only explain “Recovered” after opening. | Times and duration may look like real measurements when they are not; day grouping may disagree with Cairo reporting day. | Centralize day grouping on Africa/Cairo; clearly show “Date only / time not recorded” for date-only manual entries; explain record types inline. | UX-02, UX-08, UX-18, UX-19 |
| 7. Set a daily limit | Alerts page has a limit field, 50/80/100 chips, permission card, and Save button. Thresholds do not show GB amounts or status. | User cannot tell what 80% means, when an alert would fire, whether the app checks in the background, or whether notifications are even allowed. | Show percentage = GB amount, hit/next state, presets, save behavior, notification readiness, and the background-check limitation on the Alerts page. | UX-04, UX-05, UX-09, UX-10 |
| 8. Add manual usage | FAB opens Manual Usage Entry. Subtitle lacks the Stitch sentence that manual entries are excluded from alerts; date-only behavior is not explained. | User may not know whether a manual entry counts toward the daily alert, or that leaving time blank produces no time/duration. | Add the exclusion sentence to the subtitle; explain date-only; ensure History and details render it honestly. | UX-02, UX-11 |

**First-time success target:** after a short unaided walkthrough, a resident should be able to state that (a) NetScope measures the whole Wi-Fi connection, (b) choosing a network is only a label, (c) manual entries do not count toward daily limit alerts, and (d) alerts are checked only when NetScope runs/syncs.

---

## 6. Screen-by-screen findings

This section is an orientation map. Full actionable detail, acceptance criteria, and dependencies for each ID are in Section 8.

### 6.1 Dashboard

**Current order:** Current Session → idle network selector (when idle) → detection card → error banner → network assignment card (when monitoring) → interface-level scope note → Usage Overview → Daily Usage Alert card.

**What works**

- Start/Stop is in the Current Session card and reflects monitoring state.
- The interface-level, non-per-SSID note exists (`dashboard_page.dart:487-500`).
- Idle users can select a network label before starting, and adding a network is available without Wi-Fi.
- Daily alert card is clickable and has progress and limit states.

**Findings and Stitch deltas**

- **Alert card placement and content:** Stitch places the Daily Usage Alert directly below Current Session with used/limit, progress, “% of daily limit • GB left,” and a Configure affordance. Current places it after Usage Overview and lacks a clear limit context/CTA (`dashboard_page.dart:502-522`; `daily_usage_alert_card.dart:76-158`). → **UX-16**
- **Alert scope mismatch:** Usage Overview counts all records including manual entries but says “Completed sessions only”; the alert card says “used today” but uses the alert status that excludes manual. → **UX-03**
- **Alert readiness hidden:** Dashboard passes only settings/status/loading to the alert card. It cannot show that notifications are off or not requested (`dashboard_page.dart:514-522`). → **UX-04**
- **Silent network-name failure:** Dashboard clears detection when the SSID cannot be read; Current Session shows no “network name unavailable” state (`dashboard_page.dart:125-129`; `current_session_card.dart:260-273`). → **UX-07**
- **Network label flow:** Label selection is outside Current Session while idle; when monitoring, Network Assignment shifts below detection/error. The label-only explanation is small and absent from Add Network. → **UX-13**
- **Terminology:** “SSID,” “Total Traffic,” and singular “Daily Usage Alert” versus plural page title. → **UX-19**
- **Stale overview:** Dashboard overview reloads on init/resume/monitoring transition/filter, not reliably after adding manual usage in History. → **UX-06**
- **Stitch visual deltas:** Alert card position/content; metrics as three tiles; chart with y-axis; 7D/30D toggle versus period dropdown. → **UX-14, UX-15, UX-16**

### 6.2 Session History

**What works**

- Network and date filters; multi-select for unassigned sessions; undo for reassignment; pull-to-refresh; manual-entry FAB; History/Usage Analysis tabs.
- Session cards expose record type, total, time range, and download/upload metrics.
- Classification changes sheet exists so reassignment is not silent.

**Findings and Stitch deltas**

- **Recovered sessions are selectable and reassignable.** The page selects any unassigned non-manual session, and the repository only rejects already-assigned sessions. This conflicts with “Recovered = unverified.” → **UX-01**
- **Date-only manual records look like real timed sessions:** `00:00` duration and `12:00 PM – 12:00 PM` appear in the list, while Session Details says “Not recorded.” → **UX-02**
- **Device-local grouping:** Headers use `DateTime.now()` and `startTime.toLocal()` while session times/filters use Cairo reporting boundaries. → **UX-08**
- **Header parity:** Stitch shows a resolved date with the group label and daily total (for example, “Today — Dec 31, 2026” plus total). Current headers show only “Today”/“Yesterday”/date with no total. → **UX-17**
- **Stale list:** History initializes once and is kept alive in `IndexedStack`; switching tabs does not call fetch. → **UX-06**
- **Period vocabulary:** History default is All Time with a different period set from Dashboard and Analysis. → **UX-14**
- **Manual entry labels:** History is where users expect to learn whether manual counts toward alerts, but no such contextual note appears in the list or header. → **UX-03, UX-11**
- **Icon-only “Classification changes” action:** Tooltip exists, but the icon alone does not communicate “label/reassignment history.” → **UX-19**
- **Analysis refresh:** Usage Analysis loads only once in `initState` and does not refresh when shown after new sessions/filters elsewhere. → **UX-06, UX-15**

### 6.3 Session Details

**What works**

- Tapping a session opens a detail sheet; recovered records show an unverified explanation; manual entries can be edited/deleted; date-only manual entries correctly hide time/duration and show “Not recorded.”
- Reassignment and change history are supported for eligible records.

**Findings and Stitch deltas**

- **Clutter and missing structure:** Shows `Session #<id>`, duplicates raw byte values alongside formatted values, and has no “Session Details” title or Record Type / read-only row. Stitch is cleaner and explains whether the record is read-only. → **UX-18**
- **Recovered edit path:** If recovered sessions remain reassignable per start of UX-01, the read-only/unverified story is inconsistent. → **UX-01**
- **Manual date-only consistency:** Details renders date-only correctly, which highlights the mismatch with History card rendering. → **UX-02**
- **Terminology:** “Total Traffic” and unexplained record-type labels; no inline legend. → **UX-19**
- **Raw identifiers:** `Session #...` and raw byte duplicates are not present in the Stitch reference and add resident-facing noise. → **UX-18**

### 6.4 Manual Usage Entry

**What works**

- Form supports download/upload, optional network label, notes, and optional start/end times.
- Clearly separate entry path via FAB; manual entries are editable/deletable.
- Validation prevents zero/negative and invalid time ranges.

**Findings and Stitch deltas**

- **Missing Stitch subtitle:** Current subtitle does not say “Manual entries are excluded from daily limit alerts.” This is a critical scope fact on the exact screen where manual data is created. → **UX-11**
- **Date-only semantics not explained:** Leaving time blank is allowed, but the UI does not warn that time and duration will be absent, while History then fabricates noon times and `00:00`. → **UX-02, UX-11**
- **No alert-count context:** Users are not told that entry affects History/Usage Overview (depending on scope decision) but not Daily Alerts. → **UX-03, UX-11**
- **Terminology:** “Down/Up” labels and “Total Traffic” where present. → **UX-19**

### 6.5 Usage Analysis

**What works**

- Aggregates matching sessions over the selected range and optional network filter.
- Has empty, loading, and error states.
- Defaults to This Week in code; supports Today, This Week, This Month, and Custom.
- Correctly uses Cairo reporting boundaries in the actual date-range calculation, despite incorrect comments/copy.

**Findings and Stitch deltas**

- **Controls/defaults differ from Stitch:** Stitch shows a Daily / Weekly / Monthly / All Time segmented control; current uses a period dropdown with Today / This Week / This Month / Custom and a different default. → **UX-14**
- **Misleading footnote:** Says sessions are rotated at “local midnight,” while native rotation uses Cairo midnight and filters use Cairo boundaries. Stitch also says “local midnight,” so this copy correction needs product/design approval to align with G6. → **UX-08**
- **Chart legibility:** No axes/values/legend/tooltips; tiny labels; monochrome bars; no visible Download/Upload stack; long ranges can compress sparse days by skipping zero-fill. → **UX-15**
- **Stale data:** Loads only in `initState`; not refreshed on tab show or after new sessions/manual entries. → **UX-06**
- **Scope text:** “Completed sessions only” is not enough to tell whether recovered and manual records are included in the displayed totals. → **UX-03, UX-19**
- **Flow inconsistency:** It is a sub-tab under “Session History,” while the Dashboard uses “Usage Overview”; terminology and period sets should be unified. → **UX-14, UX-19**

### 6.6 Daily Usage Alerts

**What works**

- Shows current counted usage, limit, progress, remaining, optional recovered split, limit input, threshold chips, and notification permission status.
- Separates “Usage unavailable” and “No daily limit” states.
- Thresholds default to 50/80/100; alert engine deduplicates per Cairo day and threshold and retries failed notifications.
- Permission card links to Android notification settings.

**Findings and Stitch deltas**

- **Scope is ambiguous:** “Today’s Usage Summary” does not say “counted usage” or that manual entries are excluded; the exclusion note is small and placed below thresholds. → **UX-03, UX-09**
- **Permission flow incomplete:** The page only opens Android settings. It never requests notification permission in context, and maps the state to “permission denied” even if the user was never asked. The success card says alerts “can be delivered on this device” without disclosing the background caveat. → **UX-04, UX-05**
- **Thresholds lack meaning:** 50/80/100 chips show no computed amount, no Hit/Next state, and no explanation that each threshold fires once per day. No 2/5/10 GB limit presets from Stitch. → **UX-09**
- **Save friction:** Edits are local until Save; no dirty state, autosave, or leave warning; validation errors appear in a generic box below the thresholds rather than at the field. → **UX-10**
- **Stitch parity:** Summary title and counted-scope wording, threshold cards with amounts and Hit/Next, limit presets, and permission card including the exclusion note. → **UX-09, UX-10**
- **Native copy:** Alert title/body includes “(Africa/Cairo)” and global wording; check consistency with in-app copy and future localization. → **UX-20**
- **Iconic entry points:** Opening Alerts from the Dashboard works, but the Dashboard card itself does not show notification readiness. → **UX-04, UX-16**

### 6.7 Cross-cutting: Android notifications and permissions

**Findings**

- Notification and location permissions are requested together on Start with no in-app rationale. If location is denied, network name becomes silently unavailable. → **UX-04, UX-07**
- Foreground notification wording includes “Entire Wi-Fi interface,” “Stop,” and “Measurement unavailable”; classification notification asks “Confirm Wi-Fi: <ssid>” / “New Wi-Fi: <ssid>” with actions “Add new” and “Choose network.” These can sound like connecting to Wi-Fi or confirming a network rather than labeling a session. → **UX-19, UX-20**
- Notification and alert copy are hardcoded English; no localization framework exists. → **UX-21**

### 6.8 Cross-cutting: platform, theme, and language

- **Arabic/RTL absent:** No Arabic strings, no localization delegates/dependencies, hardcoded English, and non-directional alignment/padding in key widgets. → **UX-21**
- **Light-only theme:** `main.dart` defines only a light theme; no `darkTheme` or `themeMode`. Many widgets hardcode `Colors.*`, so simply enabling dark mode would not be safe. → **UX-23**

---

## 7. Terminology table

Use this as the proposed glossary for Batch 3 copy work. Final wording requires product/design approval, but the meaning must not change.

| Current term / location | Why it confuses a resident | Recommended plain-language treatment |
|---|---|---|
| `SSID` (`current_session_card.dart:265`) | Networking acronym; users think of “Wi-Fi name.” | Use **“Network name (SSID)”** on first mention, then “network name.” When unavailable, show **“Network name unavailable.”** |
| “Current Session” / “Session History” / “Completed sessions” | “Session” is not self-explanatory, and manual entries can appear inside “sessions” even though they are not measured sessions. | Prefer **“Monitoring session”** for a live/measured period and **“Usage history”** for the page. For totals, qualify scope: **“Measured + recovered”** or **“Recorded usage (includes manual)”** per PD-02. |
| “Session network” / “Choose network” | Sounds like connecting the phone to Wi-Fi. | **“Network label”** and **“Label this usage”**; helper: **“This only organizes your history. It does not connect or disconnect Wi-Fi.”** |
| “Total Traffic” (`current_session_card.dart:325`, `session_details_sheet.dart:216`) | “Traffic” is technical; “total” of what is unclear. | **“Total usage”** with supporting rows **“Download”** and **“Upload.”** |
| `Down` / `Up` (`session_card.dart:213,238`) | Short forms can be read as directions or network state. | **“Download”** / **“Upload.”** Keep icons, but pair with full words where space allows. |
| “Daily Usage Alert” card vs “Daily Usage Alerts” page | Singular/plural mismatch; looks like one alert event rather than a feature. | **“Daily usage alerts”** consistently. A single status badge can say **“Limit reached”** / **“Approaching limit.”** |
| “Usage Overview” vs “Usage Analysis” | Two similar names for different surfaces; users cannot predict which does what. | Keep **“Usage overview”** for the Dashboard summary and **“Usage analysis”** for trends, and state the difference in one sentence. |
| “Recovered” badge | Users do not know whether recovered means restored, verified, or estimated. | Keep the badge **“Recovered”** but add an inline legend/info: **“Recovered: unverified usage estimated after an interruption.”** Do not style it as equivalent to Measured. |
| “Measured” badge | Sounds authoritative but is not explained relative to Manual/Recovered. | Legend: **“Measured: recorded while monitoring was active.”** |
| “Manual” badge | Could be read as “manual measurement.” | Legend: **“Manual: added by you. Not counted toward daily alerts.”** |
| “Unassigned” | Users may think it means disconnected or unowned. | Keep the state but explain: **“Unassigned: no network label yet.”** Do not conflate with connectivity. |
| “Classification changes” icon (`history_page.dart:162-167`) | “Classification” is an internal data term; icon-only is hard to discover. | **“Reassignment history”** or **“Label changes”**, with visible text label where space permits and an unchanged history icon. |
| “Reassign” | Users may not connect “reassign” to changing the network label. | Confirm dialog copy: **“Change network label”**; keep the action recognizable as reassignment. |
| “Today’s Usage Summary” (`alerts_settings_page.dart:331`) | Does not tell the user this is alert-counted usage that excludes manual entries. | **“Today’s counted usage”** and/or **“Counted toward alerts: Measured + Recovered (manual excluded).”** |
| “Notifications enabled — Daily usage alerts can be delivered on this device.” (`alerts_settings_page.dart:397-399`) | Implies reliable delivery, not conditional checks on resume/sync. | **“Notifications allowed”** + **“Alerts are checked when NetScope resumes or syncs. If Android stops the app in the background, no alert can be sent until it runs again.”** |
| “permission denied” shown before ever asking | Says the user denied something they were never prompted for. | Distinguish **“Not requested yet,” “Denied,” “Blocked in settings,”** and **“Channel turned off.”** |
| “Daily limit” / thresholds | The percent chips do not reveal the actual GB value. | Show **“80% = 4.0 GB”** next to the selected threshold and **“Next: 80% at 4.0 GB”** in the summary. |
| “Local midnight” in Usage Analysis footnote (`usage_analysis_tab.dart:519`) | Contradicts Africa/Cairo reporting rules and can be wrong on a traveling/foreign-timezone phone. | **“Sessions rotate at midnight Africa/Cairo (the reporting day).”** Requires design approval because the Stitch reference says “local midnight.” |
| “Entire Wi-Fi interface” (foreground notification) | Technical and easy to misread as a device/network setting. | **“Measuring all Wi-Fi usage on this phone”**; keep the interface-level truth without the jargon. |

---

## 8. Prioritized findings register

Each finding includes evidence, user impact, proposed improvement, dependencies, and acceptance criteria. Priority definitions:

- **P0:** Blocks safe or reliable core use, or causes data loss/security exposure. None found.
- **P1:** Materially undermines trust, accuracy, or the ability to rely on alerts; fix in Batch 2.
- **P2:** Meaningful clarity, friction, or Stitch parity gap; fix in Batch 2/3.
- **P3:** Polish or future-readiness; Batch 4.

### P1 — High priority

#### UX-01 — Recovered sessions can be reassigned as if they were verified

**Priority:** P1 | **Batch:** 2 | **Screen/flow:** History → unassigned selection; Session Details; reassignment repository  
**Evidence:** `lib/app/pages/history_page.dart:425-427` (`canSelect = isUnassigned && !item.isManual`); `lib/features/sessions/data/repositories/reassignment_repository.dart:63-99` (only rejects already-assigned records); `android/app/src/main/kotlin/com/dormnet/dormnet_mini//TrafficMonitoringService.kt:511-521` and `lib/features/sessions/data/repositories/sessions_repository.dart:177-187` (recovered rows are forced Unassigned); `lib/features/sessions/presentation/widgets/session_details_sheet.dart:179-180` (Recovered is unverified).

**Current behavior:** Recovered records are Unassigned, so they satisfy the History selection rule. The repository accepts any unassigned non-manual session, including recovered. A resident can therefore label recovered usage and make it look verified. No test covers recovered reassignment.

**Why confusing / risk:** It contradicts the stated meaning of “Recovered” and “Unassigned.” A user can turn unverified inferred usage into a labeled, report-looking record; later totals by network may look authoritative even though the record was never measured.

**Proposed improvement:** Product decision **PD-01** is required before code. Recommend Option A: recovered records are read-only for labeling and are excluded from selection and from the repository’s assignable set; show why in Session Details (“Recovered usage is unverified and cannot be assigned a network label”). Keep measured unassigned sessions assignable. If the product chooses Option B, require an explicit warning/confirmation and audit trail that identifies the record as recovered.

**Dependencies:** PD-01; record-type filtering in repository and UI; tests for measured vs recovered.  
**Acceptance criteria:**

- With PD-01 Option A: recovered sessions cannot be selected in History, have no assign action in Session Details, and direct repository calls reject recovered records. Measured unassigned sessions remain selectable and reassignable. Tests cover both.
- With PD-01 Option B: before assignment, a clearly worded confirmation states the usage is unverified/recovered; the record retains its Recovered type after assignment; an audit entry records the action.
- Copy in Session Details matches the chosen behavior and does not claim recovered usage is verified.

---

#### UX-02 — Date-only manual entries render as fake noon sessions with `00:00` duration

**Priority:** P1 | **Batch:** 2 | **Screen/flow:** History → Sessions list; Manual Usage Entry; Session Details  
**Evidence:** `lib/features/sessions/data/repositories/sessions_repository.dart:308-311` (date-only uses noon anchor, 0 duration); `lib/features/sessions/presentation/widgets/session_card.dart:135-137,179-186` (manual zero-duration falls through to `formatDuration(0)`, and card always prints start–end time); `lib/features/sessions/presentation/widgets/session_details_sheet.dart:301-345` (details correctly shows “Not recorded” and hides duration for date-only).

**Current behavior:** A manual entry with only a date is stored at local noon with zero duration. History displays `00:00` in the duration pill and a time range such as `12:00 PM – 12:00 PM`. Session Details for the same record correctly says time is not recorded and does not show duration.

**Why confusing / risk:** The list presents fabricated precision. A resident can reasonably conclude the usage happened at noon or lasted zero seconds, or that the entry failed. This undermines trust in totals and makes manual entries look like measured sessions.

**Proposed improvement:** Make presentation honor `hasExactTimestamps` (or equivalent): date-only records show a **“Date only”** or **“Time not recorded”** label with no duration pill and no start–end range. Timed manual entries keep their real time and duration. Keep the storage anchor unchanged for now; do not migrate data in this batch. Do the same check anywhere session summaries are rendered.

**Dependencies:** Shared display logic across card/list/search surfaces; test fixtures for date-only and timed manual entries. No schema change.  
**Acceptance criteria:**

- Date-only manual History cards show the date and “Time not recorded” (or approved equivalent); they never show `00:00`, `12:00 PM`, or a noon–noon range.
- Timed manual cards still show actual time range and duration.
- Session Details and History card agree for both entry types.
- Tests cover date-only manual, timed manual, measured zero-duration, and recovered zero-duration cases. Stored data is not destructively migrated.

---

#### UX-03 — “Today” means different things on Dashboard, History, and Alerts without scope labels

**Priority:** P1 | **Batch:** 2 | **Screen/flow:** Dashboard Usage Overview and Daily Usage Alert card; Daily Usage Alerts page; History/Usage Analysis totals  
**Evidence:** `lib/features/analytics/data/repositories/analytics_repository_impl.dart:20-39` and `lib/features/analytics/data/datasources/analytics_local_datasource.dart:10-37` (overview includes all records, including manual); `lib/features/alerts/domain/usecases/calculate_daily_usage.dart:72-88` (alerts count Measured + Recovered only); `lib/features/analytics/presentation/widgets/usage_overview_card.dart:157-163` (“Completed sessions only”); `lib/features/alerts/presentation/widgets/daily_usage_alert_card.dart:41-73` (“used today”); `lib/features/alerts/presentation/pages/alerts_settings_page.dart:241-247` (exclusion note below thresholds).

**Current behavior:** On the same day, Dashboard Usage Overview can include manual entries while the alert card and Alerts page show a smaller Measured + Recovered number. Neither number states its scope prominently. “Completed sessions only” does not warn that manual entries are included; “used today” on the alert card does not warn that manual entries are excluded.

**Why confusing / risk:** Two data totals for “today” on the same screen disagree without explanation. A resident adding a large manual entry sees it in one total but not the alert; they may believe alerts are broken or that manual usage was lost.

**Proposed improvement:** PD-02 defines the target behavior. Recommended: keep both scopes intentionally but label them plainly everywhere:

- Overview: **“Recorded usage today”** (or approved term) + **“Includes manual entries; excludes the live session.”**
- Alerts: **“Counted toward alerts: Measured + Recovered”** + **“Manual entries are excluded.”**
- Alerts page summary: **“Today’s counted usage”**, not generic “Usage Summary.”

Keep the alert calculation unchanged (G5). If the product decides the Dashboard overview should instead show alert-counted usage, provide the all-records view separately rather than mixing scopes.

**Dependencies:** PD-02; UX-09 and UX-11 copy; UX-16 card layout.  
**Acceptance criteria:**

- Every “today” usage figure has an adjacent scope qualifier or opens a clearly labeled scope explanation.
- Test scenario: 1 GB measured + 0.5 GB recovered + 2 GB manual. Alert card and Alerts page show 1.5 GB and say manual is excluded; Dashboard overview shows 3.5 GB and says manual is included (or follows the approved PD-02 alternative consistently). No screen shows an unqualified total that could be mistaken for the other scope.
- Alert evaluation behavior and threshold math are unchanged. Widget tests cover both scopes with and without manual/recovered records.

---

#### UX-04 — Alert notification readiness is hidden and permission is never requested in context

**Priority:** P1 | **Batch:** 2 | **Screen/flow:** Dashboard alert card; Daily Usage Alerts page; Android permission prompt  
**Evidence:** `lib/features/alerts/presentation/pages/alerts_settings_page.dart:386-454` (status card only opens Android settings; `permission_denied` wording; success text promises delivery); `lib/features/monitoring/presentation/cubit/monitoring_cubit.dart:139` (`ensurePermissions()` only on Start); `lib/app/pages/dashboard_page.dart:514-522` (alert card receives no permission/readiness input); `lib/features/alerts/presentation/widgets/daily_usage_alert_card.dart:9-21`; `android/app/src/main/kotlin/com/dormnet/dormnet_mini//DeviceChannelHandler.kt:345-364` (notification and location requested together on Start). The functional notification permission is never requested from an Alerts action; the page cannot distinguish “never asked” from denied in its display.

**Current behavior:** The Dashboard alert card shows “Limit reached” or a percentage/progress even when notifications are not allowed, so it looks actionable while alerts cannot appear. On the Alerts page, the permission card either says enabled or shows “Notifications disabled” with an “Open Notification Settings” action. If the user has never been asked, the reason can still be presented as “Notification permission is denied.” No in-app rationale explains why notification permission is needed.

**Why confusing / risk:** A resident configures a limit, sees a red/yellow alert state, and assumes they will be notified. Nothing on the Dashboard warns that notifications are off. Opening settings is a dead-end for a user who was never prompted and does not know which setting to change.

**Proposed improvement:**

- Pass notification readiness to the Dashboard alert card: `not_requested`, `allowed`, `denied`, `blocked`, `channel_off`, `unavailable`. When not allowed, replace or complement the alert status with **“Notifications off — you won’t get limit alerts”** and a “Turn on” action.
- On the Alerts page, provide an in-app **“Turn on notifications”** action that requests permission in context with a one-sentence rationale. Open Android system settings only when the OS has blocked/denied or the channel is off.
- Distinguish “not asked yet” from “denied” and from “channel off.” Do not say “denied” before a request occurred.
- Keep the permission request separate from location where platform rules allow, so denying location does not silently strip network-name functionality and denying notifications does not block monitoring.

**Dependencies:** PD-03 wording; platform permission-state model; UX-05 and UX-16.  
**Acceptance criteria:**

- Dashboard alert card visibly reflects notification readiness. In a denied/not-requested/channel-off state, it states that alerts will not appear and offers a clear action.
- From Alerts, a first-time user can trigger the Android notification permission prompt without leaving the app. If denied, a later action opens the correct settings screen. The UI never labels an unasked state as denied.
- On Android 13+, `POST_NOTIFICATIONS` is requested at the appropriate contextual moment; pre-13 behavior is correct. Tests cover allow, deny, permanent deny, and channel disabled.
- Denying location does not change notification readiness, and denying notifications does not prevent monitoring.

---

#### UX-05 — Background alert limitation is undisclosed, and the UI implies reliable delivery

**Priority:** P1 | **Batch:** 2 | **Screen/flow:** Daily Usage Alerts page; Dashboard alert card; Android alert notifications  
**Evidence:** `lib/features/monitoring/presentation/cubit/monitoring_cubit.dart:48-123,483-490` (evaluation runs from Flutter `refresh()` and `_syncPending()` paths); `lib/features/alerts/presentation/pages/alerts_settings_page.dart:390-400` (“Daily usage alerts can be delivered on this device”); `android/app/src/main/kotlin/com/dormnet/dormnet_mini//DailyUsageAlertNotifier.kt:26-28` (local notification channel). `lib/features/sessions/presentation/cubit/sessions_cubit.dart:58-63` (History sync does not call the alert engine).

**Current behavior:** The Alerts page says alerts “can be delivered on this device” once notifications are enabled, with no explanation that evaluation happens only when Flutter resumes or runs a sync path. If Android stops the app/isolate in the background, no alert is evaluated or delivered until the app runs again. Separately, History refresh can ingest pending sessions without evaluating alerts, so even an in-app sync path is not consistently a reconciliation point.

**Why confusing / risk:** Users expect a daily limit alert to arrive when the threshold is reached, even with the phone locked. Overpromising damages trust in the entire alert feature. The History sync gap is also a real consistency defect: the product truth says alerts reconcile on sync, so every sync path that ingests new completed sessions should reconcile.

**Proposed improvement:**

- Add persistent, plain-language copy on the Alerts page (not just a tooltip or fine print) approved under PD-03: **“Alerts are checked when NetScope opens, resumes, or syncs usage. If Android stops the app in the background, no alert can be sent until it runs again.”**
- Replace “can be delivered on this device” with readiness + timing language (for example, “Notifications allowed. Alerts are checked when NetScope runs or resumes.”).
- Route every session-ingestion sync through one shared sync-and-reconcile path so History refresh, notification actions, monitoring transitions, and resume all evaluate alerts after ingesting new completed usage. Preserve once-per-day-per-threshold dedupe and retry behavior.
- Do not promise guaranteed delivery or add a background scheduler in this batch.

**Dependencies:** PD-03; UX-04; UX-22; tests for reconciliation entry points.  
**Acceptance criteria:**

- Alerts page and Dashboard alert card/help disclose that alerts are checked only on resume/sync and cannot be delivered while the app is stopped. A reader can state this after one viewing.
- No user-facing string promises guaranteed, background, or exact-time delivery (audit all UI and native strings).
- Unit/integration test: a completed pending session that crosses a threshold, ingested via History refresh or notification action, triggers evaluation through the same path as resume and delivers at most once per `(Cairo day, threshold)`.
- Failed/permission-denied notifications remain eligible to retry and are not recorded as delivered.

---

#### UX-06 — Screens show stale data across tab switches and after manual entries

**Priority:** P1 | **Batch:** 2 | **Screen/flow:** Bottom navigation Dashboard ↔ History; History → add manual; History → Usage Analysis  
**Evidence:** `lib/app/app_shell.dart:37-56` (`IndexedStack` builds both pages eagerly; destination selection only calls `setState`); `lib/app/pages/history_page.dart:47-68` (History cubit initialized once); `lib/features/analytics/presentation/widgets/usage_analysis_tab.dart:45-54` (Analysis cubit loads only in `initState`); `lib/app/pages/dashboard_page.dart:73-107` (overview loading triggers); `lib/features/sessions/presentation/cubit/sessions_cubit.dart:52-64` (fetch syncs pending sessions directly).

**Current behavior:** Because both tabs live in an `IndexedStack`, History is created at app start and loads once. Switching back to History after a session completes does not reload unless the user pulls to refresh or changes a filter. Adding a manual entry refreshes History, but not Usage Analysis and not the Dashboard overview. Returning to Dashboard after manual entry can show an old overview total.

**Why confusing / risk:** The app appears to lose data or lag behind reality. A resident finishes monitoring, opens History, and does not see the session; or adds a manual record and sees different totals on Dashboard and History. This is especially harmful on a usage-tracking app where numbers are the product.

**Proposed improvement:** Refresh on visibility and invalidate after mutations:

- When History becomes the selected tab, trigger a refresh; when Usage Analysis becomes visible, reload its data.
- After manual add/edit/delete, refresh the Sessions list, Usage Analysis data, and invalidate/refresh the Dashboard overview and alert card on return.
- Keep showing existing data while refreshing (avoid blank flicker), with a subtle refresh indicator if needed.
- Consider a shared invalidation signal rather than each page polling independently. Any refresh that ingests pending sessions should use the common sync/reconcile path from UX-05/UX-22.

**Dependencies:** UX-05, UX-22; data invalidation design; widget tests.  
**Acceptance criteria:**

- With app open on Dashboard, complete a monitoring session and switch to History: the session appears without manual pull-to-refresh.
- Add a manual entry from History and return to Dashboard: Overview reflects it (within the chosen scope) without needing app resume or filter change.
- Switch to Usage Analysis after adding a session/entry: chart/totals refresh.
- Pull-to-refresh still works; loading uses a non-destructive refresh state; tests cover tab switches and post-mutation refresh.

---

#### UX-07 — Wi-Fi network name failure is silent and offers no recovery path

**Priority:** P1 | **Batch:** 2 | **Screen/flow:** Start Monitoring permissions; Dashboard Current Session card; network detection  
**Evidence:** `android/app/src/main/kotlin/com/dormnet/dormnet_mini//DeviceChannelHandler.kt:345-364` (requests notification and location together on Start); `lib/app/pages/dashboard_page.dart:125-129` (clears detection when no SSID); `lib/features/monitoring/presentation/widgets/current_session_card.dart:260-273` (shows only generic connection state / no unavailable message). The Stitch Dashboard explicitly shows “Wi-Fi: Connected — network name unavailable.”

**Current behavior:** If location permission is denied or SSID reading fails, the app silently drops the network name. The user sees “Wi-Fi: Connected” with no explanation that the name is unavailable, no mention of the denied permission, and no settings action. Automatic detection cannot show the confirmation card; the user may not know manual labeling is still available.

**Why confusing / risk:** The app appears to forget or misread the Wi-Fi network. Users may think Wi-Fi is broken or that the app cannot classify usage. Because location permission is requested without rationale, users are more likely to deny it.

**Proposed improvement:** Add an explicit unavailable state to Current Session: **“Wi-Fi: Connected — network name unavailable”** with helper text explaining that Android requires location permission to read the Wi-Fi name, plus an action to grant permission or open app settings when permanently denied. Do not block monitoring or manual labeling. When SSID reading works, keep the current behavior; never display a guessed name.

**Dependencies:** In-app permission rationale (align with UX-04); platform permission states; Android SSID behavior validation.  
**Acceptance criteria:**

- When location is denied or SSID reading fails, Dashboard shows “Wi-Fi: Connected — network name unavailable” (or approved equivalent) and a recovery action; no blank gap or misleading network label is shown.
- The user can continue monitoring and manually choose/add a network label while the name is unavailable.
- Granting permission or enabling settings restores name display on the next read without restarting the app.
- Device tests cover first denial, permanent denial, and grant-after-denial on supported Android versions.

---

#### UX-08 — History groups by device-local day while reporting uses Africa/Cairo

**Priority:** P1 | **Batch:** 2 | **Screen/flow:** History → Sessions day headers; Usage Analysis footnote; date filters  
**Evidence:** `lib/app/pages/history_page.dart:362-385` (`DateTime.now()`, `startTime.toLocal()`); `lib/core/utils/formatters.dart:37-69` (session display uses Cairo formatting); `lib/features/sessions/presentation/...` filters via `lib/core/utils/date_filter.dart:50-163` (Cairo reporting range); `android/app/src/main/kotlin/com/dormnet/dormnet_mini//TrafficMonitoringService.kt:225-234,1113-1124` (rotation at Cairo midnight); `lib/features/analytics/presentation/widgets/usage_analysis_tab.dart:518-524` (footnote says “local midnight”); doc comment at lines 14-15 also says device-local range.

**Current behavior:** Sessions are rotated, filtered, displayed, and alerted using Africa/Cairo reporting days, but the History list groups sessions by the phone’s local calendar day. “Today”/“Yesterday” headers are computed from local device time. The Usage Analysis footnote says rotation happens at “local midnight,” which is false for the native implementation.

**Why confusing / risk:** A session near midnight can appear under a different day in History than in the filter or alert total. A resident traveling or using a device timezone outside Cairo sees day totals that do not match the reporting day. The incorrect footnote teaches users the wrong model.

**Proposed improvement:** PD-04 confirms the user-facing wording. Compute History day headers and Today/Yesterday labels in Africa/Cairo, consistent with the backend and filters. Add a small qualifier such as “Reporting day: Africa/Cairo” near the History filters or group header and replace the Analysis footnote with “Sessions rotate at midnight Africa/Cairo.” Preserve Cairo calculation rules; do not switch to device-local to match the Stitch footnote.

**Dependencies:** PD-04; design approval for Stitch copy conflict; shared Cairo date helper; timezone tests.  
**Acceptance criteria:**

- History group headers, Today/Yesterday labels, session times, filters, and Usage Analysis use the same Africa/Cairo reporting-day definition.
- Tests with fixed instants around Cairo midnight pass under device timezones set to at least UTC and New York (or an equivalent non-Cairo zone).
- Footnote says “Africa/Cairo” (or approved equivalent) and no UI/doc copy claims “local midnight.” Stored timestamps are unchanged.

---

#### UX-09 — Alert thresholds lack meaning, status, presets, and delivery cadence explanation

**Priority:** P1 | **Batch:** 2 | **Screen/flow:** Daily Usage Alerts page → limit, thresholds, summary; Dashboard alert card  
**Evidence:** `lib/features/alerts/presentation/pages/alerts_settings_page.dart:206-247` (only `50%/80%/100%` chips and a small exclusion note; no amounts/status/presets), `:287-383` (summary title and state); `lib/features/alerts/domain/usecases/daily_usage_alert_engine.dart:119-149` (once per day per threshold; retries failed notifications); approved Stitch Daily Usage Alerts reference (threshold tiles with amounts, Hit/Next state, 2/5/10 GB presets, “Today’s Counted Usage,” exclusion note).

**Current behavior:** The user enters a daily limit in GB and sees threshold chips labeled only in percentages. There is no preview of the GB amount represented by 80%, no indication of which threshold was hit or which is next, and no visible explanation that each threshold alerts at most once per Cairo reporting day. Threshold edits are local until Save. Limit presets from Stitch are absent. The summary is titled “Today’s Usage Summary,” not counted usage, and the exclusion note is separated from the summary.

**Why confusing / risk:** A resident cannot make an informed threshold choice or tell whether the alert feature is working. “80%” requires mental math; without “Hit”/“Next,” the page does not answer “will I be alerted, and when?” Without cadence copy, users may expect repeated notifications or no notification after the first crossing.

**Proposed improvement:** Align with Stitch while preserving G5 and G8:

- Add 2 / 5 / 10 GB preset chips plus custom limit, deciding selection via accessible controls.
- Under each selected threshold or in the summary, show the computed amount: for example, **“50% = 2.5 GB,” “80% = 4.0 GB,” “100% = 5.0 GB.”**
- Show status per threshold: **“Next — 4.0 GB”**, **“Hit today — 4.0 GB at 3:42 PM”**, or **“Not reached”** as appropriate.
- State: **“Each threshold alerts at most once per Africa/Cairo reporting day. Alerts are checked when NetScope opens, resumes, or syncs.”**
- Retitle the summary **“Today’s counted usage”** and keep the exclusion note adjacent to the limit/threshold area or summary.

**Dependencies:** PD-03; UX-03; UX-04; UX-10; alert engine status data exposed to UI.  
**Acceptance criteria:**

- For a 5 GB limit with 50/80/100 selected, the page shows 2.5 GB, 4.0 GB, and 5.0 GB respectively. Changing the limit updates these values before saving (or clearly shows the pending values).
- Each threshold shows a clear Next/Hit/Not-reached state; hit state includes enough context to identify the threshold and time (or an approved concise equivalent).
- 2/5/10 GB presets work and custom limits still validate and save.
- The cadence and background-check statement is visible on the page, and the summary makes Measured + Recovered scope clear. Widget tests cover preset, custom, multiple thresholds, and hit/next states.

---

### P2 — Medium priority

#### UX-10 — Alert settings require manual Save without dirty state or field-level validation

**Priority:** P2 | **Batch:** 3 | **Screen/flow:** Daily Usage Alerts page → edit limit/thresholds → Save or leave  
**Evidence:** `lib/features/alerts/presentation/pages/alerts_settings_page.dart:32-36` (local editing state), `:83-136` (explicit save handler), `:221-237` (threshold edits held locally), `:248-275` (generic error container and Save button).

**Current behavior:** Limit and threshold edits are local until “Save Settings.” There is no visual dirty indicator, autosave, or warning when navigating away with unsaved changes. Invalid GB input produces a single error box below the threshold chips rather than at the field. A user who toggles a threshold and leaves by back navigation may lose the change without realizing it.

**Why confusing / risk:** The screen gives no feedback about whether changes are applied. Error placement makes the user search for the field with the problem. An accidental back-swipe can silently discard settings, which matters for an alert limit.

**Proposed improvement:** Choose a save model in **PD-05**. Recommended: autosave valid changes with an inline “Saved” state and rollback on failure, plus confirmation for destructive changes; alternatively keep Save but add dirty tracking, disabled Save when pristine/invalid, a leave confirmation, and inline error beneath the limit field. Either way, validate at the field and associate the error semantically with the input.

**Dependencies:** PD-05; UX-09; existing validation rules.  
**Acceptance criteria:**

- Valid edits show a clear saved/pending state; failure is surfaced with a retry and does not leave the UI claiming success.
- With Save retained, navigating back with unsaved changes prompts to discard/keep editing; Save is disabled or clearly blocked when invalid or unchanged. With autosave, changes persist automatically and no Save button is needed.
- Invalid input (empty, zero/negative, non-numeric, out-of-range, malformed decimals) shows an inline field-level message and is not saved. Threshold values never become invalid silently.
- Tests cover save/autosave success, failure, invalid values, and leaving with pending changes.

---

#### UX-11 — Manual Usage Entry omits the alert-exclusion statement and date-only explanation

**Priority:** P2 | **Batch:** 2 | **Screen/flow:** History → Add Manual Usage sheet  
**Evidence:** `lib/features/sessions/presentation/widgets/manual_entry_sheet.dart:322-328` (subtitle omits the exclusion sentence and date-only semantics); approved Stitch Manual Usage Entry reference subtitle: “Manual entries are excluded from daily limit alerts.” Date-only behavior is implemented in `sessions_repository.dart:308-311`; History rendering issue is UX-02.

**Current behavior:** The form’s subtitle does not tell users that manual entries are excluded from daily limit alerts. Leaving time blank is allowed without explaining that the record will have no time or duration, and History then displays fake noon times due to UX-02.

**Why confusing / risk:** A user who adds missed usage may assume it counts toward the daily alert and panic over a “limit reached” that will not happen (or fail to understand why it does not). Leaving time blank feels like an incomplete form rather than a deliberate “date only” option.

**Proposed improvement:** Add the Stitch subtitle about alert exclusion. Label the time section **“Time (optional)”** with helper text: **“Leave time blank to record a date only — no start/end time or duration will be shown.”** On save, confirm that the entry is saved to History and (if applicable) shown in Usage Overview, but not counted toward Alerts. Ensure the resulting list/detail rendering matches UX-02.

**Dependencies:** UX-02; UX-03 scope wording; Stitch copy approval.  
**Acceptance criteria:**

- The sheet subtitle includes the alert-exclusion statement (exact approved wording).
- The time field explains date-only behavior and does not imply a required time. Completed date-only entries show no fabricated time/duration in History or Details.
- Timed entries continue to require both start and end and preserve existing validation.
- Tests check subtitle/copy, optional-time flow, and that no alert calculation changes occur.

---

#### UX-12 — No first-launch orientation or persistent “How NetScope works” help

**Priority:** P2 | **Batch:** 3 | **Screen/flow:** First launch → Dashboard  
**Evidence:** `lib/app/app_shell.dart:37-49` (launches directly into Dashboard); `lib/app/pages/dashboard_page.dart:368-529` (no first-run state/help card); `lib/features/networks/presentation/widgets/idle_network_selector_card.dart:107-113` (label-only explanation is a tiny inline note).

**Current behavior:** A new user sees Dashboard immediately with no explanation of NetScope’s model: interface-wide measurement, labels vs connection, manual entries vs measured usage, alert scope, or when alerts are checked. The only onboarding-like text is small helper notes.

**Why confusing / risk:** New users must reverse-engineer the product from controls. Misconceptions formed on day one (for example, “choosing a network connects me” or “manual entries count toward alerts”) can persist and undermine trust.

**Proposed improvement:** PD-08 decides the approach. Recommended: a lightweight, dismissible, one-time card or empty-state panel on Dashboard with three short points: measure the whole Wi-Fi connection; labels only organize history; manual entries are separate and excluded from alerts. Include a permanent **“How NetScope works”** link in a non-intrusive location. Do not block monitoring with a multi-screen onboarding carousel. Explain permission needs in context rather than dumping them at launch.

**Dependencies:** PD-08; UX-13; UX-19; localized copy.  
**Acceptance criteria:**

- On a fresh install a user can discover the three core concepts without leaving Dashboard; the explanation can be dismissed and does not reappear on every launch. It remains discoverable later.
- “Start Monitoring” remains the primary action; onboarding does not gate or delay core use.
- In usability testing, at least 4 of 5 first-time participants correctly explain the three concepts after viewing the screen.
- No text claims per-network measurement, background guaranteed alerts, or that manual entries count toward alerts.

---

#### UX-13 — Network labeling is not clearly label-only, and classification controls diverge from Stitch

**Priority:** P2 | **Batch:** 3 | **Screen/flow:** Dashboard idle/active network selectors; Add Network dialog; Android classification notification  
**Evidence:** `lib/features/monitoring/presentation/widgets/current_session_card.dart:409-439` (Start/Stop inside Current Session); `lib/app/pages/dashboard_page.dart:393-406` (idle selector below Current Session), `:473-483` (active assignment below detection/error); `lib/features/networks/presentation/widgets/idle_network_selector_card.dart:107-113` (small label-only note); `lib/features/networks/presentation/widgets/add_network_dialog.dart:93-95` (dialog does not repeat label-only explanation); Stitch Dashboard places classification above Stop inside the Current Session card.

**Current behavior:** Idle users pick a label below the Start card before starting, but the small note explaining that this does not connect Wi-Fi is easy to miss. The Add Network dialog does not repeat it. Once monitoring starts, the label control jumps to a separate Network Assignment card after detection/error banners, while Stitch keeps classification with the current session above Stop. The two placements teach two different models.

**Why confusing / risk:** “Choose network” and “Add network” are actions users associate with Wi-Fi connection. If they think picking a label connects them, they may avoid it or blame the app when Wi-Fi does not change. The shifting location makes labeling hard to find during a session.

**Proposed improvement:** Make the label-only model unmistakable and align placement with Stitch:

- Put a readable helper in the idle picker and Add Network dialog: **“This only labels usage in your history. It does not connect or disconnect Wi-Fi.”**
- Use “Network label” language consistently (Section 7).
- Place the classification selector with the current session so the workflow is Current Session → classify/label → Start/Stop, and show current label + “Change label” in the active state before Stop.
- Avoid duplicate selectors on the same screen. Keep the confirmation card for auto-detected network events but make its action clearly “Use as label” / “Keep unassigned.”

**Dependencies:** PD-07; UX-19; Stitch Dashboard alignment; Android notification copy (UX-20).  
**Acceptance criteria:**

- Both the picker and Add Network dialog explicitly say the action is label-only and does not connect Wi-Fi.
- The screen has one clear classification control in the intended order; Start/Stop remains reachable and prominent. Active sessions show the current network label and a change action before Stop (or an approved Stitch-aligned equivalent).
- No copy or dialog suggests selecting a network will connect or switch Wi-Fi.
- In testing, at least 4 of 5 participants state that labeling does not connect them to Wi-Fi.

---

#### UX-14 — Period controls, labels, and defaults are inconsistent across screens

**Priority:** P2 | **Batch:** 3 | **Screen/flow:** Dashboard Usage Overview; History Sessions filter; History Usage Analysis  
**Evidence:** `lib/features/analytics/presentation/widgets/usage_overview_card.dart:116-141` (Today default, Yesterday, Last 7, Last 30, This Month, Custom); `lib/features/sessions/presentation/cubit/sessions_state.dart:43` (All Time default); `lib/features/sessions/presentation/widgets/filter_bar.dart:128-161` (Today, Yesterday, This Week, Last 7, Last 30, This Month, Custom); `lib/features/analytics/presentation/widgets/usage_analysis_tab.dart:31-36` and `lib/features/analytics/presentation/cubit/usage_analysis_state.dart:26` (Today, This Week default, This Month, Custom); `lib/core/utils/date_filter.dart:90-116` (This Week = Monday-start Cairo week; Last 7 = rolling seven days); Stitch Usage Analysis shows Daily/Weekly/Monthly/All Time segmented control.

**Current behavior:** Three screens expose three different period sets and defaults. “This Week” and “Last 7” coexist without explanation and mean different things. Analysis uses a dropdown rather than Stitch’s segmented Daily/Weekly/Monthly/All Time control. No screen shows the resolved date range.

**Why confusing / risk:** The same label can produce different totals depending on screen; users cannot compare Dashboard, History, and Analysis. Changing screens resets their mental model of the time window. “This Week” may not match what a user expects on a Sunday.

**Proposed improvement:** PD-06 defines the canonical taxonomy. Recommended:

- Define one shared vocabulary with exact semantics: Today, Yesterday, This week (Monday–Sunday, Africa/Cairo), Last 7 days (today + previous 6 days), Last 30 days, This month, Custom.
- Decide whether Usage Analysis adopts Stitch’s Daily/Weekly/Monthly/All Time segmented control. If it does, specify the exact range each segment maps to and align defaults; otherwise explain why the dropdown stays.
- Show the resolved range (for example, “This week: Dec 29 – Jan 4”) near the filter so users never have to guess.
- Keep screen-appropriate defaults if approved, but document and test them so same labels always mean the same range.

**Dependencies:** PD-06; UX-08 Cairo helper; UX-15 chart aggregation; design approval for Stitch controls.  
**Acceptance criteria:**

- A single shared definition resolves each period label to start/end in Africa/Cairo; no screen implements a conflicting private meaning.
- Labels and defaults are documented; any deliberate default difference is visible and justified. Resolved date range is shown (or available via an always-visible label) on each usage surface.
- Usage Analysis either matches Stitch’s segmented control or has an approved, documented exception. Tests cover Monday/Sunday and Cairo-midnight boundaries.
- No screen uses both “This Week” and “Last 7” without distinguishing copy.

---

#### UX-15 — Usage charts lack axes, values, Download/Upload distinction, legend, and accessible details

**Priority:** P2 | **Batch:** 3 | **Screen/flow:** Dashboard Usage Overview chart; Usage Analysis chart  
**Evidence:** `lib/core/widgets/usage_bar_chart.dart:46-127` (no axes/values/legend/tooltips; small labels, monochrome bars); `lib/features/analytics/presentation/widgets/usage_overview_card.dart:55-75` (ranges longer than 62 days skip zero-fill); Stitch Usage Analysis/Dashboard charts show stacked Down/Up with legend, y-axis values, and date labels.

**Current behavior:** Bars show relative height only; there is no y-axis scale, data value, Download/Upload breakdown, legend, or tap tooltip. Labels are very small. For ranges over 62 days, missing days are not zero-filled, so non-consecutive days appear adjacent and time gaps become invisible. The chart has no text alternative for screen readers.

**Why confusing / risk:** A resident cannot answer “how much on Tuesday?” or “was that mostly download or upload?” and may misread gaps as continuous usage. Long ranges visually distort time. Very small labels are hard to read, especially at large system text sizes.

**Proposed improvement:** Align with Stitch and make charts readable without precise vision:

- Stacked Download/Upload bars with a two-item legend and consistent distinct colors/tokens.
- Y-axis in MB/GB with readable tick labels; adaptive x-axis dates; values formatted consistently.
- Tap/focus tooltip showing date, Download, Upload, Total (and record scope if relevant). Include a concise accessible summary/semantics for the chart.
- For long ranges, either zero-fill all days in the range or visibly aggregate into weeks/months; do not silently compress gaps into adjacent bars.
- Respect text scaling; avoid labels below a readable minimum.

**Dependencies:** UX-14 period semantics; UX-03 scope; Stitch chart tokens; Flutter chart implementation choice.  
**Acceptance criteria:**

- Charts show a legend with Download and Upload, y-axis tick values, and date labels; tooltip/focus reveals exact values for a selected bar.
- Long ranges do not visually compress missing days; either zero days or aggregation is visible and labeled.
- Chart has a meaningful semantic summary and tooltip values are available to assistive technology; labels remain legible at 200% system text scale (manual device check).
- No data calculation changes: values still match repositories and Cairo filters.

---

#### UX-16 — Dashboard alert card hierarchy and at-a-glance content differ from Stitch

**Priority:** P2 | **Batch:** 3 | **Screen/flow:** Dashboard → Daily Usage Alert card  
**Evidence:** `lib/app/pages/dashboard_page.dart:502-522` (alert card after Usage Overview); `lib/features/alerts/presentation/widgets/daily_usage_alert_card.dart:76-158` (header/subtitle/progress layout; no Configure action or “% of daily limit • GB left” summary); Stitch Dashboard places the alert card directly below Current Session.

**Current behavior:** The alert card appears after the Usage Overview and repeats “used / limit • remaining” plus a progress bar. It lacks a clear limit-focused context (percent of limit and GB left) and an explicit Configure action. It is disconnected from the Current Session, which is the main daily monitoring action.

**Why confusing / risk:** On first glance, the most important alert status is below another large analytics card and visually looks like supporting detail. The relationship between Current Session, today’s limit, and Configure is unclear. Users may miss setting a daily limit entirely.

**Proposed improvement:** Move the Daily Usage Alert card directly below Current Session (per Stitch), before Usage Overview. Show used/limit, progress, **“X% of daily limit • Y GB left”** or **“Limit reached”**, and a **“Configure”** affordance. When no limit exists, invite **“Set daily limit.”** Incorporate UX-03 scope copy and UX-04 notification-readiness warning without overcrowding the card. Remove duplicated large overview treatment if it competes with the alert summary.

**Dependencies:** UX-03, UX-04, UX-09, PD-02; Stitch Dashboard.  
**Acceptance criteria:**

- Dashboard order matches approved Stitch order: Current Session, then alert card, then Overview, with no lost functionality.
- Card states cover loading, unavailable, no limit, disabled alerts, below thresholds, approaching (≥80%), and limit reached. When notifications are off, readiness warning + action remain visible.
- With a configured limit, card shows used/limit, progress, percent of limit, and GB left (or approved equivalent). Configure opens Alerts.
- Widget tests cover states and order; card text does not use unqualified “used today.”

---

#### UX-17 — History group headers omit the full date and daily total

**Priority:** P2 | **Batch:** 3 | **Screen/flow:** History → Sessions list group headers  
**Evidence:** `lib/app/pages/history_page.dart:374-385` (headers are only “Today”/“Yesterday”/formatted date; no group total); approved Stitch Session History reference (for example, “Today — Dec 31, 2026” with a daily total such as 527.32 MB).

**Current behavior:** Group headers use a relative word or a bare date with no year context and no daily total. The user must mentally sum cards to know how much was used in that day.

**Why confusing / risk:** Users comparing daily usage to a limit or looking back at a date lose context, especially across month/year boundaries. Relative-only labels become ambiguous when reviewing older records.

**Proposed improvement:** Under each group, show a resolved date (for example, **“Today — Dec 31, 2026”** or localized equivalent) and a right-aligned daily total (for example, **“527.32 MB”**). Use the Cairo reporting day from UX-08. Define the total as the sum of displayed records in that group under the active filters; if scope is ambiguous, label or make it accessible via tooltip/info. Keep header styling simple so it does not compete with session totals.

**Dependencies:** UX-08; UX-03 scope decision; Stitch History.  
**Acceptance criteria:**

- Group headers show both a resolved date and a daily total (or clearly labeled alternative).
- Total equals the sum of records displayed in that group under current filters and Cairo grouping; changing network/date filter updates it.
- Date includes enough information to disambiguate year when not the current year (or follows approved formatter).
- Tests cover Today, Yesterday, cross-year, and filtered group totals.

---

#### UX-18 — Session Details is cluttered and lacks a clear structure/read-only explanation

**Priority:** P2 | **Batch:** 3 | **Screen/flow:** History → tap session → Session Details sheet  
**Evidence:** `lib/features/sessions/presentation/widgets/session_details_sheet.dart:109` (`Session #id`), `:179-180` (recovered notice), `:216` (“Total Traffic”), `:239,270,278` (raw/full byte duplicates), `:301-345` (manual/date-only handling); approved Stitch Session Details reference.

**Current behavior:** The sheet opens without a clear “Session Details” title, shows an internal session number, includes both formatted and raw byte values, and lacks a Record Type row with an explicit read-only/editable explanation. The essential facts are mixed with diagnostic-looking details. Recovered explanation exists but is not tied to a clear record-type structure.

**Why confusing / risk:** Raw byte strings and internal IDs look technical and reduce trust; users cannot quickly tell what kind of record they are viewing, whether it can be edited, or why. This is especially risky now that recovered records can be reassigned (UX-01).

**Proposed improvement:** Restructure to Stitch’s clean detail layout:

- Title: **Session Details** (or approved equivalent).
- Hero total with human-readable units; rows for Download, Upload, Date, Time/Duration (“Not recorded” for date-only), Network label, Record type (Measured / Recovered / Manual), and Notes.
- Remove `Session #...` and raw byte duplicates from the default user view.
- Include a short read-only explanation for Measured/Recovered records and keep Edit/Delete only for Manual; recovered labeling follows PD-01.
- If diagnostic IDs are needed for support, make them copyable behind a secondary/debug affordance, not primary content.

**Dependencies:** UX-01, UX-02, UX-19; Stitch Session Details.  
**Acceptance criteria:**

- The sheet displays the structured fields above; `Session #` and raw byte duplicates are not shown by default.
- Date-only manual entry shows “Not recorded” for time/duration and no `00:00`/noon range; timed manuals show values.
- Recovered records show an unverified/read-only explanation; manual entries retain Edit/Delete. The title and fields are accessible.
- Widget tests verify each record type and the absence of debug-style values in the default layout.

---

#### UX-19 — Terminology and record-type badges are not explained consistently

**Priority:** P2 | **Batch:** 3 | **Screen/flow:** Cross-cutting UI; History badges; Current Session; Session Details; alerts; Analysis  
**Evidence:** `lib/features/monitoring/presentation/widgets/current_session_card.dart:265,325` (`SSID`, `Total Traffic`); `lib/features/sessions/presentation/widgets/session_card.dart:213,238` (`Down`, `Up`); `lib/features/sessions/presentation/widgets/session_details_sheet.dart:216`; `lib/app/pages/history_page.dart:162-167` (icon-only “Classification changes”); `lib/features/alerts/presentation/widgets/daily_usage_alert_card.dart:97` (singular title); `lib/features/analytics/presentation/widgets/usage_overview_card.dart` and `usage_analysis_tab.dart` (Overview/Analysis naming).

**Current behavior:** User-facing copy mixes networking jargon, abbreviated directions, inconsistent singular/plural titles, and internal terms. Recovered/Measured/Manual appear as colored badges without a visible legend; “Recovered” only gets an explanation inside Session Details. The classification history action is icon-only.

**Why confusing / risk:** Residents must learn the product’s private vocabulary before they can trust the numbers. “Recovered” and “Unassigned” are especially easy to misread as connectivity states. Inconsistent labels make cross-screen comparison harder.

**Proposed improvement:** Adopt the approved glossary in Section 7 across UI, notifications, and empty/error states. Add a compact **“What do these mean?”** info sheet or inline legend for Measured/Recovered/Manual/Unassigned, linked from History and Session Details. Use **“Download”/“Upload”**, **“Total usage”**, **“network name (SSID)”**, plural **“Daily usage alerts,”** and a visible/accessible label for history action. Keep badge colors but add text/tooltips and do not rely on color alone.

**Dependencies:** UX-03, UX-09, UX-18, UX-20; product copy approval; translation-friendly strings (UX-21).  
**Acceptance criteria:**

- All user-facing strings conform to the approved glossary; no unexplained “SSID,” “Down/Up,” “Total Traffic,” or unlabeled icon-only history action remains.
- Users can open or see an explanation of Measured, Recovered, Manual, and Unassigned from History and Session Details. Badge meaning is conveyed by text as well as color.
- Singular/plural alert naming is consistent and cross-screen “Overview” vs “Analysis” usage is explained.
- String inventory/search confirms legacy terms are removed or documented as intentional exceptions.

---

#### UX-20 — Native Android notification wording is technical or ambiguous

**Priority:** P2 | **Batch:** 3 | **Screen/flow:** Android foreground service notification; classification notification; daily alert notification  
**Evidence:** `android/app/src/main/kotlin/com/dormnet/dormnet_mini//TrafficMonitoringService.kt:1332-1347,1381-1386` (“NetScope — Wi-Fi Monitoring,” “Entire Wi-Fi interface,” “Stop,” “Measurement unavailable”); `android/app/src/main/kotlin/com/dormnet/dormnet_mini//ClassificationNotifier.kt:84-113` (“Add new,” “Choose network,” “Confirm Wi-Fi: <ssid>,” “New Wi-Fi: <ssid>”); `lib/features/alerts/domain/usecases/daily_usage_alert_engine.dart:123-128` (alert title/body with “(Africa/Cairo)”); `android/app/src/main/kotlin/com/dormnet/dormnet_mini//DailyUsageAlertNotifier.kt:26-28` (channel name).

**Current behavior:** Notification text asks users to “Confirm Wi-Fi” or respond to “New Wi-Fi,” which sounds like joining or verifying a connection, not labeling usage. Foreground copy uses “Entire Wi-Fi interface” and a bare “Stop” action. Alert text is functional but dense. All strings are hardcoded.

**Why confusing / risk:** Notifications are often read on a lock screen with no app context. “Confirm Wi-Fi” can prompt a user to tap “Add new” thinking it connects them, or ignore it because it sounds technical. Ambiguous wording undercuts the label-only product truth and creates privacy/permission confusion.

**Proposed improvement:** Rewrite native strings in plain language consistent with the glossary: explain that NetScope is measuring usage, use “Stop measuring,” replace “Entire Wi-Fi interface” with “all Wi-Fi usage on this phone,” and phrase classification as “Label <ssid>?” or “New network name — add a label?” with actions such as “Add label” / “Choose label.” Keep alert copy clear and localizable; move hardcoded strings to Android resources/localization-ready structure as part of Batch 3/4.

**Dependencies:** UX-19 glossary; UX-21 localization; Android notification design approval; UX-13.  
**Acceptance criteria:**

- All foreground, classification, and alert notification strings use approved plain-language copy; none implies connecting to Wi-Fi or per-network measurement.
- SSID-unavailable state has safe fallback copy (no empty quotes/placeholder).
- Device tests inspect collapsed and expanded notifications on the lock screen; actions remain clear and reachable.
- Hardcoded strings are extracted to resources or a documented localization path before Arabic/RTL work starts.

---

#### UX-21 — Arabic/RTL is not supported

**Priority:** P2 | **Batch:** 4 | **Screen/flow:** Entire app and Android notifications  
**Evidence:** No Arabic content exists in `lib/**/*.dart` or native notification strings; `pubspec.yaml` has no `flutter_localizations`/`intl` localization setup; `lib/main.dart:26-37` has no localization delegates or supported locales; representative non-directional layout uses `lib/features/sessions/presentation/widgets/filter_bar.dart:178`, `lib/features/analytics/presentation/widgets/usage_analysis_tab.dart:235,370`, and `lib/app/pages/history_page.dart:400`; all UI strings are hardcoded English.

**Current behavior:** The app is English-only and laid out left-to-right. Arabic text is not available; switching device language has no effect. Widgets use left/right assumptions that will not mirror cleanly for RTL.

**Why confusing / risk:** Many dorm residents may prefer Arabic. An English-only interface increases comprehension burden for exactly the users this audit focuses on. If Arabic is a launch requirement, this becomes a P1 blocker; if not, it is a scoped future deliverable.

**Proposed improvement:** PD-09 decides whether Arabic/RTL is required for the target release. If yes, add Flutter localization infrastructure as part of Batch 4 after copy freeze in Batch 3: externalize strings, add Arabic translations using the approved glossary, set locale strategy, use directional insets/alignment/text direction, mirror layout and chart axes appropriately, localize dates/numbers/notification resources, and QA at large text scale. If no, record an explicit deferred-scope decision rather than silently omitting it.

**Dependencies:** PD-09; UX-19 copy freeze; UX-20 native resources; RTL design review.  
**Acceptance criteria:**

- If approved: English and Arabic are selectable/follow system locale; every screen, sheet, dialog, error, empty state, and native notification is localized. RTL mirrors layout, paddings, alignment, navigation, and chart reading order without clipping or overlapping at 200% text scale.
- Arabic testing covers Dashboard, History, manual entry, Session Details, Alerts, Usage Analysis, permission dialogs, and notifications with a native Arabic reviewer.
- No hardcoded user-facing English remains in localized surfaces; date/number formatting is consistent with the locale while reporting-day logic remains Africa/Cairo.
- If deferred: PD-09 records the decision and target batch; no partial RTL styling is shipped.

---

#### UX-22 — History sync ingests completed sessions without reconciling alerts

**Priority:** P2 | **Batch:** 2 | **Screen/flow:** History refresh → pending session sync → alert evaluation  
**Evidence:** `lib/features/sessions/presentation/cubit/sessions_cubit.dart:58-63` calls `syncPendingSessions()` inside `fetch()` without invoking the alert engine; `lib/features/monitoring/presentation/cubit/monitoring_cubit.dart:483-490` is the path that calls both session sync and `alertEngine.evaluate()`.

**Current behavior:** Some sync paths call both session ingestion and alert evaluation (`MonitoringCubit._syncPending`), while History refresh ingests pending sessions directly. If usage crossing a threshold is first ingested through History refresh, no alert is evaluated on that path until a later resume/monitoring sync. This contradicts the product truth that alerts reconcile on sync.

**Why confusing / risk:** A resident can open History, see a completed session that exceeded their limit, and receive no alert even though the app just synced that data. This erodes trust in alerts and creates a hidden dependency on which screen triggered the sync.

**Proposed improvement:** Centralize session ingestion + alert reconciliation in one shared use case/service used by every entry point that ingests pending sessions: History refresh, Monitoring sync, notification actions, and resume. Keep evaluation restricted to these resume/sync moments (G7); do not evaluate on arbitrary rebuilds or add background guarantees. Preserve engine deduplication/retry semantics.

**Dependencies:** UX-05; existing alert engine; integration tests for entry points.  
**Acceptance criteria:**

- Every code path that calls pending-session sync also evaluates alerts through the shared path (or is explicitly documented as not a sync point with a test proving no completed session ingestion occurs).
- Test: ingest a pending session crossing 80% via History refresh and via monitoring sync; both trigger one evaluation and at most one notification per `(Cairo day, threshold)`.
- Repeated refreshes do not duplicate notifications; failed/permission-denied deliveries remain retryable. Background-delivery claims are not introduced.

---

### P3 — Low priority

#### UX-23 — Dark mode is absent and hardcoded colors block safe theming

**Priority:** P3 | **Batch:** 4 | **Screen/flow:** Entire app  
**Evidence:** `lib/main.dart:26-37` defines only a light `ThemeData`; no `darkTheme`/`themeMode`; hardcoded `Colors.*` usage throughout, for example `lib/features/monitoring/presentation/widgets/current_session_card.dart:53-57,244,287,320`, `lib/features/sessions/presentation/widgets/session_card.dart:79,86,92,98`, and `lib/features/analytics/presentation/widgets/usage_analysis_tab.dart:149,189,352,396`. Only Light Stitch screens are available; no Design System doc was found.

**Current behavior:** The app always renders its light palette. Many components use fixed material colors rather than theme tokens. Enabling a dark theme without refactoring would likely produce unreadable text, badges, charts, and cards.

**Why confusing / risk:** Users with system dark mode or low-light use cases get a bright screen; if dark mode is half-implemented later, contrast and status colors may fail accessibility. Hardcoded colors also increase design drift.

**Proposed improvement:** PD-10 decides whether dark mode is in release scope. If yes, obtain dark design references/tokens and replace hardcoded colors in shared widgets with semantic theme colors before enabling `ThemeMode.system`. Cover charts, badges, alerts, sheets, dialogs, and native notification styling. If no, explicitly defer and do not claim dark-mode support.

**Dependencies:** PD-10; dark-mode design reference/tokens; accessibility contrast review.  
**Acceptance criteria:**

- If approved: system light/dark switching updates every screen, sheet, dialog, chart, empty state, and error state; no hardcoded light-only surfaces or unreadable text remain. Text/background contrast meets WCAG 2.2 AA for normal text, verified on representative screens. Goldens cover both themes.
- If deferred: PD-10 records the exclusion and removes ambiguity from release notes; no partial dark theme is exposed.
- Theme refactoring does not change product calculations, alert behavior, or Stitch light layout.

---

## 9. Confirmed defects, potential risks, and product decisions

### 9.1 Confirmed, code-verified defects and inconsistencies

These are directly demonstrated in current code/reference comparison; they are not assumptions about user behavior.

| Type | Finding IDs | Summary |
|---|---|---|
| Data meaning / trust | UX-01, UX-02, UX-03, UX-08 | Recovered assignment contradicts unverified status; date-only manual entries show fake times/duration; “today” scopes disagree without labels; History day grouping disagrees with Cairo reporting. |
| Alert honesty / reliability | UX-04, UX-05, UX-09, UX-10, UX-22 | Alert readiness hidden and permission misreported; background limit undisclosed; thresholds lack meaning; save friction; one sync path skips reconciliation. |
| State freshness / availability | UX-06, UX-07 | Tabs show stale data; network-name failure is silent and has no recovery path. |
| Flow and Stitch parity | UX-09, UX-11, UX-12, UX-13, UX-14, UX-15, UX-16, UX-17, UX-18 | Missing or mismatched copy, flow order, period controls, chart information, alert presets/status, History headers, details structure, and first-run guidance. |
| Language / terminology / notifications | UX-19, UX-20, UX-21 | Inconsistent technical terms, unexplained badges, ambiguous native wording, no Arabic/RTL support. |
| Theme / platform readiness | UX-23 | Light-only theme and hardcoded colors. |

### 9.2 Potential risks and hypotheses (need device or user validation)

These are not claimed as confirmed defects until tested. They should be validated in Section 12.

| ID | Potential risk | Why it matters | Related findings/questions |
|---|---|---|---|
| R-01 | Residents may believe choosing a network label connects them to Wi-Fi even after the note is added. | A core mental model error; behavior could change how they use Wi-Fi. | UX-13; Q-01 |
| R-02 | “Recovered” and “Unassigned” may be interpreted as a connectivity/error state rather than a data-confidence state. | Misreading unverified data as measured or thinking Wi-Fi is broken. | UX-01, UX-19; Q-02 |
| R-03 | Requesting notification and location permissions together may increase denial rates and reduce understanding. | Denying location hides network name; denying notifications breaks alerts. | UX-04, UX-07; D-01–D-04 |
| R-04 | Android/OEM permission behavior differs (Android 13+ vs older, “don’t ask again,” MIUI/Samsung/Oppo settings paths, channel disable). | The current “permission_denied” mapping may not reflect what the user sees; recovery actions could lead to wrong screen. | UX-04, UX-07; D-01–D-05 |
| R-05 | Alert timing under Doze/battery optimization or when the isolate is stopped may differ from user expectations and OEM defaults. | Product truth only allows a disclosure, not guaranteed delivery; test devices need to show actual limits. | UX-05; D-06–D-07 |
| R-06 | Residents on non-Cairo device timezones may be confused by “Today” based on Cairo reporting day, especially near midnight. | Cairo grouping is a product truth; copy must explain it without making the app feel wrong. | UX-08; Q-05, D-08 |
| R-07 | Date-only manual entries stored at local noon could shift into a neighboring Cairo reporting day on extreme device timezones, and their noon anchor could affect in-day ordering. | Display fix alone may leave edge-case day-assignment confusion. | UX-02, UX-08; D-08 |
| R-08 | Stacked/aggregated charts for long ranges could hide sparse days if aggregation is unclear. | A visually cleaner chart might still obscure usage patterns. | UX-15; Q-06 |
| R-09 | Arabic translation expands/condenses labels and RTL chart/axis behavior may break layouts. | Localization QA is required; cannot rely on English screenshots. | UX-21; D-10 |
| R-10 | Dark theme applied over hardcoded colors could reduce contrast or hide chart series. | Must not expose a half-implemented theme. | UX-23; D-10 |

### 9.3 Product decisions requiring approval

The following decisions must be recorded before the affected finding is implemented. Recommended choices are included for decision velocity.

| ID | Decision needed | Options and recommendation | Affects | Needed before |
|---|---|---|---|---|
| PD-01 | Can recovered (unverified) records be manually labeled/reassigned? | **A (recommended):** No — keep recovered read-only for labels; only measured unassigned sessions can be assigned. **B:** Allow with explicit unverified warning, retained Recovered type, and audit trail. | UX-01, UX-18 | Batch 2 |
| PD-02 | What usage does each “today” figure represent, and should the Dashboard overview include manual entries? | **Recommended:** Keep alert counted usage = Measured + Recovered (manual excluded, G5). Label overview as recorded usage including manual; label alerts as counted usage excluding manual. Alternative: show counted usage first on Dashboard and move all-records view to a labeled secondary card. | UX-03, UX-11, UX-16, UX-17 | Batch 2 |
| PD-03 | What exact wording describes background alert limits and notification delivery? | **Recommended:** Persistent plain-language disclosure on Alerts and Dashboard readiness: checks occur on app open/resume/sync; no alert can arrive while Android has stopped the app. Forbid guaranteed-delivery language. | UX-04, UX-05, UX-09, UX-16 | Batch 2 |
| PD-04 | Should History grouping and Analysis copy follow Africa/Cairo reporting day even though the Stitch footnote says “local midnight”? | **Recommended:** Yes — use Cairo everywhere (G6), update footnote/header qualifiers, and record the Stitch copy deviation as an intentional product-truth correction. | UX-08, UX-14, UX-17 | Batch 2 |
| PD-05 | Should alert settings autosave or keep an explicit Save? | **Recommended:** Autosave valid blurred/toggled changes with saved/failed feedback; if the team prefers explicit Save, add dirty state, leave warning, disabled/blocked invalid Save, and inline field errors. | UX-10, UX-09 | Batch 3 |
| PD-06 | What is the canonical period taxonomy, and should Usage Analysis use Stitch’s Daily/Weekly/Monthly/All Time segments? | **Recommended:** One shared Cairo-based vocabulary (Section 8 UX-14); align Analysis to the Stitch segmented control with exact range mapping, or approve and document an exception. | UX-14, UX-15 | Batch 3 |
| PD-07 | Where should network labeling live relative to Start/Stop, and how closely should it match Stitch? | **Recommended:** One primary classification control grouped with Current Session; idle flow label→Start, active flow current label→Stop, per Stitch; confirmation card actions say “Use as label”/“Keep unassigned.” | UX-13, UX-20 | Batch 3 |
| PD-08 | What first-run guidance should be added if Stitch has no onboarding screen? | **Recommended:** Dismissible one-time “How NetScope works” card on Dashboard plus permanent help link; no blocking carousel. | UX-12 | Batch 3 |
| PD-09 | Is Arabic/RTL required in the target release? | **Recommended:** Confirm explicitly now. If yes, plan Batch 4 after copy freeze; if no, record deferral. | UX-21, UX-20 | Entry to Batch 4 |
| PD-10 | Is dark mode in release scope, and what design references/tokens apply? | **Recommended:** Defer until dark references/tokens exist; do not expose partial dark mode. If in scope, allocate design time before Batch 4. | UX-23 | Entry to Batch 4 |

---

## 10. Simplified flows

These target flows remove steps, jargon, and ambiguity without changing product truths. They should guide Batch 2 and 3 design reviews.

### Flow A — First time: start measuring without learning the internal model first

**Current:** Launch → Dashboard with many cards → user guesses whether to choose a network or tap Start → system asks for notifications + location with no rationale → network name may disappear silently.

**Target:**

1. Launch Dashboard; one-time “How NetScope works” card explains: whole-Wi-Fi measurement, network labels, manual vs alerts.
2. Wi-Fi connected state is clear. Network label control sits with Current Session and says “Only labels usage; does not connect Wi-Fi.”
3. Tap **Start monitoring**. In-context rationale explains notification permission (for limit alerts) and, separately/contextually, location permission (only for network name). Denying either does not block monitoring.
4. If location is denied, Current Session shows “Network name unavailable — allow location to show it” with an action; user can still add/choose a label.
5. Active card shows current network label and alert status directly below.

**Success measure:** User can start monitoring, explain why location is requested, and correctly state that labeling does not change Wi-Fi connectivity.

### Flow B — Daily check: know my status in one screen

**Current:** Current Session → label controls → usage overview → alert card after overview; “today” figures use different scopes; alert card looks active even when notifications are off.

**Target order:** Current Session (label + Stop) → Daily usage alert card (used/limit, % of limit, GB left/limit reached, configure, notifications-off warning, counted scope) → Usage Overview (recorded usage scope + clear chart) → interface-level note.

**User answers in under 10 seconds:** How much counted usage today? How close to my limit? Will an alert notify me? What counts toward the limit?

**Success measure:** ≥4/5 test participants correctly identify which number counts toward alerts and whether notifications are enabled.

### Flow C — Add missed usage without corrupting the story

**Current:** FAB → form lacks exclusion note and date-only explanation → save → History shows noon-to-noon/`00:00` if date-only; Dashboard total may be stale.

**Target:**

1. FAB opens **Add manual usage**; subtitle says “Manual entries are excluded from daily limit alerts.”
2. Time is clearly optional; helper says leaving time blank records date only with no time/duration.
3. Save succeeds; History, Analysis, and Dashboard invalidate/refresh; History shows “Date only” / “Time not recorded”; daily alert count does not change.
4. Session Details shows clean fields and manual badge; edit/delete remain available.

**Success measure:** User can add a date-only entry and correctly explain whether it affects History/Overview and whether it affects daily alerts.

### Flow D — Set a daily limit and understand exactly what will happen

**Current:** Alerts page → enter GB → 50/80/100 chips with no amounts/status → Save → permission card may say denied though never asked → no background explanation.

**Target:**

1. From Dashboard alert card: “Set daily limit” (or Configure) → Alerts page.
2. Choose 2/5/10 GB or custom. Thresholds show computed amounts and Next/Hit state.
3. Exclusion and cadence statements sit next to the values: manual excluded; each threshold fires at most once per Cairo day; checks occur on open/resume/sync; no guarantee while app is stopped.
4. Notification readiness card offers an in-app request with rationale; if blocked, opens correct settings.
5. Changes save with obvious success/failure feedback (autosave or clear Save contract), inline validation. Return to Dashboard shows refreshed card and readiness.

**Success measure:** User can state what 80% equals in GB, whether a threshold has been hit, whether notifications are allowed, and when alerts are checked.

### Flow E — Review, label, and trust history

**Current:** History tab shows day headers in device time, cards with badges/raw info, recovered selectable like measured, stale list on tab switch, icon-only classification history, details cluttered.

**Target:**

1. Opening History refreshes; day groups use Africa/Cairo with resolved date + daily total.
2. Cards show plain labels: Total usage, Download, Upload; date-only manual shows “Time not recorded”; badges Measured/Recovered/Manual explained via legend.
3. Recovered records are visibly unverified and not labelable (pending PD-01); measured unassigned records can be multi-selected and labeled. Reassignment history is discoverable with text + icon.
4. Tapping a card opens clean Session Details; recovered read-only explanation; manual edit/delete retained.
5. Usage Analysis reloads when shown, uses consistent period controls, and shows readable Download/Upload charts.

**Success measure:** User can identify which records are verified, change a measured session’s label, and find the history of that change without help.

---

## 11. Acceptance criteria and release gates

Per-finding acceptance criteria are in Section 8. The batch-level gates below determine when implementation can be considered complete.

### Batch 2 gate — Trust and data clarity

- Every P1 finding in Batch 2 (UX-01–UX-09, UX-11, UX-22) satisfies its acceptance criteria, with tests for data/scoping/timezone/sync/permission state.
- PD-01 through PD-04 decisions are recorded; no implementation contradicts a product truth in Section 3.
- Device checks confirm: permission allow/deny/permanent-deny flows, network-name unavailable state, Cairo grouping under non-Cairo timezone, alert readiness reflected on Dashboard.
- No regression in native traffic measurement, recovery strictness, manual alert exclusion, Cairo reporting boundaries, or once-per-day alert dedupe.
- No screen presents two unqualified “today” totals or claims guaranteed background delivery.

### Batch 3 gate — Simplify and align

- All Batch 3 findings and their acceptance criteria are met, or a documented product/design exception is recorded with owner and rationale.
- PD-05 through PD-08 decisions are recorded.
- Round 2 moderated usability test meets comprehension targets: at least 4/5 participants correctly explain label-only behavior, alert-counted scope, date-only manual entries, and background alert limits; no participant believes recovered usage is verified.
- Stitch light screens have been re-compared and every delta is either implemented or intentionally documented (including the approved Africa/Cairo footnote deviation).
- Arabic/RTL strings are ready for Batch 4 (string inventory frozen; English copy approved).

### Batch 4 gate — Platform and language

- PD-09 and PD-10 decisions are recorded.
- If Arabic/RTL is in scope: native Arabic review passes; all screens, sheets, notifications, and RTL layouts pass device checks, including 200% text scale.
- If dark mode is in scope: dark references/tokens exist; both themes pass contrast and golden checks; no hardcoded light-only surfaces remain.
- If a scope is deferred, it is recorded as deferred in release notes rather than left ambiguous.

### Quantitative cross-batch checks

- Alert calculation regression: measured + recovered only; manual excluded; once per `(Cairo day, threshold)`; failed deliveries retried.
- Cairo time regression: fixed instants around Cairo midnight grouped and filtered identically in History, Analysis, and Alerts; device timezone changes do not alter reporting.
- Date-only manual regression: no `00:00` or noon-range rendering in list/card/summary; details shows “Not recorded.”
- Permission regression matrix passes on supported Android versions.
- Zero P0/P1 regressions introduced by later batches, verified by the existing and new tests.

---

## 12. Device and real-world validation

### 12.1 Moderated real-user validation

**Participants:** 6–8 dorm residents who are not developers, including a mix of first-time users and people already using a data-usage app; include Arabic-first and English-first participants. Use their own Android phones where possible. Do not lead participants to the intended answer.

**Method:** 45-minute think-aloud sessions with task scenarios and short explain-back questions. Record task success, time, critical errors, confidence (1–5), and verbatim misconceptions. Run a first round after Batch 2 and a second round after Batch 3.

**Tasks:**

| Task | Prompt | What to observe | Related findings |
|---|---|---|---|
| T1 | “Start measuring your Wi-Fi usage and tell me what NetScope is measuring.” | Do they find Start? Do they think it measures one network? | UX-12, UX-13, UX-19 |
| T2 | “Choose or add a network label before starting. Does that connect you to Wi-Fi?” | Label-only mental model; placement and note visibility. | UX-13, UX-19 |
| T3 | “Deny the permission the app asks for, then explain what you can and cannot see.” | Permission comprehension; network-name unavailable recovery. | UX-04, UX-07 |
| T4 | “Add a manual entry using only a date. Find it in History and tell me when it happened.” | Expectation of optional time; date-only display honesty. | UX-02, UX-11 |
| T5 | “Add 2 GB of manual usage, then compare the Dashboard, History, and Alerts numbers.” | Scope confusion; stale data after adding; explain differences. | UX-03, UX-06, UX-11 |
| T6 | “Set a 5 GB limit and explain what 80% means and whether an alert has been sent.” | Threshold comprehension, Next/Hit state, presets, save behavior. | UX-09, UX-10 |
| T7 | “Turn notifications off, then look at the Dashboard alert card. What will happen when you reach the limit?” | Alert readiness visibility; background limitation understanding. | UX-04, UX-05, UX-16 |
| T8 | “Open History, find today’s usage, and check how much you used today.” | Day grouping, header total, stale list, Cairo/Today labels. | UX-06, UX-08, UX-17 |
| T9 | “Find one of your sessions and explain what kind of record it is and whether you can change it.” | Badge understanding, details structure, recovered/read-only meaning. | UX-01, UX-18, UX-19 |
| T10 | “Find Usage Analysis and tell me which day used the most data.” | Period label semantics, chart axes/legend/tooltip. | UX-14, UX-15 |

**Structured questions (ask after tasks, not as leading prompts):**

- Q-01: What do you think happens when you pick a network before starting?
- Q-02: What does “Recovered” mean to you? What about “Unassigned”?
- Q-03: Why do you think the app asks for location? Is that acceptable?
- Q-04: When would you expect a daily limit alert to arrive?
- Q-05: What does “Today” mean if you travel to another timezone?
- Q-06: On the chart, how would you find the value for a specific day?
- Q-07: Which usage number on the Dashboard counts toward the alert? Why are they different?
- Q-08: What would you expect to happen if you added 2 GB manually with a 5 GB limit?
- Q-09: If Arabic were available, which language would you use? Would you switch inside the app?
- Q-10: Would a dark theme matter to you? Would you expect it to follow your phone?

**Success thresholds:** Target ≥4/5 participants per key comprehension item; zero participants believing manual usage counts toward alerts; zero participants believing label selection connects Wi-Fi without correcting themselves after a prompt; at least half can find and state notification readiness without help.

### 12.2 Device and configuration validation matrix

| ID | Device/configuration | Validation steps | Expected result | Related |
|---|---|---|---|---|
| D-01 | Fresh install, Android 13+ | Grant notification and location when prompted; inspect wording and permission state. | Separate rationale is understandable; both permissions allowed; no misleading “denied” before prompt. | UX-04, UX-07 |
| D-02 | Fresh install, Android 13+ | Deny location, allow notifications; start monitoring. | Monitoring runs; “Network name unavailable” + recovery action; manual label works; alerts remain ready. | UX-04, UX-07 |
| D-03 | Fresh install, Android 13+ | Deny notifications, allow location; set a limit. | Dashboard and Alerts both clearly warn notifications are off; in-app action can prompt or open correct settings; no “alerts active” implication. | UX-04, UX-05 |
| D-04 | Android 10/11 (pre-13) plus one modern OEM (Xiaomi/Samsung/Oppo) | Repeat allow/deny/channel-off/blocked flows; inspect settings deep links. | Correct state mapping; deep links land on the right page; no Android-13-only copy used on older versions. | UX-04, UX-07 |
| D-05 | Notification channel disabled manually | Disable “Daily Usage Alerts” channel in system settings; return to app. | Alerts page and Dashboard show channel-off state and recovery instruction. | UX-04 |
| D-06 | Screen off, app backgrounded, 10–15 minutes, battery optimization default | Set 80% threshold, cross it while app is backgrounded; observe alert timing; then resume app. | Record whether the Flutter isolate continues reconciling on that OEM. If an alert arrives, it must be attributable to an active sync path; do not infer guaranteed background delivery. After resume/sync, the threshold is delivered at most once. Observed behavior matches the approved disclosure. | UX-05, UX-22 |
| D-07 | Force-stop app from Android settings | Cross threshold while force-stopped; reopen app. | No alert while stopped; after reopen/sync, alert is evaluated and deduped. UI never promised otherwise. | UX-05 |
| D-08 | Device timezone set to UTC and to New York; Cairo boundary session | Create/simulate sessions just before/after Cairo midnight (and at week boundaries); check History headers, filters, Analysis, alerts. | All surfaces agree on Cairo day; no device-local grouping mismatch; footnote says Africa/Cairo. | UX-08, UX-14 |
| D-09 | Rotate/large text: 200% font scale | Inspect Dashboard, History cards, details, Alerts, chart, notification shade. | No clipped critical values; chart labels/tooltips remain usable; no overlapping buttons. | UX-15, UX-19 |
| D-10 | Arabic locale + RTL; dark mode if approved | Run all main flows and screenshots; native Arabic review. | RTL layout mirrors correctly and text is not clipped; dark contrast passes; if deferred, feature is not exposed. | UX-21, UX-23 |
| D-11 | Alert retry after denied/failed notification | Cross threshold with notifications denied; then enable notifications and resume/sync. | Threshold was not marked delivered; alert is attempted once enabled and not duplicated after marking delivered. | UX-04, UX-22 |

---

## 13. Batch 2 / Batch 3 / Batch 4 implementation order

### Batch 2 — Trust and data clarity (first implementation batch)

**Goal:** Make every number, day boundary, permission state, and alert statement honest and reliable before redesigning layouts.

**Entry criteria:** Product owner approves this report and records PD-01, PD-02, PD-03, PD-04. Branch remains protected from unrelated refactoring.

**Scope, in order:**

1. **Decisions first:** PD-01–PD-04.
2. **Data-truth fixes:** UX-02 (date-only manual display), UX-08 (Cairo grouping/footnote), UX-03 (scope labels and consistent counted usage), UX-01 (recovered assignment per PD-01).
3. **Alert-honesty fixes:** UX-04 (permission readiness/request flow), UX-05 (background disclosure + shared reconciliation copy), UX-22 (History sync reconciliation), UX-09 (threshold amounts/status/presets/cadence copy), UX-11 (manual exclusion subtitle).
4. **Freshness and availability:** UX-06 (tab/mutation refresh), UX-07 (network-name unavailable state + recovery).
5. **Verification:** Batch 2 tests, permission/timezone/background device matrix, first moderated round.

**Exit gate:** Batch 2 gate in Section 11. No P1 from this batch remains open; product truths G1–G12 are regression-tested.

### Batch 3 — Simplify core journeys and Stitch alignment

**Goal:** Reduce cognitive load and align high-value screens with approved Stitch light references, without changing calculations or product truths.

**Entry criteria:** Batch 2 complete; PD-05–PD-08 recorded; English copy glossary approved (or approved with comments); round 1 findings incorporated.

**Scope, in order:**

1. **Copy/terminology foundation:** UX-19 glossary and badge legend; coordinate copy with UX-20 native strings.
2. **Alert settings day-to-day flow:** UX-10 save/validation model; remaining alert card/chart alignment from UX-09/UX-16.
3. **Dashboard/network flow:** UX-16 alert card placement/content; UX-13 classification placement and label-only explanation; UX-12 first-run how-it-works card.
4. **Analysis and History:** UX-14 period taxonomy/controls; UX-15 chart clarity/accessibility; UX-17 group headers; UX-18 Session Details cleanup.
5. **Native notifications:** UX-20 wording and resource extraction.
6. **Verification:** Stitch re-comparison, tests, second moderated round, copy freeze for Arabic.

**Exit gate:** Batch 3 gate in Section 11. All Batch 3 findings meet acceptance criteria or carry a written exception; satisfaction/comprehension targets met.

### Batch 4 — Platform, language, and polish

**Goal:** Ship language and theme support cleanly after the English product language is frozen.

**Entry criteria:** Batch 3 copy freeze; PD-09 and PD-10 recorded; design references/tokens for any approved theme mode available.

**Scope:**

1. **Arabic/RTL (if PD-09 approved):** localization infrastructure, full translation, RTL layout fixes, native notification localization, Arabic QA. UX-21.
2. **Dark mode (if PD-10 approved):** semantic theme tokens, hardcoded color replacement, contrast pass, golden tests. UX-23.
3. **Final accessibility and device sweep:** 200% text scale, screen-reader labels for charts/icon actions, expanded notification checks, OEM battery behavior disclosure re-check.
4. **Verification:** Batch 4 gate, native Arabic review (if applicable), final real-device matrix.

**Exit gate:** Approved release scope is complete; deferred items are explicitly recorded; no open P0/P1 issues; no regression in product truths.

---

## 14. Audit limitations and assumptions

- This is a **static audit**, not a runtime test. Permission-dialog sequencing, SSID behavior, OEM battery policies, and notification timing must be confirmed on devices (Section 12).
- Only the **six Stitch Light reference photos** were available. No dark-mode screenshots or Design System document were found. Dark-mode recommendations are therefore conditional and require design input.
- The Stitch Usage Analysis footnote says “local midnight,” which conflicts with the product truth of Africa/Cairo reporting. This report treats the product truth as governing and flags the copy change for approval rather than silently implementing either version.
- No Arabic content was present in the current UI or native notifications. Whether Arabic/RTL is a release requirement is a product decision (PD-09), not assumed.
- Potential user-interpretation issues (R-01–R-10) are hypotheses until validated with residents. They are separated from confirmed code findings.
- The report does not change or challenge the correctness of NetScope’s measurement, recovery, or alert arithmetic; it challenges how those truths are presented, sequenced, and explained.

---

## 15. Approval gate

**Decision requested from the product owner:**

1. Approve this audit report as the Batch 1 output.
2. Record decisions on **PD-01 through PD-04** before Batch 2 starts; indicate whether PD-05 through PD-10 should be decided now or at their batch gates.
3. Confirm Batch 2 scope and priority order in Section 13.
4. Confirm whether any finding is rejected or intentionally deferred, with rationale.

**Stop point:** No implementation begins until approval is given. The working tree currently contains only this report as an untracked file; application source and tests remain unchanged.
