# Data use

The game stores your board, move count, timer start, elapsed time, theme and speed run setting in local app or browser preferences. On upgrade it keeps the previous version’s checkpoint for recovery. These records are editable device data. The app has no account or cloud synchronization for saved boards.

You can reset a board from the game. Removing all local records requires clearing the app’s data or the site’s storage. This removes current progress and the retained checkpoint. Operating system backup settings may also affect local app data.

The Android Play build integrates Google Play Games. The SDK can authenticate your Play Games profile. When signed in, completing a new timed run can submit its elapsed milliseconds to the leaderboard for that board size. Restored runs are excluded. Play Games is absent from the open-source flavor.

Donations are disabled by default. When enabled on a supported build, the store handles checkout. Verification sends the product identifier, store, purchase identifier when available and the store’s signed transaction or purchase token to the configured verification service. See [the verification contract](purchases.md). The game does not request payment card details.

Sharing passes a text summary to the system share target or email handler. The copy fallback puts the summary on the clipboard when you select **Copy**. Project links open external sites. The web app loads its engine and game assets from the site hosting it.

Before distributing, review the actual hosting provider, Play Games settings, store SDK disclosures, verification service operator, retention and deletion procedures. Update the public privacy notice and applicable store declarations to match the deployed configuration.
