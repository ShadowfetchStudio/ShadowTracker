# ShadowTracker

A macOS menu bar app for comparing usage limits across work and personal accounts. Open the gauge to see which account is closest to its limit and when it resets. ShadowTracker is a work in progress. Live provider and browser authorization checks remain open.

## Installation and release status

[**1.3.0 build 4**](https://github.com/ShadowfetchStudio/ShadowTracker/releases/tag/v1.3.0) remains the latest stable release.

[**Download 1.4.0 Preview 1 (build 7)**](https://github.com/ShadowfetchStudio/ShadowTracker/releases/download/v1.4.0-preview.1/ShadowTracker-1.4.0-7.zip) for testing on Apple silicon. The app requires macOS 14 or later. See the [preview release](https://github.com/ShadowfetchStudio/ShadowTracker/releases/tag/v1.4.0-preview.1) for checksums, source and limitations. Live account migration, VoiceOver, minimum OS, clean-machine and endurance checks are still open.

1. Quit other copies. If upgrading, move the old app to a separate backup folder and privately back up the entire `~/Library/Application Support/ShadowTracker` folder. Read the [rollback instructions](#connection-options) first.
2. Download the app ZIP. To check it, run `shasum -a 256 ShadowTracker-1.4.0-7.zip` in the download folder and compare the result with the app entry in `SHA256SUMS` on the release page.
3. Unzip, move **ShadowTracker.app** to Applications and open it. Look for the gauge in the menu bar. Keep the app in one location if you use the Claude helper.

### Recover the preview on another Mac

The app ZIP runs without a checkout. For development, download the [source ZIP](https://github.com/ShadowfetchStudio/ShadowTracker/releases/download/v1.4.0-preview.1/ShadowTracker-1.4.0-7-source.zip) and follow [Build locally](#build-locally), or retrieve the full Git history and switch to the exact preview.

```bash
git clone https://github.com/ShadowfetchStudio/ShadowTracker.git
cd ShadowTracker
git switch --detach v1.4.0-preview.1
swift test -c release
bash Scripts/build-app.sh
```

The release contains the program and source. Account settings, usage history, credentials and signing keys stay private. Without a personal backup, add your accounts again and reconnect them after installation.

## Start without connecting anything

Open the gauge and choose **Explore with Sample Data**. Expand a card to inspect its usage trend. **Exit Preview** returns to your accounts. Preview suspends live checks. A fresh start leaves all providers disconnected.

To connect an account, choose **Add Account** (⌘N), give it a name such as “Work” or “Personal” and choose a connection. **Find Local Accounts** (⌥⌘L when offered) looks for existing profiles on this Mac. Select the ones you want and choose **Add Selected**. Scanning alone never enrolls them. A discovered profile still needs a successful usage check. If a scan is incomplete, check access to the indicated profile folder or file and choose **Scan Again** (⌘R). Selections are kept for matching sources returned by the scan. If the scan fails entirely, select the profiles again after retrying. If an older setup lists the same Muse profile twice, ShadowTracker pauses the duplicate. Choose a different folder before resuming it.

Choose a pin beside a card to follow just that account. A dash means there is no current quota for the selected account. **Settings** (⌘,) lets you change the menu style, switch between used and remaining percentages, set the refresh interval from 30 seconds to 15 minutes, and pause or reorder accounts. The default is one minute. The vertical mark on a bar represents even usage over a known reset period. The trend shows the highest percentage used across the account’s windows at each recorded time.

## Connection options

| Provider | How to connect |
| --- | --- |
| Codex | Try the default browser or choose a Codex profile containing auth.json. Separate work and personal folders keep their readings distinct. Local activity counts alone cannot establish a quota. |
| Grok | Choose browser sign-in or a Grok CLI folder containing auth.json. Reconnect old cookie-only profiles. Banked resets are read-only. |
| Muse | Use the browser, a local Muse profile or a trusted Muse command. The CLI option runs the selected executable with the arguments usage and --json. |
| Antigravity | Choose an existing local account or specify the exact account key and credentials file in Antigravity Cockpit. Model pools share one subscription. |
| Claude | Opt in to the local Claude Code status line export below. An older browser or token connection must be edited. |

After an upgrade, older local readings without a record of their source and ownership stay hidden. The first successful local check can save the reported account identifier when none was set or when Cockpit provided only a selector. If you sign in to Personal in the folder used for Work, sign back in to Work there. To track Personal too, choose **Add Account** and use a separate profile folder. Refresh each enabled account to check its current folder. A fresh reading replaces the old unverified trend. Paused accounts wait until you resume them. When a snapshot file is missing, a trend with a matching verified source can still be recovered.

If you are upgrading from 1.3, older browser and token entries cannot prove which provider owns them. Choose **Sign In Again** or **Continue in Browser** when offered, or enter a fresh token in **Edit**. For an older Muse file connection, select a Muse profile folder. Your saved name and previous connection stay in place until a replacement is verified. Older trends stay hidden and expire within 48 hours. Reconnecting can recover them when the saved profile, previous reading and verified sign-in all agree on the provider and email. Otherwise the new connection starts a fresh trend. For rollback, preserve the support folder before upgrading. Quit the app and restore that copy with the older build, which cannot read the newer snapshot format. If reconnection retired an older Keychain item, you may need to sign in again after rollback.

The editor also offers an access token for providers other than Claude. Only use credentials you are entitled to use with the provider. Browser sign-in depends on service approval and the connection is checked before saving. A subscription is managed with the provider. ShadowTracker has no billing controls.

### Claude Code status line

ShadowTracker reads the documented [usage fields](https://code.claude.com/docs/en/statusline#rate-limit-usage) without using Claude subscription credentials. See [Anthropic’s authentication rules](https://code.claude.com/docs/en/legal-and-compliance#authentication-and-credential-use).

1. Use the app bundle in a stable location and make sure Python 3 is available to Claude Code. In Add Account choose Claude and select the default profile or a separate folder.
2. Click **Copy Command**. Preserve your existing status line configuration before changing it. In Claude Code settings set statusLine.type to command and statusLine.command to the copied command. To forward input to a trusted existing formatter, append `-- /absolute/path/to/formatter` and its arguments. The formatter receives the entire original status line input.
3. Use Claude Code until a response supplies limits, then verify the account. The helper writes only a capture time, percentages and reset times to `shadowtracker-usage.json` in the chosen folder. Missing or old readings need fresh activity. Use a separate folder for each account. Update the command if the app moves.

## Troubleshooting and privacy

- Press ⌘R to refresh. A failed check can leave a dated reading. Retry after reconnecting to the network. Use **Sign In** for a browser session or **Edit Connection** for a local source or manual token. A successful request may still lack usable quota data. If the provider asks for a pause, wait until the displayed time. This can happen after an unsuccessful edit, even while your saved quota is still visible. Refreshing early will skip that account. A Grok monthly cap shows how much more you can spend before reaching that cap.
- Hide details with the eye in the menu before sharing your screen. Setup and Settings still show identifying information. This changes presentation only. Selected providers may receive requests. Discovery checks local folders and the presence of an Antigravity Keychain item. The app stores its own connection secrets in Keychain.
- The local folder `~/Library/Application Support/ShadowTracker` contains account metadata, settings, latest readings, up to 48 hours of trend samples, and any pending cleanup record. These files can contain names, paths and identifiers. Checked local connections include a source fingerprint in the snapshot and newest trend point. That point also records a fingerprint of the provider and account identifier. This keeps two folders separate even if a backup reuses an account ID. For Claude or readings with several limits, a recent trend point can also retain the window identifiers, percentages and reset times to check repeated readings. An older cache may record resets only to the second. A matching export can restore the exact time. Claude snapshots also preserve when the export was first checked so a later refresh cannot erase evidence of a reset. If an older trend has no matching snapshot, or saved readings already disagree, wait for a newer export. These details expire with the trend. If the snapshot cache becomes unreadable, a new trend point can temporarily include the provider, saved account identifier and selected Cockpit account key. If the app cannot save a verified identity during recovery, it keeps the account ID, provider and identifier, including any Cockpit selection and local connection fingerprint, in `pending_owners.json` until repair or removal. If a restore points the same row at a different folder, the old trend stays hidden until the new connection supplies a fresh reading. These local files can appear in backups. Do not include them, authentication files, codes or tokens in public reports.
- If a file is unreadable, quit all copies and check free space and permissions. For recovery, set the entire current support folder aside. Restore the entire ShadowTracker support folder from one backup without merging files, then open the matching version of the app. A restored profile may require sign-in again. Avoid running multiple copies at once.
- Use **Settings → Accounts → … → Remove Account** to confirm removal. If cleanup is interrupted, restore storage or Keychain access and choose **Retry Cleanup** in Settings. Removing a profile leaves external sign-ins, subscriptions and backups alone. To stop Claude exports, restore the prior status line configuration and remove only the helper’s usage file from the selected profile.
- Before uninstalling, disable launch at login, remove accounts, resolve any pending cleanup and quit. Removing the app alone leaves the support folder and Keychain items behind. Keep a backup if you plan to return. Remove the remaining ShadowTracker support folder only if you no longer need its contents.

## Build locally

Requires macOS 14 or later and the Swift 5.10 toolchain or later with macOS development tools. The package has no third-party Swift dependencies.

```bash
swift test
swift test -c release
./Scripts/build-app.sh
open dist/ShadowTracker.app
```

The script creates an ad hoc signed development build for the current architecture. It refuses to replace another bundle. For a repeat build set `SHADOWTRACKER_DIST` to a fresh destination. This build has no Developer ID or notarization.

## Preparing a signed build

Set `SHADOWTRACKER_SIGN_IDENTITY` to the Developer ID Application identity and `SHADOWTRACKER_DIST` to a fresh absolute output directory before running `./Scripts/build-app.sh`. The build uses a secure timestamp. Run `./Scripts/archive-app.sh "$SHADOWTRACKER_DIST/ShadowTracker.app" --candidate` for a local ZIP suitable for submission to Apple. This verifies the signature and compares extracted files. Keep the candidate private.

After successful notarization, staple the ticket to the original app. Run the archive command again without `--candidate`. It requires a valid staple and Gatekeeper assessment. Verify the printed SHA-256 against a fresh download and repeat the launch checks on a clean Mac. See the [release gates](Shadowfetch-Review/19-REMAINING-IMPROVEMENTS.md) before a stable release.

## Inspiration

Inspired by the open-source AI usage monitoring community:
- [robinebers/openusage](https://github.com/robinebers/openusage)
- [steipete/CodexBar](https://github.com/steipete/CodexBar)
- [fdtorres1/AgentMeter](https://github.com/fdtorres1/AgentMeter)
- [Suppressor72/subscription-monitor](https://github.com/Suppressor72/subscription-monitor)
- [janekbaraniewski/openusage](https://github.com/janekbaraniewski/openusage)

## License

MIT License — see [LICENSE](LICENSE).
