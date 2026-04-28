# Lessons Learned

The system in production today is the third or fourth design. The earlier versions failed in ways that taught me something general about macOS automation, and I think the failures are more useful to share than the final architecture. If you're building anything similar, the traps below are the ones I'd warn you about before they cost you a weekend.

Three stories: the launchd-vs-TCC trap, the keychain hypothesis I had to retract, and the npm bin-symlink bug that delayed installation.

---

## 1. The launchd-vs-TCC trap (real cause of two days of debugging)

### The setup

I started with a `launchd` plist watching `1 - unprocessed/` for filesystem changes:

```xml
<key>WatchPaths</key>
<array>
    <string>~/Documents/Obsidian Vault/1 - unprocessed</string>
</array>
<key>ProgramArguments</key>
<array>
    <string>/bin/bash</string>
    <string>~/.local/bin/process-screenpipe.sh</string>
</array>
<key>ThrottleInterval</key>
<integer>300</integer>
```

This is the textbook event-driven pattern: file appears, launchd fires the script, low latency. It should work.

### The symptom

Files were definitely landing in the inbox. The script was definitely being triggered (I could see it in launchd's logs). But `find "$UNPROCESSED" -type f` inside the script returned **zero results** — every single time.

When I ran the same script manually from an interactive shell, `find` returned all 11 files correctly.

### The wrong diagnosis I chased for two days

I assumed it was a race condition. Screenpipe's export script writes a file, launchd fires immediately, the file isn't fully flushed yet, `find` misses it. The fix would be to add a `sleep` before the `find`.

I bumped `sleep 5` → `sleep 15` → `sleep 30` → `sleep 90`. None of them changed anything. `find` still returned zero.

### The actual diagnosis

macOS TCC — Transparency, Consent, and Control — is the sandbox layer that controls which apps can read which user folders. It's the system behind the "X wants to access Documents" prompts.

When you grant Terminal Full Disk Access (FDA), Terminal can read `~/Documents/`. When Terminal launches a child process (your interactive bash), the child *inherits* the FDA grant. So manual runs work.

When **launchd** spawns a child process, the child does **not** inherit your interactive shell's TCC grants. Each launchd-spawned process gets evaluated against TCC independently, based on the *binary path*. Since the binary in my plist was `/bin/bash`, TCC evaluated `/bin/bash` against the FDA grant list — and `/bin/bash` is not on it.

You'd think the fix would be: just grant FDA to `/bin/bash`. **You can't.** `/bin/` is on the SIP-sealed read-only system snapshot in modern macOS. TCC won't register system binaries. There's no workaround through System Settings.

There are technically ways around this — code-signing your own bash wrapper, using a `.app` bundle with a Team ID, using a launchd LaunchDaemon (system-wide, not user-scope) with different rules. None are simple. None are appropriate for "a personal automation script."

### The fix

`cron` is grandfathered into FDA by Apple. Has been for a decade. It just works. I rewrote the trigger as a cron entry:

```cron
0,30 * * * * ~/Applications/screenpipe-export.sh && ~/Applications/screenpipe-cleanup.sh && ~/.local/bin/process-screenpipe.sh
```

Same script, same vault path, same `find`. Now it returns the 11 files correctly.

### The general lesson

If you're writing macOS automation and your script needs to read from `~/Documents/`, `~/Desktop/`, `~/Downloads/`, or any other TCC-protected folder:

- **`cron` works.** It has historical FDA.
- **Code-signed `.app` bundles work** if you go through the Developer ID and notarization steps.
- **`launchd`-spawned bash scripts do NOT work**, and the failure mode is silent — `find` returns empty, no error, no permission prompt, nothing.

This single fact would have saved me two days. I'm including it in this repo as the most useful thing I learned during the whole project.

(I keep the broken launchd plist in [`scripts/com.user.screenpipe-process.plist`](./scripts/com.user.screenpipe-process.plist) as a reference. Don't load it. It's there as a "here's what didn't work" artifact.)

---

## 2. The keychain hypothesis I had to retract

### Background

After the launchd→cron pivot, the system was running fine for about a day. Then I got curious: how does cron-spawned `claude` even authenticate? I'm logged into Claude Code in my interactive shell, but cron is a different process tree. Could it be silently failing?

### The hypothesis I formed (incorrectly)

"cron processes can't read macOS Keychain → `claude` CLI falls back to 'Not logged in' → I should inject `ANTHROPIC_API_KEY` as an environment variable in the cron entry to make sure auth works."

This *sounded* plausible. macOS Keychain *does* couple to GUI sessions in many other contexts — Safari, Mail, password managers all behave differently when invoked from a non-GUI process. Generalizing that to `claude` felt safe.

I started writing a fix: read the API key from `~/Desktop/API Key/anthropic-api-key.txt`, export it, prepend the cron entry with it.

### The verification (which falsified the hypothesis)

Before applying the fix, I asked Claude itself to verify the assumption. I spawned a verifier sub-agent to check exactly how `claude` CLI authenticates on macOS. The agent reported:

1. **`claude` CLI doesn't use Keychain on macOS at all.** OAuth tokens are stored in `~/.claude/.credentials.json` — a plain text file with mode `0600`.
2. **The supposed fix was never applied.** `process-screenpipe.sh` has been running since the launchd pivot, with no env-var injection, and the auth log shows 10/10 successful invocations.
3. **The `~/Desktop/API Key/anthropic-api-key.txt` reference in my hypothesis didn't even exist.** I had imagined the file path. The actual key file (which I do have, for SDK projects) is at `~/Desktop/API Key/anthropic-api-key.txt`, but the *CLI* doesn't use it. Billing flows through OAuth via the credentials file.
4. **cron has been working fine all along.** The hypothesis was solving a problem that didn't exist.

### The actual auth model

Claude Code on macOS:

- Stores OAuth tokens at `~/.claude/.credentials.json`, mode `0600`
- Cron processes run as your user, so they can read your `0600` files (same UID owns it)
- No Keychain is involved
- No environment variable injection is needed

The `ANTHROPIC_API_KEY` variable *does* matter — but only for `claude --bare` mode (raw API access without Claude Code's tool harness) and for the SDK. The plain `claude -p ...` path that cron uses reads `credentials.json` directly.

### The general lesson

This wasn't a bug fix; it was an anti-pattern. I formed a plausible hypothesis based on functional analogies with other tools (Safari, Mail, password managers), and I almost shipped a "fix" without verifying that the underlying problem existed.

The discipline I tightened after this:

- **Verify assumptions about how a tool works at the system level before writing fixes for behavior I haven't actually observed failing.**
- **Reasoning by analogy from other tools is a hint, not a proof.** Claude Code's auth model doesn't have to match Safari's, and it doesn't.
- **When the cited fix path doesn't even exist on disk, that's a strong signal the hypothesis is wrong.** I had imagined a file path. That should have been the moment I stopped, not a detail I papered over.

The retracted "fix" lives on in the wiki as a `learning` page documenting the anti-pattern. Keeping the wrong hypothesis visible (rather than deleting it) is part of how the system tracks what I've learned and what I've un-learned.

---

## 3. The npm 10.9.4 bin-symlink bug

### Symptom

First-run install of Screenpipe via `npx screenpipe@latest` fails with `sh: screenpipe: command not found`. The package downloads correctly, but `node_modules/.bin/screenpipe` — the symlink that `npx` looks up — isn't created.

### Cause

A regression in npm 10.9.4 (the version Apple ships with Node.js around that period) where `bin` field entries in package.json don't get materialized into `.bin/` for some packages on first install. It's intermittent and version-specific.

### Workaround

Don't use `npx`. Install globally:

```bash
npm install -g screenpipe
```

This creates the binary at `/opt/homebrew/bin/screenpipe` (Apple Silicon) or `/usr/local/bin/screenpipe` (Intel). Subsequent invocations use the working symlink.

### Why I document this

`npx` is the recommended install path in most Screenpipe documentation. If you follow the docs and hit this bug, you'll waste time debugging "is screenpipe actually installed? why isn't it on PATH? did npm not run?"

The answer is: it's installed, the package is on disk, but the symlink npm should have created didn't happen. Check `ls node_modules/screenpipe/.bin/` (it'll be empty) and `ls /opt/homebrew/lib/node_modules/screenpipe/` (it'll have the package). If the package is there but the symlink isn't, you've hit this bug.

### Decision: never `brew install`, never `npx` per launch, always `npm i -g`

The reason isn't really the bug — it's that the global install gives you:

- A stable PATH entry that survives Node.js version upgrades
- A single npm cache rather than per-`npx` cache thrash
- Explicit update control (`npm update -g screenpipe` when *I* decide, not on every launch)
- No surprise version mismatches between manual runs and cron-triggered runs

This is documented as a `decision` page in my wiki, not a `learning`, because the reasoning extends beyond the npm bug to general dependency-management hygiene for tools you depend on daily.

---

## Pattern across all three lessons

The common thread isn't technical — it's epistemic. Each lesson involved a moment where:

1. I had a plausible-seeming hypothesis (race condition; keychain; npx)
2. I started building a fix based on the hypothesis
3. The actual root cause was different from what I'd assumed
4. The fix would have either not worked (the launchd race), worked-but-for-wrong-reasons (the keychain "fix"), or required ongoing maintenance (npx-on-every-launch)

The discipline I'm trying to build: when the symptom is weird, **stop and verify what's actually happening at the system level**, even if the hypothesis sounds reasonable. Especially if the hypothesis sounds reasonable. The plausible-but-wrong path is the one that wastes the most time, because it's hard to abandon a fix you've already started building.

The wiki captures these as `learning` pages with retraction notes when applicable. Future-me reading them sees both the wrong hypothesis and what falsified it. That's the artifact I most want from this system.

---

## Files in this section

This page is the artifact. The retracted artifacts (the broken launchd plist, the unused env-var injection notes) live alongside their replacements in [`scripts/`](./scripts/) and the wiki, kept around so the failure mode stays visible.
