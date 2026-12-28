# 14 · ShadowTracker test matrix

**Release blocked · VERIFICATION INCOMPLETE** · 27 December 2026

The initial 86 XCTest cases passed in debug, release, Thread Sanitizer and Address Sanitizer runs. The hosted dashboard passed 40 accessibility assertions. The installed menu, real sign-ins, complete keyboard journeys, VoiceOver and public distribution still need direct evidence. No control earns an interaction pass from a screenshot.

The original matrix below covers the candidate controls at `5458fe5`, the follow-up Settings accessibility labels in the working tree and the core at `387a063`. The [overview](01-PROJECT-OVERVIEW.md) defines the acceptance criteria. [Register 13](13-DEFECT-REGISTER.md) owns severity and resolution for all confirmed IDs. The cases below describe repeatable checks. Defect closure requires a separate decision.

## Current qualification

For 8cf78de use the [current logs](16-REGRESSION-REPORT.md) and X001–X230. The survey describes the first inventory. Later rounds preserve its rows, add executable regressions and identify new checks separately.

## Round 6 qualification

At efd775d all 182 methods passed in each of four configurations. The hosted and simulated control runs passed 257 assertions plus three rejected mutations. The packaging harness passed 16 cases. Four disposable starts shut down cleanly. See [report 16](16-REGRESSION-REPORT.md) for warning, timing and scope details.

## Round 5 qualification

At 9332820 all 172 cases passed in each of four configurations, alongside four starts, 232 hosted or simulated assertions, three rejected mutations and 16 packaging fixtures. At 2ced119 the qualification covered 155 cases and 163 hosted checks. A supplemental [discovery run](Evidence/Discovery/README.md) at that stage added 15 checks. The [retry harness](Evidence/Retry/README.md) reproduced 16 failures of 37 on the prior build. [Report 16](16-REGRESSION-REPORT.md) separates the scope and exceptions. The original workflow table records the evidence collected in that round. Later supplements expand specific coverage.

## Round 3 rerun

The [regression report](16-REGRESSION-REPORT.md) supersedes the earlier run counts. At 544ba1d all 134 distinct cases passed in each of four configurations. Four isolated starts and exits passed. Desktop interaction remains open. Preserve original X identifiers and use the supplement for newly added tests.

## How to read the results

| Status | What the evidence establishes |
|---|---|
| **Executed** | A local operation ran and recorded the stated result. The result applies only to the named operation. |
| **Simulated** | The test ran with synthetic profiles, responses, clocks or credential stores. The assertion passed in that environment. |
| **Partial** | Some layers ran or the route was traced in source. The final column specifies the missing interaction or boundary. |
| **Blocked** | The complete check has no observed result. It requires a live test desktop, authorized account, hardware, signing identity or other environment identified in the row. |

### Evidence and repeat conditions

- **X01–X86** reference the [case index](#xctest-case-index) below. The order follows the [debug log](Evidence/gate/debug.log) copied from `../../scratch/shadowtracker-1615/gate/debug.log` from the repository root. Matching suites ran in [release](Evidence/gate/release.log), [Thread Sanitizer](Evidence/gate/thread.log) and [Address Sanitizer](Evidence/gate/address.log). These are four runs of the same cases. The trailing Swift Testing message about zero tests is separate from XCTest. The time inside XCTest was 0.970, 0.835, 1.100 and 1.365 seconds respectively on Apple silicon, macOS 27.3.1, Swift 6.4.
- **AX** refers to the [hosted dashboard checks](Evidence/Accessibility/README.md), [tree](Evidence/Accessibility/run.log) and [repeat](Evidence/Accessibility/repeat.log). The later [AX run](Evidence/gate/ax.log) also recorded 40 checks and zero failures with the updated dashboard inputs. The test window receives accessibility actions and key equivalents directly. Window navigation calls a recorder. The harness emits a deprecation warning for its process-local accessibility opt-in.
- **Render** names a [candidate image pair](Evidence/candidate/) using the stem before `-light.png` and `-dark.png`. [Review.swift](Evidence/Review.swift) hosts the views without active navigation. Eleven scenes yield 22 images. The separate [baseline](Evidence/baseline/) has four pairs. For edits after a captured image, use the new render output and record the source revision.
- **Perf** uses [matched runs](Evidence/Performance/README.md), [per-cycle timings](Evidence/Performance/stages.csv) and [process measurements](Evidence/Performance/process.csv). The earlier [intermediate run](Evidence/Performance/a4399a7/README.md) remains separate.
- Review copies of the [run logs](Evidence/gate/) preserve the results outside scratch. The case index, [test sources](../Tests/ShadowTrackerTests/), [app controls](../Sources/ShadowTracker/) and linked harnesses are the repeat path. Record revision, machine, OS, build, fixture, steps, switches, elapsed time, errors, recovery and final state for each rerun. Keep secrets, live identifiers and sign-in codes out of artifacts.

For desktop repeats, use a disposable macOS user with an empty store first. Then repeat with two same-provider accounts, one other provider, one paused row, a long label and an expired window. Exercise every control by pointer and keyboard. Repeat the five core jobs with VoiceOver. Capture the first failed step separately from a successful retry. Use only approved test accounts for external journeys.

## First use and the macOS shell

| Case and defect | Start and action | Expected outcome | Result and evidence | Remaining repeat |
|---|---|---|---|---|
| F01 · ST-01, ST-06 | Launch without an account file, then with an intentionally empty file and local profiles present. | Welcome opens with no enrolled profile, invented balance or provider request. | **Partial** · X41 preserves an empty test store. AX welcome and Render welcome show the initial choices. | Launch the bundle in both states. Observe the status item, first popover, account writes and outbound request count. |
| F02 · ST-06, ST-29 | Choose **Add Account…**, **Find Local Accounts…**, then **Explore with Sample Data** on separate clean runs. | Each reaches its own destination. Backing out leaves no account. | **Partial** · AX delivered both navigation callbacks and entered preview. X41 covers a draft. | Open actual windows, cancel each route and relaunch. Count any extra step to return to the dashboard. |
| F03 · ST-07, ST-26 | Preview with a real pin and a pending refresh. Expand a sample. Exit through the header, context menu, Accounts and General on separate runs. | The menu says Preview. Real mutations and polling stay off. The original pin, identity and history return. | **Partial** · X39, X43, X48 and AX entry and exit passed. Render demo and expanded cover the sample visuals. | Repeat all four exits, including quit and reopen while preview is on. Compare real stores and provider counts. |
| F04 · ST-38 | Pause every account. Choose **Manage Accounts…**. | Paused guidance leads to Accounts. Resuming one restores that row. | **Partial** · AX recorded Manage Accounts. X25, X42 and Render paused cover the state. | Verify actual tab selection, Resume and return. Remove the final row and reopen to confirm welcome. |
| F05 · ST-26, ST-27, ST-44 | Click the menu gauge twice, click outside, reopen and hover in each display mode. | One transient popover toggles. Gauge, tooltip, spoken value, pin and current quota agree. No current reading gives a dash. | **Partial** · X19, X20, X47 test selection and units. Status-item drawing and tooltip routing were inspected in [StatusBarController](../Sources/ShadowTracker/StatusBarController.swift). | Check the real menu against a known reading, an expired pin and an empty store on both light and dark menu bars. |
| F06 · ST-07, ST-29, ST-44 | Right-click the gauge. Choose **Refresh Now**, **Find Local Accounts…**, **Add Account…**, **Settings…**, **Quit ShadowTracker**. Repeat in preview. | Each command runs once. Preview replaces the first three with **Exit Preview**. The next left click still opens the dashboard. | **Blocked** · Native status menu has source coverage only. | Run each item in its own desktop pass, quitting last. Check command targets again after closing a menu with Escape. |
| F07 · ST-12, ST-29 | Use footer **Settings…**, **Find Accounts…**, **Quit** and the header **Add Account**. Reopen an editor, discovery window and Settings. | Existing windows come forward. No duplicate sign-in starts. Close releases each window and an editor sheet returns to its draft. | **Partial** · AX recorded ⌘N, ⌘, and ⌘Q callbacks. Render many shows footer controls. | Check title-bar close, Escape, window switching and actual process termination during a slow check. |

## Local discovery and account editor

| Case and defect | Start and action | Expected outcome | Result and evidence | Remaining repeat |
|---|---|---|---|---|
| A01 · ST-06, ST-39 | Open discovery from welcome, footer, right-click and Accounts. Compare empty, inaccessible, already listed and mixed folders. | Progress gives way to distinct results. Empty results offer **Add Account…**. A failed scan gives recovery guidance. | **Partial** · X17, X18, X54 cover synthetic folders, missing directory and merge behavior. | Deny access to a disposable folder and Keychain separately. Check partial discoveries, all four entry points and the manual fallback. |
| A02 · ST-06, ST-09 | Tick and untick one sibling. Use **Scan Again**, **Cancel**, Escape, close and **Add Selected (n)**. | Selection starts empty. Rescan clears it. No selection disables Add. Only confirmed sources are saved and checked once. | **Partial** · X08, X17, X42, X54, X55 cover deduplication and selected imports. | Close while scanning, select only the second account, reopen and rescan. Deny a save and check that no new profile appears. |
| A03 · ST-08, ST-11 | Change **Provider** and **Account name**. Try blanks, whitespace, a case-only duplicate, a custom name and an existing profile. | A unique suggestion follows provider changes. A custom name survives. Invalid names cannot save. Existing provider stays fixed. | **Partial** · X08, X11–X13 and Render add. | Switch through all five providers and inspect the actual default action, focus, field clearing and validation text. |
| A04 · ST-04, ST-08, ST-11 | Change **Connect using**. Enter or **Choose…** a profile folder. Try a relative path, the same default under another name, a path with spaces and picker cancellation. | Only applicable fields appear. Invalid or duplicate sources block submission. Existing connection metadata survives a label-only edit. | **Partial** · X08, X11, X13 and X52 cover the draft and its identity. | Check the native file panel with hidden folders, unreadable paths, Cancel and a valid custom folder. |
| A05 · ST-04, ST-13 | Use **Access token** with empty, malformed and synthetic valid input. Switch sources. Leave a saved token blank on edit. | The secure field clears on switching. Blank preserves an existing item. Only verified replacements commit. | **Simulated** · X04–X07, X13, X77, X78 cover validation, the credential double and routing. | Verify actual masking, no secret in logs or profile files, rejection on denied access and recovery without overwriting the prior item. |
| A06 · ST-11, ST-26 | Toggle **Track this account** on edit and **Pin usage to the menu bar**. Save changes and reopen. | Paused profiles cannot be pinned. One enabled pin survives, and a new pin replaces the old one. | **Partial** · X31, X42, X47. | Check both toggles, disabled state and persistence through the form and Settings. |
| A07 · ST-04, ST-12, ST-13 | Use **Verify & Add Account**, **Verify & Save** and **Save Changes**. Cancel, close or remove the original from another window while checking. | A single verification commits the accepted draft. A failed or abandoned change leaves saved readings and credentials intact. | **Simulated** · X01, X03–X07, X33, X41, X52 and X53. | Press Return twice, cancel during the actual save, then compare file contents and test Keychain item counts before and after relaunch. |
| A08 · ST-11, ST-18 | Open a legacy **Current connection**. Compare the previous CLI sign-in path with the current editor. | The saved source is preserved where supported. No command is submitted to Terminal merely by choosing a connection. | **Partial** · X11 checks retained sources. The current editor has no Terminal login or separate Re-Verify button. | Open each legacy fixture. Inspect the migration prompt and cancel. Confirm no Apple Events request or silent source switch. |

## Provider selection and sign-in

The [source picker](../Sources/ShadowTrackerCore/Models/AccountSetupDraft.swift) exposes these choices for a **new** profile. Test the absence of each excluded option, including after switching from a provider that offered it. A legacy “Current connection” is an edit path. X10–X13 exercise the option lists and migration. X77 checks synthetic bearer routing for the four applicable providers.

| Case and defect | Offered sources | Excluded for a new account | Result and evidence | Required repeat with a permitted test profile |
|---|---|---|---|---|
| P01 · ST-08, ST-24, ST-25 | Codex · default browser, default local, profile folder, access token | Cockpit, custom Muse CLI | **Simulated** · X55, X63, X77, X80, X84. Separate Codex profiles persist. Rejected or empty responses supply no invented quota. | Compare two work folders and one personal account against the respective provider readings. Disconnect the network with recent local sessions. Verify no usage estimate from session count. |
| P02 · ST-08, ST-14, ST-19 | Claude · default or custom **Usage folder** with a Claude Code status line export | Browser, token, Keychain, Cockpit, custom CLI | **Executed** · X02, X09, X10, X69–X72 ran local validation and a Python helper with fixture input. X62 tests the legacy parser only. | Use **Reveal in Finder**, **Copy Command**, **Check File & Add** and **Check File & Save**. Check quoted paths, missing Python, missing or stale export, fresh session and restoration of the previous formatter. Confirm no Claude credential access. |
| P03 · ST-09, ST-11, ST-25 | Antigravity · default local, profile folder, Cockpit, access token | Browser, custom Muse CLI | **Simulated** · X17, X61, X73, X76, X77, X83. Missing or ambiguous keys fail. Render expanded shows the two pools under one account. | Use **Choose…** for the credentials file, enter an exact account key, then a removed and duplicate key. Compare model pools to that account. Exercise **Edit Connection** without adding a Claude subscription. |
| P04 · ST-08, ST-20, ST-25 | Grok · default browser, default local, profile folder, access token | Cockpit, custom Muse CLI | **Simulated** · X64, X68, X77, X79, X82, X83 cover selected identities, billing, reset ordering and old cookies. | Check a single issuer, ambiguous local profiles and denied billing. Confirm banked resets are read-only and no reset request follows rejection. |
| P05 · ST-10, ST-22, ST-25 | Muse · default browser, default local, profile folder, custom Muse CLI, access token | Cockpit | **Simulated** · X57, X65, X75, X77, X81 validate HTTP, CLI and inactive subscriptions. | **Choose…** a trusted executable and optional profile folder. Use **Clear** to restore automatic lookup. Test a non-executable and a missing path. Verify the chosen profile, weekly and short windows, and no CLI launch for token sign-in. |

| Case and defect | Start and action | Expected outcome | Result and evidence | Remaining repeat |
|---|---|---|---|---|
| S01 · ST-11, ST-12, ST-13 | Choose **Continue in Browser**, **Sign In…** from an enabled account, or **Sign In Again…** from its editor. | The default browser opens once. The app checks usage before a durable save. Success returns to the dashboard. | **Partial** · X01, X03–X07, X52 exercise storage with doubles. | Complete each browser-capable provider flow, decline once, approve once and restart. Check account, expiry, refresh and all unrelated profiles. |
| S02 · ST-12, ST-15, ST-33 | At start, approval, exchange, usage verification and saving, exercise **Cancel**, **Close**, Escape and native close where available. Use **Open Browser**, **Reopen Browser** and **Try Again** after failure. | No partial profile. Older attempts cannot overwrite a later one. Reopening the same link keeps the current attempt. Retry starts a new one. | **Partial** · X01, X03, X15, X66 cover several cancellation points. Browser failure and focus are unobserved. | Use an unavailable browser, offline transport, delayed responses and a denied save. Check old account data and close behavior at each stage. |
| S03 · ST-15, ST-16 | Run the Codex loopback callback with early success, wrong state, duplicate arguments, empty code, denial, timeout and cancellation. | Valid completion once. Invalid requests leave the listener available. Denial is sanitized. Timeout or cancellation ends the wait. | **Executed** · X14–X16, X56 used a local HTTP listener with fixture codes. | Repeat with the default browser, a busy callback port and two simultaneous sign-in attempts. Confirm device fallback and port release. |
| S04 · ST-17, ST-19 | Generate a PKCE challenge. Reject malformed session data and unsupported browser URLs. | URL-safe fields, no response secrets in errors, no unintended external open. | **Partial** · X58 checks shape. X86 checks URL and session restrictions. Source uses CryptoKit. | Add a known-answer PKCE vector and validate failure handling at the authorization boundary. Inspect diagnostics using synthetic markers. |
| S05 · ST-41, ST-42 | On a device flow, inspect the code, choose **Copy Code**, wait, cancel and let a second attempt expire. | Clipboard changes only on explicit copy. Repeated slow-downs increase the wait. No extra poll after cancellation or expiry. | **Partial** · X66–X67 simulate waits of 5, 5, 10 and 15 seconds. No clipboard action ran. | Seed a harmless clipboard marker. Exercise Grok and Muse, then the distinct Codex fallback. Verify copy feedback and provider expiry separately. |
| S06 · ST-08, ST-13, ST-21 | Renew a previous session as its account is removed or replaced. Deny Keychain access during renewal and reconnect. | No obsolete credential recreated, no cross-provider access and no valid existing session lost on failed save. | **Blocked** · X04, X05, X27, X32 and X49 cover adjacent synthetic failures. Live renewal and Keychain interaction remain open. | Use a disposable Keychain and provider-approved test identity. Hold the renewal response, complete the edit first, release it, then quit and compare item references after reopen. |

## Reading, comparing and recovering

| Case and defect | Start and action | Expected outcome | Result and evidence | Remaining repeat |
|---|---|---|---|---|
| D01 · ST-26, ST-27, ST-44 | Compare multiple windows. Press the **Tightest quota** headline, pin another row and press **Pinned account**. Unpin. | Each headline identifies the right account and scrolls to it. A failing pin never substitutes another account. | **Partial** · X19, X47 and AX compare and expanded confirm selection, pin, unpin and the headline change. | Test offscreen rows among 12 profiles, unavailable pin, icon-only and restart. Verify scroll destination and keyboard focus. |
| D02 · ST-38, ST-44 | Search **Find an account** by label and email. Use **Clear search**, provider picker, **All providers**, **Clear Filters** and Escape. | Filters intersect. No match is recoverable. Changes to the visible profiles cannot strand an empty selection. | **Partial** · X21 and AX filtered confirm text entry, both clear actions and picker label. | Select actual providers. Pause or remove the final match. Test Escape with and without input, then restore the row. |
| D03 · ST-19, ST-44 | Toggle **Hide account details** and **Show account details** in the header and Display. | Dashboard aliases replace identifiers, search cannot match a hidden identity and the menu tooltip omits it. Setup and Settings still identify accounts. | **Partial** · X21 and AX private check search and the hosted accessibility tree. | Inspect long labels, cards, hover text, errors, expanded sources and menu-bar accessibility values. Relaunch and restore both states. |
| D04 · ST-29, ST-43 | Press the account header twice. Inspect expanded actions, reading age, plan, available credits, banked resets, source and trend. Press **Edit…**. | Disclosure state is announced. The correct account opens. Preview hides live actions. | **Partial** · AX expanded exercised expansion, collapse and Edit callback. X61, X63–X65 and Render expanded cover selected data. | Repeat every provider, credits-only, no plan, single sample, long detail and multiple expanded rows. Verify keyboard access to each action. |
| D05 · ST-24, ST-25, ST-27, ST-33 | Press **Refresh all accounts**, ⌘R, card **Refresh** and **Retry**. Return offline, 401, 403, 429, 500, empty success and then a fresh reading. | Checking is temporary. Only permission failures require connection repair. Temporary failures preserve dated readings outside the headline. Valid data restores the headline. | **Partial** · X44–X46, X80, X84, AX expired and Render failure. HTTP codes used a Codex fixture. AX checked the Retry label. | Trigger the controls in the actual popover and context menu. Repeat with each provider. Verify busy states, **Sign In** versus **Edit Connection**, and recovery after a failed refresh. |
| D06 · ST-27, ST-28, ST-37, ST-43 | Compare remaining and used at 0, 0.2, 20, 67, 99.8 and 100 percent used. Hover reset text and the even-pace marker. | Text, gauge, fill and marker use one direction. Exhaustion differs from above pace. Missing duration suppresses the marker. Expired data cannot win. | **Simulated** · X19–X20, X59–X60, X85 and AX four readable quotas. Render demo and many show examples. | Compare live pixels and spoken values at endpoints, unknown reset, reset crossing and 35-minute expiry. Check rounding, exact reset date and tooltip. |
| D07 · ST-35, ST-36, ST-43 | Enable trends and compare sparse, steady and changing readings, including a reset and a long gap. | Horizontal positions reflect elapsed time. Gaps break the line. Usage is the highest current percentage across windows. Dates and endpoints are available as text. | **Simulated** · X22–X24, X51 and AX usage trend. | Let an installed profile span 48 hours including sleep, pause, restart and a reset. Compare timestamps, line gaps and peak values to saved samples. |

## Preferences, account management and help

Use [SettingsView](../Sources/ShadowTracker/Views/SettingsView.swift) and the stored [preference values](../Sources/ShadowTrackerCore/Models/AppSettings.swift) when repeating these cases. Restore the disposable user’s defaults after OS changes.

| Case and defect | Start and action | Expected outcome | Result and evidence | Remaining repeat |
|---|---|---|---|---|
| G01 · ST-29, ST-38, ST-44 | Open Settings twice. Cycle **General**, **Accounts**, **Display**, **Help & About** in both directions. Reopen through Manage Accounts. | One window, one selected section and the requested destination. All controls remain reachable with a warning visible. | **Partial** · Render general, accounts, display and help. | Check segmented selection, focus, content scrolling, close, reopen and return from each child window. |
| G02 · ST-03, ST-34 | In General set **Refresh usage** to 30 seconds, 1 minute, 2 minutes, 5 minutes and 15 minutes. Change interval while a request runs. | One minute by default. The saved choice survives quit. One schedule follows the latest choice without duplicate work. | **Partial** · X26 covers an extreme value. Render general shows the picker. | Time two intervals at each setting. Relaunch with zero, negative, 1e20 and unknown legacy values. Check unrelated preferences. |
| G03 · ST-40 | Turn **Launch at login** on and off. Exercise denial, pending approval and **Open Login Items…**. Change status externally and return. | The switch reflects macOS status. Pending approval and errors give actionable guidance. Enabled registration starts one copy at sign-in. | **Blocked** · Service Management requires an installed build and desktop session. | In a test user, compare actual registration on each activation, fail both register and unregister, sign out and in with each state, then restore the initial state. |
| G04 · ST-07, ST-38 | Turn **Preview with sample data** on. Use **Exit Preview** in Accounts. Repeat with the General toggle off. | Preview explains the pause and hides account management. Previously saved accounts and enabled states return intact. | **Partial** · X39, X43, X48 and Render general. | Toggle during a slow check, reopen Settings, return via each control and compare all real rows and timers. |
| G05 · ST-06, ST-11, ST-39 | Inspect the count and empty state. Use **Find Local Accounts…**, **Add Account…** and ⌘N. Return after cancel and after save. | No duplicates. The count includes paused profiles and updates only after a successful change. | **Partial** · X42, X54–X55 and Render accounts. | Repeat A01–A08 from Settings, including an empty scan and a failed save. Check window focus and list selection. |
| G06 · ST-21, ST-38, ST-44 | Compare two same-name rows. Hover identifiers and statuses. Press **Pause**, **Resume** and **Edit…**. | Provider, identifier and row number disambiguate. Correct status appears for Paused, Checking, Pinned, Tracking, Local only, Out of date, Sign in, Check setup and Check failed. | **Partial** · X31, X42, X44, X49 and Render accounts. | Check announced names and full hover text on truncated rows. Pause while checking, restart, resume, then verify exactly one fresh check and the editor’s account ID. |
| G07 · ST-11, ST-26, ST-44 | Open **More actions** for enabled and paused accounts. Use **Sign In…**, **Pin to Menu Bar** and **Unpin**. | Sign In appears only for enabled providers using remote sign-in. Paused rows cannot be pinned here. Pinning identifies one row and a matching menu headline. | **Partial** · X43, X47 and AX pin exercise the model and dashboard. | Inspect each Settings menu with VoiceOver, including Claude and Antigravity. Sign in from one of two similar rows. Restart with the other pinned. |
| G08 · ST-26, ST-29 | Use **Move Up**, **Move Down** and drag to reorder. Switch Display to Custom Order. | First and last positions disable the corresponding moves. Order persists. The pinned identity and readings stay attached to the same account. | **Partial** · X42 exercises reordering. | Compare drag and keyboard moves at the first, middle and last rows. Restart and inspect both dashboard and Settings. |
| G09 · ST-05, ST-21, ST-31 | Choose **Remove Account…** for a duplicate label. Try **Cancel**, Escape, Return and window close separately. Repeat and explicitly choose **Remove Account**. | Confirmation identifies row, provider, source and consequences. Cancel is the safe default. Explicit approval affects only the unchanged target and leaves the subscription intact. | **Partial** · X28–X34, X38 and X50 cover storage and stale operations. | Listen to the alert, check default and focus return, change the profile before confirming and compare all stores. Repeat with denied cleanup and follow L03–L05. |
| G10 · ST-26, ST-44 | Set **Show** to **Gauge + Tightest Quota**, **Gauge + Pinned Account** and **Gauge Icon Only**. With no pin choose **Choose an account to pin…**. | The shortcut opens Accounts. The selected label and menu agree. Icon-only retains a meaningful accessibility name and value. | **Partial** · X47 and Render display. | Test each choice with zero, current, paused and unavailable pins. Read the actual menu with VoiceOver and compare after restart. |
| G11 · ST-19, ST-28, ST-35, ST-38 | Switch **Quota** between **Remaining %** and **Used %**. Under **Order** choose **Group by Provider**, **Sort by Tightest Quota** and **Custom Order**. Toggle **Show usage trends** and **Hide account details on the dashboard**. | Cards, headline and tooltip agree. Unavailable readings cannot win urgency. Trend visibility changes without losing history. Privacy survives reopen. | **Partial** · X19–X24, X42, AX used and private, Render display. | Repeat all six mode and order combinations with ties, expired windows and mixed providers. Toggle each switch twice. Relaunch and compare menu, header and card values. |
| G12 · ST-33, ST-36, ST-43 | In Help & About read the version, gauge explanation, reset marker, sign-in, Pause, Claude, model pools, removal, local storage and MIT notice. Open **Project help on GitHub**. | Packaged version matches the plist. Recovery steps identify Retry Cleanup and backup restoration. The link targets the ShadowfetchStudio/ShadowTracker HTTPS repository. | **Partial** · Render help shows the hosted view. | Verify version in the bundle, keyboard navigation and default-browser destination. Ask a new user to resolve one stale reading and one failed cleanup using the help. |

## Storage, concurrent work and app lifecycle

Use private temporary directories, synthetic identifiers, instrumented probes and a credential double. Keep a separate byte copy of each damaged fixture and compare it after rejection and restart. A test of simulated Keychain errors does not establish macOS prompt behavior.

| Case and defect | Start and action | Expected outcome | Result and evidence | Remaining repeat |
|---|---|---|---|---|
| L01 · ST-01, ST-03, ST-13 | Open truncated, incompatible, duplicate or unreadable profile data. Try save, remove and import. Corrupt settings separately. Press **Dismiss** on the dashboard and in Settings. | No damaged profile bytes overwritten. Dismiss hides the notice without unlocking an unsafe write. Valid data loads after recovery. | **Simulated** · X26, X27, X30, X35, X37. | Exercise the two actual notice buttons. Restore a copy with the app closed and verify all state after two launches. Deny directory writes independently of decode failures. |
| L02 · ST-02, ST-19, ST-36 | Seed duplicate, orphan, mismatched and legacy cache entries. Include a paused account and a 49-hour sample. | Reopening cannot trap or resurrect a removed account. Cache diagnostics are safe. Expired samples are pruned on disk. | **Simulated** · X22, X36, X40, X43, X51, X74 and X86. | Reverse duplicates and tie timestamps. Reopen twice across the cutoff and compare paused and active histories. Inspect logs, settings and cache for synthetic sensitive markers. |
| L03 · ST-04, ST-05, ST-13 | Independently fail a pending credential write, profile write, cleanup journal or replacement. Cancel during storage. | Failed transactions leave the last committed profile and credential intact. A failed journal stops destructive removal. | **Simulated** · X01, X04–X07, X32, X34, X37 and X52. | Exercise full disk and denied writes in a disposable volume. Interrupt each commit boundary, restart and compare account, reference, history and cache. |
| L04 · ST-05, ST-08, ST-21 | Remove or replace an account whose old key cannot be deleted. Share a key, restore a reference, change providers and retry from a stale editor. | Cleanup waits for valid saved profiles. It excludes external services and referenced keys. Journal entries contain references only. | **Simulated** · X27–X28, X30, X32–X33 and X50. | Deny deletion in a disposable Keychain, restart before unlocking and confirm only the last unreferenced app-owned key can be removed. Inspect journal contents safely. |
| L05 · ST-05, ST-33 | Block history, cache or credential cleanup after removal. Dismiss the warning, use Settings **Retry Cleanup**, restore access and try twice. | Unfinished work stays discoverable. Independent stores recover separately. Repeated cleanup leaves retained profiles and new keys intact. | **Partial** · X28–X30, X32, X35 and X38 cover engine retry and restart. | Press the real button after one failure and after relaunch. Verify the notice disappears only on completion. Confirm no task repeats during normal refresh. |
| L06 · ST-20, ST-21 | Overlap forced, automatic and individual checks. Pause, edit, delete, sign in, stop or enter preview before releasing a delayed reply. | At most one live fetch per saved account. Independent drafts remain isolated. Late data cannot overwrite a replacement or repopulate deleted stores. | **Simulated** · X03, X31, X38, X46, X48–X49, X52 and X68. | Hold two different providers in flight, quit during completion and restart. Repeat while a credential refresh is pending. Compare transport counts and persisted IDs. |
| L07 · ST-22, ST-33 | Run an explicit CLI fixture returning large output on both pipes, then timeout and cancel a sleeping fixture. | Both pipes drain and cancellation returns promptly. | **Executed** · X75 checked 180,000 characters on each stream with local processes. | Repeat with missing executable, nonzero status, a child retaining open pipes and long output. Measure peak memory and confirm child exit and precise user guidance. |
| L08 · ST-27, ST-32, ST-34 | Refresh twelve accounts, pause all, force refresh, resume one. Reopen after a failed attempt. | One history flush per successful batch and zero paused-batch writes. Recent failed attempts suppress immediate repeat requests. | **Simulated** · X25, X42, X45 and X46. | Observe empty and paused timers for two intervals and count dispatches as well as saves. Exercise full 48-hour history and slow disk. Confirm UI responsiveness. |
| L09 · ST-20, ST-27, ST-34 | Sleep across a reset, wake offline, reopen the menu before and after 20 seconds, then reconnect. Repeat after system clock, time-zone and daylight-saving changes. | Expired values leave the headline. Polling resumes once and countdowns remain accurate. No duplicate observers after stop and start. | **Blocked** · X19, X45 and X59 exercise supporting logic. Native wake remains open. | Time wake and reopen requests with a controlled clock and desktop session. Repeat ten launch and quit cycles. Observe idle work, observer lifetime and network recovery. |
| L10 · ST-01, ST-05, ST-19 | Open two copies against a disposable store. Test an upgrade, rollback and restored backup with and without matching app-owned keys. | No silent loss of edits or unexpected deletion. Unsupported formats remain recoverable. Missing credentials lead to repair. | **Blocked** · No multi-instance or installed migration evidence. | Use disposable copies of the prior and candidate bundles and fixtures. Compare data and file permissions at each boundary. Check backup inclusion and rollback separately. |

## Keyboard, assistive technology and platform gates

| Case and defect | Start and action | Expected outcome | Result and evidence | Remaining repeat |
|---|---|---|---|---|
| K01 · ST-29, ST-31, ST-44 | Enable Full Keyboard Access. Reach the status item, menu, popover, every row and window with keyboard only. Use Tab, Shift-Tab, arrows, Space, Return, Escape, ⌘N, ⌘R, ⌘, and ⌘Q. | Predictable focus order and return, reachable actions, safe default on removal and one action per shortcut. | **Partial** · AX exercised ⌘N, ⌘, and ⌘Q in a hosted window. | Complete F02, A02, D01, D05 and G09 without a pointer. Test disabled, busy, search and modal states and all focus transitions. |
| K02 · ST-29, ST-31, ST-43, ST-44 | With VoiceOver, repeat the five jobs with two similar profiles, errors, old data and no quota. | Names, current state, selected filters, row identity, expanded details, value direction, age, reset, pace and chart alternatives are understandable without hover or color. | **Blocked** · AX verifies a subset of the tree. No actual speech run. | Record announced text and focus at each transition, success, failure and cancel. Flag missing or repeated announcements and inability to reach destructive confirmation safely. |
| K03 · ST-28, ST-30, ST-43 | Compare the 11 light and dark scenes. Repeat on the smallest supported display with Increase Contrast, Reduce Motion, Reduce Transparency and Differentiate Without Color. | Text and targets remain legible and reachable. Warning and pace cues have visible text. Small text meets the review target of 4.5 to 1. | **Partial** · Render produced both appearances. X20 checks direction mathematically. | Sample foreground and local background after color conversion on both appearances. Check scaled display, long Unicode and RTL labels, decimal comma, scrolling, focus ring and hit areas. Record ratios and any clipping. |
| K04 · ST-32, ST-34 | Compare matched warm-file refresh, construction and reload with injected data at 12 and 48 accounts. | Preserve IDs and samples while keeping equivalent median refresh within 10% of baseline. | **Executed** · Perf recorded 288 successful cycles. Refresh medians fell from 7.913 to 1.200 ms at 12 and 83.058 to 2.928 ms at 48. | Rerun with identical histories and compare construction, reload and memory separately. Repeat with release optimization and full histories. |
| K05 · ST-22, ST-32, ST-34 | Cold launch, open the popover repeatedly, scroll 48 accounts, leave idle and log a full day including network interruptions. | No hangs, retained windows, excess writes or uncontrolled resource growth. | **Blocked** · Perf uses a warm core process. Construction and reopen were slower and median peak RSS grew by 0.8–0.9 MiB. | On older and current hardware trace launch, idle CPU, energy, peak memory, wakeups, main-thread stalls and frame latency. Compare equal release builds and workloads. |
| K06 · ST-23 | Build debug and release and run both sanitizers against the isolated tests. | Each configuration completes the same set without a test failure or sanitizer finding. | **Executed** · Four 86-case gate logs linked above. | Repeat after the last source change. Check every method was discovered and preserve warnings, failures and environment separately. |
| K07 · ST-23 | Build a local bundle, validate plist and signature, inspect resources, repeat into an occupied destination and simulate signing denial. | Existing bundle survives. A signing failure cannot promote a staged bundle. | **Executed** · [Package log](Evidence/gate/package.log) shows valid ad hoc runtime signature, arm64 executable of 3,413,152 bytes, icon and Claude helper. Existing target exited 1 and denial exited 9. | Repeat into fresh scratch with the same script. For denial use a test-only signer returning 9. Check missing icon/helper and staged cleanup separately. |
| K08 · ST-23, ST-40 | Verify dated distribution artifact, architecture, signature identity, notarization and Gatekeeper. Exercise fresh install, upgrade, login, rollback and uninstall. | Only supported OS and architectures are advertised. A clean system can validate, launch and remove the authenticated artifact. | **Blocked** · Local signature has no team ID. No public delivery or installation check. | With approved distribution credentials and isolated Macs, verify Developer ID, entitlements, ticket and quarantined first launch on macOS 14 and current macOS. Check an older OS rejects launch and Intel separately before claiming support. |

## Repeating and extending the evidence

Run the following from the repository root in an isolated macOS test environment. Use a fresh destination each time. These commands describe a repeat and do not install the bundle.

```bash
set -eu
run="$(mktemp -d ../../scratch/shadowtracker-matrix.XXXXXX)"
swift test
swift test -c release
swift test --sanitize=thread --scratch-path "$run/tsan"
swift test --sanitize=address --scratch-path "$run/asan"
swift build
bash Shadowfetch-Review/Evidence/Accessibility/run.sh
bash Shadowfetch-Review/Evidence/render.sh "$run/screens"
SHADOWTRACKER_DIST="$run/package" bash Scripts/build-app.sh
codesign --verify --strict --verbose=2 "$run/package/ShadowTracker.app"
```

Use the [matched benchmark instructions](Evidence/Performance/README.md) for K04. The separate [eleven-sample render harness run](Evidence/gate/render.log) recorded a 0.822 ms median at 12 accounts against the overview’s 3.628 ms baseline. Keep these separate from the matched warm-file runs. The earlier [76-case run](Evidence/gate/round2.log) recorded two failed error-text assertions in X44. Its [retest](Evidence/gate/retest.log) passed. Retain both results.

### Additional workflow cases

The [BoardWorkflowTests](../Tests/ShadowTrackerTests/BoardWorkflowTests.swift) additions are outside the frozen X01–X86 logs. Run `swift test --filter BoardWorkflowTests` separately. Attach the resulting log to the candidate under review before crediting these cases.

| Related row | Test method | Required observation |
|---|---|---|
| D05, L09 | `testFailedBatchKeepsReadingAgesAndCheckTimeAcrossRestart` | A wholly failed batch retains original reading times, marks failures and restores the attempt time without an immediate retry. |
| D05, L09 | `testMixedBatchKeepsReadingAgesAndCheckTimeAcrossRestart` | Only the successful account contributes a new sample and eligible headline. |
| G06, L08 | `testPausedAtRestartResumesWithOneAutomaticRefresh` | No calls while paused and one on resume. |
| G08, G10 | `testPinnedHeadlineFollowsAccountThroughReorderAndRestart` | The selected account, percentage and order persist. |
| A02, L06 | `testAbsoluteRescanOfTildeProfilePollsEachDistinctFolderOnce` | Alternate spellings of the same path do not duplicate polling. |
| D06, P03 | `testAntigravityResetCrossingSixHoursNeverInventsPaceOrChangesWarning` | Reset alone cannot create a duration, target or warning change at six hours. |

## XCTest case index

IDs follow the frozen debug run. Use `swift test --filter SuiteName.testMethod` for a single assertion group. The other configurations may report cases in a different order.

| Case | XCTest suite | Test method |
|---|---|---|
| X01 | [AccountSetupConnectionTests](../Tests/ShadowTrackerTests/AccountSetupTests.swift) | `testCancelledWhileStoringRemovesOnlyPendingSecret` |
| X02 | [AccountSetupConnectionTests](../Tests/ShadowTrackerTests/AccountSetupTests.swift) | `testClaudeRejectsCredentialsBeforeVerificationOrStorage` |
| X03 | [AccountSetupConnectionTests](../Tests/ShadowTrackerTests/AccountSetupTests.swift) | `testDeletedAccountIsNotRecreatedWhenSignInFinishes` |
| X04 | [AccountSetupConnectionTests](../Tests/ShadowTrackerTests/AccountSetupTests.swift) | `testDeniedKeychainWriteLeavesDraftUnsaved` |
| X05 | [AccountSetupConnectionTests](../Tests/ShadowTrackerTests/AccountSetupTests.swift) | `testManualReplacementRollsBackOnDiskFailure` |
| X06 | [AccountSetupConnectionTests](../Tests/ShadowTrackerTests/AccountSetupTests.swift) | `testSuccessfulBrowserSignInVerifiesOnceAndSavesNoSecretToDisk` |
| X07 | [AccountSetupConnectionTests](../Tests/ShadowTrackerTests/AccountSetupTests.swift) | `testUnverifiedAndEmptyBrowserDraftsNeverWriteSecrets` |
| X08 | [AccountSetupTests](../Tests/ShadowTrackerTests/AccountSetupTests.swift) | `testCannotConnectSameDefaultFolderTwiceUnderDifferentNames` |
| X09 | [AccountSetupTests](../Tests/ShadowTrackerTests/AccountSetupTests.swift) | `testClaudeHelperCommandMatchesSelectedFolderAndQuotesPaths` |
| X10 | [AccountSetupTests](../Tests/ShadowTrackerTests/AccountSetupTests.swift) | `testClaudeReplacesLegacySourcesWithStatusLineOptionsOnly` |
| X11 | [AccountSetupTests](../Tests/ShadowTrackerTests/AccountSetupTests.swift) | `testEditingPreservesSavedConnectionAndMetadata` |
| X12 | [AccountSetupTests](../Tests/ShadowTrackerTests/AccountSetupTests.swift) | `testFirstAccountAndProviderChanges` |
| X13 | [AccountSetupTests](../Tests/ShadowTrackerTests/AccountSetupTests.swift) | `testOnlyUsableConnectionOptionsPerProvider` |
| X14 | [CallbackTests](../Tests/ShadowTrackerTests/CallbackTests.swift) | `testDenialDoesNotEchoProviderText` |
| X15 | [CallbackTests](../Tests/ShadowTrackerTests/CallbackTests.swift) | `testTimeoutAndExplicitCancellation` |
| X16 | [CallbackTests](../Tests/ShadowTrackerTests/CallbackTests.swift) | `testUnrelatedTabDoesNotEndSignInAndEarlyCallbackIsRetained` |
| X17 | [DashboardTests](../Tests/ShadowTrackerTests/DashboardTests.swift) | `testDiscoveryIgnoresMetadataAndClaudeCredentialsAndKeepsSiblingOrganizations` |
| X18 | [DashboardTests](../Tests/ShadowTrackerTests/DashboardTests.swift) | `testEmptyAndUnavailableScansAreDistinct` |
| X19 | [DashboardTests](../Tests/ShadowTrackerTests/DashboardTests.swift) | `testExpiredWindowNeverWinsOrSuggestsFreshData` |
| X20 | [DashboardTests](../Tests/ShadowTrackerTests/DashboardTests.swift) | `testFillAndTickFollowBothUnitsAtBoundaries` |
| X21 | [DashboardTests](../Tests/ShadowTrackerTests/DashboardTests.swift) | `testPrivacyHidesIdentityEvenFromSearchAndUrgencyIgnoresStaleAccounts` |
| X22 | [DashboardTests](../Tests/ShadowTrackerTests/DashboardTests.swift) | `testRedactsLegacyCacheBeforeDisplayAndPersistsExpiryForPausedProfiles` |
| X23 | [DashboardTests](../Tests/ShadowTrackerTests/DashboardTests.swift) | `testTrendBreaksAtMissingIntervalsAndKeepsTheMaximumAcrossWindows` |
| X24 | [DashboardTests](../Tests/ShadowTrackerTests/DashboardTests.swift) | `testTrendPositionsUseElapsedTimeRatherThanIndex` |
| X25 | [DashboardTests](../Tests/ShadowTrackerTests/DashboardTests.swift) | `testTwelveAccountBatchWritesHistoryOnceAndPausedBatchNeverWrites` |
| X26 | [DashboardTests](../Tests/ShadowTrackerTests/DashboardTests.swift) | `testV13SettingsSurviveNewDisplayPreferenceAndExtremeInterval` |
| X27 | [EngineCleanupTests](../Tests/ShadowTrackerTests/EngineCleanupTests.swift) | `testExternalKeychainIsNeverDeletedAndCrossProviderReferencesFailClosed` |
| X28 | [EngineCleanupTests](../Tests/ShadowTrackerTests/EngineCleanupTests.swift) | `testFailedCredentialDeletionIsDurableRetryableAndIdempotent` |
| X29 | [EngineCleanupTests](../Tests/ShadowTrackerTests/EngineCleanupTests.swift) | `testInterruptionPrunesOnlyDeletedAccountAndUnreadableFilesRetryIndependently` |
| X30 | [EngineCleanupTests](../Tests/ShadowTrackerTests/EngineCleanupTests.swift) | `testMissingOrUnreadableAccountsBlockCleanupAndRestoredReferenceIsProtected` |
| X31 | [EngineCleanupTests](../Tests/ShadowTrackerTests/EngineCleanupTests.swift) | `testPauseAndStopRejectLateReadingsAcrossRestart` |
| X32 | [EngineCleanupTests](../Tests/ShadowTrackerTests/EngineCleanupTests.swift) | `testReplacedKeyRetriedAfterRestartWithoutRemovingNewKey` |
| X33 | [EngineCleanupTests](../Tests/ShadowTrackerTests/EngineCleanupTests.swift) | `testStaleEditorCannotDropANewSharedCredentialReference` |
| X34 | [EngineCleanupTests](../Tests/ShadowTrackerTests/EngineCleanupTests.swift) | `testUnreadableJournalPreventsDurableRemoval` |
| X35 | [EngineTests](../Tests/ShadowTrackerTests/EngineTests.swift) | `testBadSettingsAndCacheWriteFailuresAreVisible` |
| X36 | [EngineTests](../Tests/ShadowTrackerTests/EngineTests.swift) | `testChangedCLIEmailNeverReplacesAnExistingAccountHistory` |
| X37 | [EngineTests](../Tests/ShadowTrackerTests/EngineTests.swift) | `testCorruptAccountFileNeverOverwrittenAndNoSecretRemovedOnFailure` |
| X38 | [EngineTests](../Tests/ShadowTrackerTests/EngineTests.swift) | `testDeletionCancelsLateProbeWithoutRestoringAccountOrReadings` |
| X39 | [EngineTests](../Tests/ShadowTrackerTests/EngineTests.swift) | `testDemoIsReadOnlyAndDoesNotPollOrReplaceLiveState` |
| X40 | [EngineTests](../Tests/ShadowTrackerTests/EngineTests.swift) | `testDuplicateCacheEntriesAndOrphanReadingsOnRelaunch` |
| X41 | [EngineTests](../Tests/ShadowTrackerTests/EngineTests.swift) | `testFirstRunAndDraftLeaveNoAccountOrCache` |
| X42 | [EngineTests](../Tests/ShadowTrackerTests/EngineTests.swift) | `testImportAddsOnlyNewSourcesAndRespectsPausedProfiles` |
| X43 | [EngineTests](../Tests/ShadowTrackerTests/EngineTests.swift) | `testLegacyAutoPreviewAfterRemovingFinalPinDoesNotRestoreOldData` |
| X44 | [EngineTests](../Tests/ShadowTrackerTests/EngineTests.swift) | `testLocalDataAndErrorsNeverVerifyAndOnlyTransientErrorsRetainReadings` |
| X45 | [EngineTests](../Tests/ShadowTrackerTests/EngineTests.swift) | `testOpeningAfterFailedRefreshDoesNotHammerProvider` |
| X46 | [EngineTests](../Tests/ShadowTrackerTests/EngineTests.swift) | `testOverlappingRefreshesShareOneRequestAndBatchHistoryWrites` |
| X47 | [EngineTests](../Tests/ShadowTrackerTests/EngineTests.swift) | `testPinIsUniqueAndNeverShowsAnotherAccountsReadingWhileUnavailable` |
| X48 | [EngineTests](../Tests/ShadowTrackerTests/EngineTests.swift) | `testPreviewDuringRefreshDiscardsLateLiveResult` |
| X49 | [EngineTests](../Tests/ShadowTrackerTests/EngineTests.swift) | `testReplacementRejectsLateResponseForSameID` |
| X50 | [EngineTests](../Tests/ShadowTrackerTests/EngineTests.swift) | `testSharedSecretRemovedOnlyAfterLastReferenceAndFailuresReported` |
| X51 | [EngineTests](../Tests/ShadowTrackerTests/EngineTests.swift) | `testSteadyReadingsSpanFortyEightHoursWithoutMinuteByMinuteWrites` |
| X52 | [EngineTests](../Tests/ShadowTrackerTests/EngineTests.swift) | `testVerifyChangedDraftDoesNotOverwriteSavedAccountOrTriggerSecondFetchOnSave` |
| X53 | [MultiAccountStoreTests](../Tests/ShadowTrackerTests/MultiAccountStoreTests.swift) | `testAccountVerificationUpdatesProfileAndReturnsVerifiedResult` |
| X54 | [MultiAccountStoreTests](../Tests/ShadowTrackerTests/MultiAccountStoreTests.swift) | `testDiscoveryFindsSiblingProfilesAndMultiAccountAntigravityWithoutDuplicates` |
| X55 | [MultiAccountStoreTests](../Tests/ShadowTrackerTests/MultiAccountStoreTests.swift) | `testMultipleCodexAccountsPersistSeparately` |
| X56 | [OAuthTests](../Tests/ShadowTrackerTests/OAuthTests.swift) | `testLoopbackCallbackServerCapturesAuthorizationCode` |
| X57 | [OAuthTests](../Tests/ShadowTrackerTests/OAuthTests.swift) | `testMuseKeyHTTPResponseParsing` |
| X58 | [OAuthTests](../Tests/ShadowTrackerTests/OAuthTests.swift) | `testPKCEGeneratesValidS256Challenge` |
| X59 | [PaceCalculatorTests](../Tests/ShadowTrackerTests/PaceCalculatorTests.swift) | `testCountdownFormatting` |
| X60 | [PaceCalculatorTests](../Tests/ShadowTrackerTests/PaceCalculatorTests.swift) | `testEvenPaceHealthyWarningCritical` |
| X61 | [ProviderParsingTests](../Tests/ShadowTrackerTests/ProviderParsingTests.swift) | `testAntigravitySharedPoolsParsing` |
| X62 | [ProviderParsingTests](../Tests/ShadowTrackerTests/ProviderParsingTests.swift) | `testClaudeOAuthUsageParsing` |
| X63 | [ProviderParsingTests](../Tests/ShadowTrackerTests/ProviderParsingTests.swift) | `testCodexWhamUsageParsing` |
| X64 | [ProviderParsingTests](../Tests/ShadowTrackerTests/ProviderParsingTests.swift) | `testGrokBillingParsing` |
| X65 | [ProviderParsingTests](../Tests/ShadowTrackerTests/ProviderParsingTests.swift) | `testMuseCLISchemaV1Parsing` |
| X66 | [ProviderSafetyDeviceTests](../Tests/ShadowTrackerTests/ProviderSafetyDeviceTests.swift) | `testCancellationDuringDeviceWaitPreventsNextPoll` |
| X67 | [ProviderSafetyDeviceTests](../Tests/ShadowTrackerTests/ProviderSafetyDeviceTests.swift) | `testCumulativeDeviceSlowDownAndExpiry` |
| X68 | [ProviderSafetyGrokTests](../Tests/ShadowTrackerTests/ProviderSafetyGrokTests.swift) | `testResetsWaitForSuccessfulBillingAndNeverFollowRejectedOrCancelledPolls` |
| X69 | [ProviderSafetyStatusLineTests](../Tests/ShadowTrackerTests/ProviderSafetyStatusLineTests.swift) | `testClaudeIgnoresMalformedOrMissingWindows` |
| X70 | [ProviderSafetyStatusLineTests](../Tests/ShadowTrackerTests/ProviderSafetyStatusLineTests.swift) | `testClaudeRejectsBrowserAndAllLegacyCredentialSources` |
| X71 | [ProviderSafetyStatusLineTests](../Tests/ShadowTrackerTests/ProviderSafetyStatusLineTests.swift) | `testHelperPersistsOnlyQuotaFieldsAndPreservesExistingFormatterOutput` |
| X72 | [ProviderSafetyStatusLineTests](../Tests/ShadowTrackerTests/ProviderSafetyStatusLineTests.swift) | `testStatusLinePreservesObservationTimeAcrossPollsAndExpires` |
| X73 | [ProviderSafetyTests](../Tests/ShadowTrackerTests/ProviderSafetyTests.swift) | `testAntigravityAutoDetectRechecksTheSameKeychainIdentity` |
| X74 | [ProviderSafetyTests](../Tests/ShadowTrackerTests/ProviderSafetyTests.swift) | `testChangedEmailDoesNotMixTwoUsersQuota` |
| X75 | [ProviderSafetyTests](../Tests/ShadowTrackerTests/ProviderSafetyTests.swift) | `testCLIRespectsExplicitPathDrainsBothPipesAndCancels` |
| X76 | [ProviderSafetyTests](../Tests/ShadowTrackerTests/ProviderSafetyTests.swift) | `testCockpitRequiresExactUnambiguousIdentity` |
| X77 | [ProviderSafetyTests](../Tests/ShadowTrackerTests/ProviderSafetyTests.swift) | `testDraftManualTokensReachSupportedParsersWithoutKeychainOrCLI` |
| X78 | [ProviderSafetyTests](../Tests/ShadowTrackerTests/ProviderSafetyTests.swift) | `testDraftScopeIsBoundToProfileProviderAndCredentialType` |
| X79 | [ProviderSafetyTests](../Tests/ShadowTrackerTests/ProviderSafetyTests.swift) | `testGrokUsesOnlySelectedIssuerOrUniqueEmail` |
| X80 | [ProviderSafetyTests](../Tests/ShadowTrackerTests/ProviderSafetyTests.swift) | `testHTTPFailuresDoNotPresentGuessedQuotaOrPromptOnRateLimit` |
| X81 | [ProviderSafetyTests](../Tests/ShadowTrackerTests/ProviderSafetyTests.swift) | `testInactiveMuseCannotDisplayAnOldQuota` |
| X82 | [ProviderSafetyTests](../Tests/ShadowTrackerTests/ProviderSafetyTests.swift) | `testLegacyClaudeAndGrokCookiesAreRejected` |
| X83 | [ProviderSafetyTests](../Tests/ShadowTrackerTests/ProviderSafetyTests.swift) | `testLegacyCredentialFilesRequireSelectedIdentity` |
| X84 | [ProviderSafetyTests](../Tests/ShadowTrackerTests/ProviderSafetyTests.swift) | `testMissingOrUnexpectedQuotaJSONCannotVerifyAnAccount` |
| X85 | [ProviderSafetyTests](../Tests/ShadowTrackerTests/ProviderSafetyTests.swift) | `testResetTimeAloneCannotTellUsDuration` |
| X86 | [ProviderSafetyTests](../Tests/ShadowTrackerTests/ProviderSafetyTests.swift) | `testSessionErrorsNeverEchoCredentialsOrOpenExternalApps` |

## Round 3 test supplement

Additional cases at 544ba1d. Each is present in all four final logs. ST-45 and ST-46 cover restored histories and identity. ST-47, ST-48, ST-50 and ST-51 cover provider boundaries. ST-49 used the Windows harness, ST-52 used relative destination packaging and ST-53 requires disclosure inspection with trends disabled.

| Case | Suite | Test |
|---|---|---|
| X87 | BoardWorkflowTests | `testAbsoluteRescanOfTildeProfilePollsEachDistinctFolderOnce` |
| X88 | BoardWorkflowTests | `testAntigravityResetCrossingSixHoursNeverInventsPaceOrChangesWarning` |
| X89 | BoardWorkflowTests | `testFailedBatchKeepsReadingAgesAndCheckTimeAcrossRestart` |
| X90 | BoardWorkflowTests | `testMixedBatchKeepsReadingAgesAndCheckTimeAcrossRestart` |
| X91 | BoardWorkflowTests | `testPausedAtRestartResumesWithOneAutomaticRefresh` |
| X92 | BoardWorkflowTests | `testPinnedHeadlineFollowsAccountThroughReorderAndRestart` |
| X93 | CLIShutdownTests | `testCooperativeCommandGetsTerminationBeforeEscalation` |
| X94 | CLIShutdownTests | `testExitedParentDoesNotWaitForOrTerminateDescendantHoldingPipe` |
| X95 | CLIShutdownTests | `testIgnoringTerminationCannotWriteAfterCancellation` |
| X96 | CLIShutdownTests | `testIgnoringTerminationCannotWriteAfterTimeout` |
| X97 | CLIShutdownTests | `testRepeatedFailuresClosePipesAndPreserveArgumentBoundaries` |
| X98 | CredentialPersistenceTests | `testCancellationDuringExchangeOrStorageReadPreventsCommit` |
| X99 | CredentialPersistenceTests | `testDeniedOrMissingUpdateDuringRenewalNeverAddsOrActivates` |
| X100 | CredentialPersistenceTests | `testRemovalOrReplacementBeforeLateReplyPreventsAnyWrite` |
| X101 | CredentialPersistenceTests | `testRenewalReturnsOnlyTheCommittedRotation` |
| X102 | CredentialPersistenceTests | `testSaveAddsOnlyOnMissingItemAndPropagatesRejection` |
| X103 | CredentialPersistenceTests | `testTransportFailureDoesNotCommitANewCredential` |
| X104 | OAuthTests | `testProofPreparationFailureStopsBeforeSignInStarts` |
| X105 | ProbeOverlapTests | `testCompletedBatchReachesDiskWhileNewerRefreshIsStillHeld` |
| X106 | ProbeOverlapTests | `testRapidResumeWaitsForCancelledProbeToActuallyExit` |
| X107 | ProbeOverlapTests | `testReconnectSerializesDraftWithSavedAccountWithoutSharingCredentials` |
| X108 | QuotaValidationTests | `testAntigravityBoundsFractionsBeforeChoosingTheMinimumForEachPool` |
| X109 | QuotaValidationTests | `testAntigravityIDOnlyArrayRemainsBoundAfterRestartAndAccountReplacement` |
| X110 | QuotaValidationTests | `testClaudeBothFormatsRejectImpossibleUsage` |
| X111 | QuotaValidationTests | `testCodexValidatesPrimarySecondaryAndAdditionalBeforeClamping` |
| X112 | QuotaValidationTests | `testGrokAndMuseRejectMalformedPercentEvenWithFallbackCounts` |
| X113 | QuotaValidationTests | `testGrokAndMuseValidateCountsBeforeComputingPercentageOrCredits` |
| X114 | QuotaValidationTests | `testInvalidProviderWindowsNeverVerifyDrafts` |
| X115 | QuotaValidationTests | `testOnlyNonnegativeBalancesAndExplicitUnlimitedFlagsCanVerifyCredits` |
| X116 | ReadingRecoveryTests | `testFailedFirstCheckCannotReattachMismatchedHistoryOnNextLaunch` |
| X117 | ReadingRecoveryTests | `testMalformedSamplePreservesOriginalBytesAndRecoversPausedSeries` |
| X118 | ReadingRecoveryTests | `testMalformedThirdSeriesDoesNotOverwriteValidHistoryDuringPoll` |
| X119 | ReadingRecoveryTests | `testRestoredCacheRetainsPausedAccountThroughCleanupPollAndTwoReopens` |
| X120 | ReadingRecoveryTests | `testRestoredHistoryRetainsPausedAccountThroughCleanupPollAndTwoReopens` |
| X121 | ReadingRecoveryTests | `testRestoringUnreadableHistoryAfterFailedFirstCheckDoesNotReattachAnotherIdentity` |
| X122 | ReadingRecoveryTests | `testSameUUIDRestoredWithMismatchedEmailNeverShowsWrongHeadlineOrHistory` |
| X123 | ReviewBoundaryTests | `testDuplicateLabelsRemainDistinctInFiltersAndPrivateMode` |
| X124 | ReviewBoundaryTests | `testExpiredWindowPlusModeNoteCannotVerify` |
| X125 | ReviewBoundaryTests | `testInvalidIntervalsFallBackToVisibleDefaultWithoutChangingOtherChoices` |
| X126 | ReviewBoundaryTests | `testPunctuationOnlySuffixAndMuseFolderAlias` |
| X127 | ReviewBoundaryTests | `testSeverityAndMissingSamplingBucket` |
| X128 | ReviewBoundaryTests | `testTiedConflictingReadingsDoNotDependOnFileOrder` |
| X129 | ReviewBoundaryTests | `testUnboundAndReassignedCredentialsAreRejectedBeforeLookup` |
| X130 | StagedCleanupTests | `testCancelledFirstSaveWithDeniedRollbackRemainsVisibleAndRetriesAfterRestart` |
| X131 | StagedCleanupTests | `testConcurrentReferenceProtectsCancelledKey` |
| X132 | StagedCleanupTests | `testFasterSaveAndRetryDoNotConsumePendingWrite` |
| X133 | StagedCleanupTests | `testStoreDamagedDuringReplacementDefersRollbackUntilProtectedAccountIsRestored` |
| X134 | StagedCleanupTests | `testUnreadableJournalStopsBeforeCredentialWrite` |


## Round 4 test supplement

The full qualification at 2ced119 retains all earlier case IDs. The [regression report](16-REGRESSION-REPORT.md) tracks the four configurations. The additional 21 cases cover the two upgrade regressions, paused and deleted reconnects, clock skew, incomplete scan results, duplicate sources, provider deferral, expired billing and ID-only cache recovery.

| Case | Suite | Test |
|---|---|---|
| X135 | DiscoveryRecoveryTests | `testAbsentCockpitIsEmptyButMalformedOrDeniedCockpitNeedsRecovery` |
| X136 | DiscoveryRecoveryTests | `testMixedScanKeepsReadableSelectionAndClearsWarningOnRetry` |
| X137 | DiscoveryRecoveryTests | `testMuseExplicitDefaultBinaryAndHomeAliasesRespectDistinctSiblings` |
| X138 | DiscoveryRecoveryTests | `testRestoredMuseAliasesArePreservedWithOneProbePerHomeOnBothOpens` |
| X139 | ProbeOverlapTests | `testRemovingOrPausingQueuedReconnectPreventsDispatch` |
| X140 | ProbeOverlapTests | `testStartupMenuAndImportPersistWithoutWaitingForAnUnrelatedLaterRefresh` |
| X141 | ProviderRetryTests | `testCockpitExplicitIDRetainsEmailAndSelectorAcrossCacheRoundTrip` |
| X142 | ProviderRetryTests | `testDraftRetryIsIsolatedAndDoesNotBlockSiblingPolls` |
| X143 | ProviderRetryTests | `testGrokResetRateLimitKeepsAcceptedBillingAndDefersNextCheck` |
| X144 | ProviderRetryTests | `testMuseLegacyFileNeverInvokesImplicitCLIAndValidHomesStillLaunch` |
| X145 | ProviderRetryTests | `testMuseOfflineUnknownDeniedLaunchAndTimeoutHaveDistinctSafeAdvice` |
| X146 | ProviderRetryTests | `testRateLimitKeepsLastReadingAndBlocksAllRefreshesThroughReopenUntilExpiry` |
| X147 | ProviderRetryTests | `testRestoringIDOnlyCockpitCacheRejectsOtherSelectorInBothFormatsAndHeadlineModes` |
| X148 | ProviderRetryTests | `testRetryAfterHandlesSecondsHTTPDateFallbackAndOtherStatus` |
| X149 | ReadingRecoveryTests | `testLegacyPausedHistorySurvivesSiblingAndReopensUntilMatchingReconnect` |
| X150 | ReadingRecoveryTests | `testRecoveryClearsOnlyResolvedFileAdvice` |
| X151 | ReadingRecoveryTests | `testUnboundHistoryOnlyNeverAppearsAndExpiresOrIsRemoved` |
| X152 | ReadingRecoveryTests | `testUnreadableThenConflictingCacheKeepsOnlyVerifiedWorkAfterTwoRestarts` |
| X153 | ReviewBoundaryTests | `testGeneratedTitleCannotCollideWithLiteralLabelOrSuffix` |
| X154 | ReviewBoundaryTests | `testGrokCapExpiresIndependentlyOfTheWeeklyPool` |
| X155 | ReviewBoundaryTests | `testPrivacyHidesNoteOnlyCreditsAndFutureTimesNeverSayJustNow` |


## Round 5 test supplement

The release, debug and sanitizer logs share these 17 additions. File denial tests modify permissions only in disposable fixtures. The [hosted discovery](Evidence/finish/discovery.log) and [deadline](Evidence/finish/retry.log) checks use synthetic scans and button callbacks. The [packaging interleavings](Evidence/PackagingRace/README.md) use real files and simulated signing.

| Case | Suite | Test |
|---|---|---|
| X156 | DiscoveryRecoveryTests | `testDeniedMuseFolderCannotReappearAsAutomaticCLIProfile` |
| X157 | DiscoveryRecoveryTests | `testDeniedProfileFolderBesideTrackedCockpitKeepsSelectionOnRepair` |
| X158 | DiscoveryRecoveryTests | `testMissingProfileFilesAreQuietAndDeniedFilesReportAllAffectedProviders` |
| X159 | ProviderResetTests | `testCodexAbsoluteAndRelativeResetsIncludeAdditionalLimits` |
| X160 | ProviderResetTests | `testExpiredGrokFallbackBlocksVerificationHeadlineAndHistory` |
| X161 | ProviderResetTests | `testGrokDoesNotLoseExpiredMonthlyOrWeeklyResetBehindInvalidFirstField` |
| X162 | ProviderResetTests | `testGrokDropsOnlyMalformedWindowAndAllowsOmittedDates` |
| X163 | ProviderResetTests | `testISOOnlyReadersDropMalformedWindowsBeforePooling` |
| X164 | ProviderResetTests | `testMuseCLIAndHTTPValidateAllAliasesAndKeepAnUndatedSibling` |
| X165 | ProviderRetryTests | `testRefreshAfterRateLimitedEditPreservesSavedQuota` |
| X166 | ProviderRetryTests | `testRefreshQueuedDuringRateLimitedEditPreservesSavedQuota` |
| X167 | ProviderRetryTests | `testServiceUnavailableDefersRefreshOnlyWithExplicitRetryAfter` |
| X168 | ReadingRecoveryTests | `testCleanupNamesOnlyFilesStillUnreadableInEitherRepairOrder` |
| X169 | ReadingRecoveryTests | `testCockpitRecoveryRequiresExactOrganizationEvenWithSharedEmail` |
| X170 | ReadingRecoveryTests | `testFileBasedMuseCannotDisplayCachedUsageOrPollAnUnselectedHome` |
| X171 | ReadingRecoveryTests | `testImportedFolderBindsReportedEmailBeforeConflictingCacheReturns` |
| X172 | ReadingRecoveryTests | `testReconnectRejectsConflictingTaggedSamplesBeforeDisplayAndOnDisk` |


## Round 6 test supplement

Revision efd775d adds ten cases. The [two ownership tests against 9332820](Evidence/r6/owner-before.log) failed nine assertions. A separate [interrupted build](Evidence/r6/interrupted.log) supplied no test result. The full suite includes coverage of an interrupted identity write, accounting for usage with only credits, both repair orders in Preview, conflict rejection, successive edits and false error notifications.

| Case | Suite | Test |
|---|---|---|
| X173 | AccountSetupConnectionTests | `testRenameAfterReorderPreservesNewOrderAndStillRejectsConflictingChanges` |
| X174 | ProviderRetryTests | `testRecheckingAServiceOutageDoesNotInventRateLimiting` |
| X175 | ProviderRetryTests | `testSecondDraftWaitKeepsFirstExpiredCardActionableUntilRealRefresh` |
| X176 | ReadingRecoveryTests | `testBalanceAndPercentageOwnershipSurviveDeniedSaveAndRepairAcrossShutdown` |
| X177 | ReadingRecoveryTests | `testCorruptIdentityFallbackDoesNotOverwriteOrExposeRestoredReadings` |
| X178 | ReadingRecoveryTests | `testEmailCaseChangeKeepsTaggedHistoryOnLegacyReconnectAndReload` |
| X179 | ReadingRecoveryTests | `testOwnerMatchingPreservesEmailCaseVariantsButRequiresExactOpaqueIDAndSelector` |
| X180 | ReadingRecoveryTests | `testPreviewCleanupReconcilesBothStoresIndependentlyEvenWhenEveryAccountIsPaused` |
| X181 | ReadingRecoveryTests | `testRecoveredOwnerDoesNotUndoAnIndependentRenameOrRetainFallbackAfterRemoval` |
| X182 | ReadingRecoveryTests | `testRepairWhileSiblingIsHeldDoesNotReportUnsavedBatchAsFailed` |

## Round 7 test supplement

4c8e2c8 adds six cases. [Two ownership tests](Evidence/r7/source-before.log) failed 84 assertions during the transition, with the earlier owner logic and the metadata guard in development. The [focused run](Evidence/r7/source-after.log) passed 29 cases after the correction. The [hosted wait matrix](Evidence/Retry/ax15/README.md) adds thirty observations around the stale threshold in both modes. These assertions are separate from XCTest.

| Case | Suite | Test |
|---|---|---|
| X183 | ProfileConflictTests | `testDeniedOwnerBindingKeepsPrivateFallbackAndAllowsPinAfterRepair` |
| X184 | ProfileConflictTests | `testLegacyMuseNormalizationAndOwnBindingPermitConsecutiveEdits` |
| X185 | ProfileConflictTests | `testPinAfterBindingCannotUndoIndependentRenameReorderOrSiblingIdentity` |
| X186 | ProfileConflictTests | `testStaleEditAndDeletionCannotReplaceIndependentlyRepairedEmail` |
| X187 | ReadingRecoveryTests | `testPendingOwnerNeverFollowsAReplacementFolderOrItsFailedPoll` |
| X188 | ReadingRecoveryTests | `testPendingOwnerSurvivesIntermediateLaunchWithoutAccounts` |

## Round 8 test supplement

306b2da adds ten cases. [Baseline conflict test](Evidence/r8/conflict-before.log) and [expanded conflict rerun](Evidence/r8/conflict-rerun.log) show failures on the earlier revision. [Earlier ownership check](Evidence/r8/source-before.log) records the three initial failures. A [development run](Evidence/r8/source-attempt.log) caught a new failure in a preexisting test. The corrected engine preserves a paused sibling’s unpaired history while keeping it hidden. [Focused rerun](Evidence/r8/focused.log) passed 52 tests. Additional hosted evidence covers the [single-row scroll area](Evidence/CreditLayout/README.md) and [missing Claude helper](Evidence/Helper/README.md).

| Case | Suite | Test |
|---|---|---|
| X189 | ProfileConflictTests | `testCorruptionAfterOpeningRejectsReplacementWithoutRewritingOtherFiles` |
| X190 | ProfileConflictTests | `testFailedCommitRestoresExactDiskBytesAndPrivateModeForBothReadingFiles` |
| X191 | ProfileConflictTests | `testRejectedReconnectPreservesThreeFilesAndNewerSiblingAcrossTwoRestarts` |
| X192 | ProfileConflictTests | `testStaleThirdFolderCannotOverwriteNewerQuotaUnderSameID` |
| X193 | ProfileConflictTests | `testSuccessfulReconnectKeepsNewerDiskReadingAndTrendForPausedSibling` |
| X194 | ProfileConflictTests | `testSuccessfulReconnectKeepsUnflushedSiblingWhileBatchIsInFlight` |
| X195 | ReadingRecoveryTests | `testCommittedReadingCannotFollowRestoredProfileToDifferentSource` |
| X196 | ReadingRecoveryTests | `testLegacyCockpitKeyCannotAuthorizeEmailFromAnotherFile` |
| X197 | ReadingRecoveryTests | `testLegacyPendingIdentityWithoutSourceCannotAuthorizeSharedEmail` |
| X198 | ReadingRecoveryTests | `testMissingSnapshotNeverVouchesForUntaggedSeriesAfterOfflinePoll` |

## Round 9 test supplement

7e5526a adds six tests. The [four stale writer reproductions](Evidence/r9/baseline-final.log) failed 41 assertions on 306b2da. The [two recovery reproductions](Evidence/r9/source-before.log) failed 162 assertions before the new cache checks. These are counts of assertions within six cases, separate from the count of defects. A trend absent from display must also be checked for correct presence, expiry or replacement on disk. Positive fixtures identify the checked local source. Untagged arrays and version 2 caches are explicit negative controls.

| Case | Suite | Test |
|---|---|---|
| X199 | ProfileConflictTests | `testExpiryDoesNotPruneFreshSiblingSavedByAnotherEngine` |
| X200 | ProfileConflictTests | `testHeldPollMergesConcurrentSiblingResultWithAndWithoutMetadataEdits` |
| X201 | ProfileConflictTests | `testPollStopAndExpiryCannotOverwriteReplacementEvenAfterRejectedEdit` |
| X202 | ProfileConflictTests | `testStopCannotFlushAnUnfinishedBatchAfterAnotherEngineReplacesSource` |
| X203 | ReadingRecoveryTests | `testMatchingSeriesSurvivesAbsentOrEmptyCacheAndOfflineRestart` |
| X204 | ReadingRecoveryTests | `testPreFingerprintFolderCacheCannotSupplyAnotherAccountsQuotaOrTrend` |

## Round 10 test supplement

0579243 adds six cases. The [history-only restore](Evidence/r10/history-before.log) failed 20 assertions. The [identity and delayed repair cases](Evidence/r10/identity-before.log) failed 32. The [delayed and same-second observations](Evidence/r10/stale-before.log) failed 112. The first successful local response can now bind the identifier reported by a provider. X205 checks that every type of unsuccessful first response leaves the profile unbound both in memory and after a disk read.

| Case | Suite | Test |
|---|---|---|
| X205 | EngineTests | `testUnverifiedFirstResponseNeverBindsAnAccountIdentifier` |
| X206 | ProfileConflictTests | `testDelayedExportAcrossSiblingReconnectUsesLatestCaptureThroughTwoRestarts` |
| X207 | ProfileConflictTests | `testSubsecondObservationsMergeByCaptureTimeAndPreferDiskOnTies` |
| X208 | ReadingRecoveryTests | `testAbsentOrEmptyRepairAfterSuccessRetainsIndependentlyVerifiedPrefix` |
| X209 | ReadingRecoveryTests | `testHistoryOnlyRestoreCannotBorrowCurrentCacheIdentity` |
| X210 | ReadingRecoveryTests | `testMissingCacheCannotMixSwitchedProfileOrObservedOwnerAtSamePath` |

## Round 11 test supplement

1f4a040 adds three cases. Start from a usable cache for the equal-timestamp case. The [isolated tie reproduction](Evidence/r11/tie-baseline.log) failed 12 assertions across both headline modes. The [first successful owner after migration](Evidence/r11/owner-baseline.log) failed 32 assertions. The [overlapping interval reproduction](Evidence/r11/series-before.log) failed 86 including all eight matching-owner combinations. The new test also excludes changed and unmarked histories and checks two subsequent launches before and after another successful reading.

| Case | Suite | Test |
|---|---|---|
| X211 | ProfileConflictTests | `testWholeSecondExportTieKeepsCommittedHeadlineAndTrendTogether` |
| X212 | ReadingRecoveryTests | `testFirstOwnerAfterUpgradeSurvivesMissingCacheAndReusedCockpitKey` |
| X213 | SeriesRecoveryTests | `testSameIntervalRepairPreservesOnlyTheOriginalSeriesEvidence` |

## Round 12 test supplement

c5bc2be adds five cases. The [old engine](Evidence/r12/series-baseline.log) failed 444 assertions across four methods. All five pass on the new engine. A [separate multi-window simulation](Evidence/r12/independent.log) on the second draft and an [expired card check](Evidence/r12/ax.log) on c5bc2be revealed a missed reset case outside the suite.

| Case | Suite | Test |
|---|---|---|
| X214 | SeriesRecoveryTests | `testCacheRepairRetainsLaterCapturesWithinAndAcrossIntervals` |
| X215 | SeriesRecoveryTests | `testDifferentOwnerIsNotBlockedByNewerWorkHistoryDuringCacheRepair` |
| X216 | SeriesRecoveryTests | `testRepeatedCacheOutagesPreserveMiddleOrdinaryInterval` |
| X217 | SeriesRecoveryTests | `testSelectorOnlyUpgradeNeverTransfersWorkHistoryToPersonal` |
| X218 | SeriesRecoveryTests | `testUnavailableSnapshotCannotAdmitConflictingOrOlderClaudeExport` |

## Round 13 test supplement

0f08842 adds three methods. Six [reset assertions](Evidence/r13/reset-before.log) failed on c5bc2be. Four restart assertions for Muse and one Claude text limit failed in the [initial message checks](Evidence/r13/messages-before.log). The independent test copy initially omitted the Claude helper. Its failed run is preserved in the V2 evidence. The [independent repetition](Evidence/r13/independent-verified.log) verified a 90-method subset on a separately built archive.

| Case | Suite | Test |
|---|---|---|
| X219 | SeriesRecoveryTests | `testInterruptedMuseCacheIsRetryableAndDoesNotImplyAnInactivePlan` |
| X220 | SeriesRecoveryTests | `testMissingClaudeExportPointsToHelperAndFolder` |
| X221 | SeriesRecoveryTests | `testWeeklyReadingSurvivesReopeningAnExportFirstReadAfterTheFastReset` |

## Version 2.0 additional customer scenarios

The 63 original survey entries keep their classifications. These 16 supplementary combinations expand that count by 25.4% to 79. All 16 passed with isolated synthetic data. Each row is a scenario, not a new XCTest method. Counts overlap with [run outputs](Evidence/r13/v2.log) and should not be added to assertion totals. The [reproduction guide](Evidence/V2/README.md) distinguishes deliberate termination from an unexpected crash.

| ID | Action and control | Expected and observed | Evidence |
|---|---|---|---|
| V01 | In both menu modes open a two-minute-old export after the higher limit resets | The live 24% used shows 76% left. The first history entry is 24%. | first-expired |
| V02 | Repeat V01 after removing the snapshot | The quota and sample survive two launches. | first-expired-without-cache |
| V03 | After first use simulate a matching high window resetting, keep the capture time | 76% remains available. The original chart observation stays 91%. | became-expired |
| V04 | Supply an unrelated expired high value with a different observed percentage | No headline. The verified 91% remains. | unrelated-expired |
| V05 | Expire both limits | No current allowance. No artificial replacement sample. | expired-all |
| V06 | Supply a conflicting earlier reading with live windows | No current value. The verified sample stays. | earlier-still-live |
| V07 | Replay an older matching high that has now reset | Do not use that replay to select another window. | earlier-expired-same |
| V08 | Change percentage and keep capture second | No replacement on an unverifiable tie. | tied-conflict |
| V09 | Supply a newer 11% observation | Both chart and 89% left reflect the new capture. | genuine-later |
| V10 | Repeat an identical active export | 9% left and the single 91% sample remain. | exact-same |
| V11 | Supply an identical percentage a second earlier | Withhold a stale headline even though the value agrees. | earlier-identical |
| V12 | Remove every valid limit from the next export | No current value. Last observation retained. | no-window |
| V13 | End the synthetic Muse browser process after history and before snapshot replacement | Exit 27 at the requested stage. Two readers offer retry. The repaired account shows 14% left. | web, web-control and web repair |
| V14 | Replay V13 with CLI-format Muse data | Same recovery, including privacy mode and light and dark renders. | cli, cli-control and cli repair |
| V15 | Use a confirmed inactive plan instead of interrupting the save | Both appearances still distinguish inactive from unavailable. | web-inactive |
| V16 | Open a fresh local Claude account with no export | Helper and folder guidance with Edit Connection, including in private mode. No exposed user label in private mode. | claude |

V01–12 each run with both headline modes and with the session and weekly windows exchanging roles. The observer checks five presentations per combination, 48 combinations and 240 observations in total. A separate synthetic replay fixture checks 16 reset paths and 12 ordering paths. V13–16 include 24 offscreen card checks. The [independent edge run](Evidence/r13/independent-edges.log) and [card run](Evidence/r13/independent-hosted.log) confirm those results in a separate build. The interrupted-save processes use an explicit exit in the history writer. Power loss and actual storage faults are still open.

## Round 14 test supplement

86c73a2 adds four methods. The [multi-window tie](Evidence/r14/window-before.log) failed 42 assertions on 0f08842. The [reactivation fixture](Evidence/r14/muse-before.log) failed eight across two ways of signing in. The [first binding](Evidence/r14/initial-bind-before.log) published an empty array before the first successful reading. [All 224](Evidence/r14/first-integration.log) passed before adopting the direct encoder. The [225-case integration](Evidence/r14/encoder-integration.log) includes all 96 property and zone combinations plus legacy shape checks.

| Case | Suite | Test |
|---|---|---|
| X222 | ReadingRecoveryTests | `testFirstEmailPublishesTheNewReadingWithoutClearingAbsentHistory` |
| X223 | SeriesRecoveryTests | `testReactivatedMuseDoesNotReopenAnEarlierInactivePlan` |
| X224 | SeriesRecoveryTests | `testSampleSerializationPreservesEveryOptionalFieldAndLegacyShape` |
| X225 | SeriesRecoveryTests | `testTiedExportRequiresTheSameValuesAcrossWindowsAfterAnInterruption` |

## Round 15 test supplement

At 8cf78de the [three red tests](Evidence/r15/replay-before.log) against the earlier engine failed 38 assertions. [First integration](Evidence/r15/replay-after.log) passed 227. [The expanded run](Evidence/r15/integration.log) passed 230. X223 now checks the plan name independently of activity. X224 covers 192 property combinations. The V2 clock test preserves the file while the deadline passes. A separate replay changes the deadline on purpose. The 52 combinations check the same five points each.

| Case | Suite | Test |
|---|---|---|
| X226 | SeriesRecoveryTests | `testChangedResetCannotReviveOrExpireAWindowOnReplay` |
| X227 | SeriesRecoveryTests | `testUpgradePreservesBothLimitsAcrossAnInterruption` |
| X228 | SeriesRecoveryTests | `testUnpairedLegacyPointWaitsForANewerCapture` |
| X229 | SeriesRecoveryTests | `testFractionalResetRemainsExactAcrossCacheAndHistory` |
| X230 | SeriesRecoveryTests | `testOlderMuseConflictCannotKeepAnUnconfirmedTier` |
