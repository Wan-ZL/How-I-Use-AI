# Privacy Posture

The defining design constraint of this whole system is that the vault contains a lot of personal context — financial details, addresses, health records, family conversations, work decisions — and yet I want to be able to back it up to iCloud, sync to Git, mirror to a NAS, share specific pages with collaborators, and not lose sleep over it.

The rule that makes that possible is one sentence: **identifier vs authenticator**.

---

## The core rule

> **Identifier** — says *who* or *which*. Username, handle, user ID, customer ID, workspace ID, account ID, email, phone, address, IP. → ✅ store
>
> **Authenticator** — proves *you are them* or *authorizes the action*. Password, API token, API key, access token, refresh token, OAuth secret, JWT, bearer token, session cookie, OTP/2FA code, recovery code, anything unlocked from a password manager. → ❌ redact

Said another way: the system stores everything that *describes* me and what I'm doing. It refuses to store anything that *grants access* to me or my accounts.

This rule is mechanical. It maps cleanly to a regex pass during ingest. There's no judgment call about "is this sensitive?" — the question is "is this a credential or a description?" If the latter, it goes in.

---

## Why this works for a personal vault

Personal context is *valuable knowledge*. The wiki is more useful when it knows my address (so it can answer routing questions), my employer (so it can frame work-related decisions), my bank (so it can check account-balance queries against the right institution). Stripping all of that would make the wiki a generic assistant rather than *my* assistant.

But credentials being in plaintext, anywhere, is a categorical failure. iCloud sync, Time Machine snapshots, Git history, an accidental screen share — any of those leak the vault somewhere. Identifiers leaking is annoying. Credentials leaking is a breach.

The split lets me sync freely.

---

## Edge cases — store partial form

Some values are *both* identifier and authenticator, or pair with another value to become one. For these, store only a partial / safe form:

| Value type | Store as | Reason |
|---|---|---|
| Bank account + routing number | Last-4 of account + bank name only | Together they can initiate ACH |
| Credit/debit card number, CVV | Last-4 only | Full number = transactability |
| SSN | Last-4 only | Full number = identity theft vector |
| Stripe `sk_live_*` / `sk_test_*` | Redacted entirely | Server keys |
| Stripe `pk_live_*` / `pk_test_*` | Reference the file path; don't paste body | Publishable but kept consistent |
| Paired access key + secret (AWS, Anthropic, etc.) | Redact entirely; reference file path | Don't store either half |
| Driver's license, passport, national ID number | Last-4 or document type + issuer only | Identity proof |

The "paired access key + secret" rule is worth highlighting. AWS access keys come in two parts: an access key ID (looks like `AKIAIOSFODNN7EXAMPLE`) and a secret access key. Storing the access key ID alone *seems* safe — it's not a credential by itself. But it leaks the account fingerprint, and if the matching secret is recoverable from a password manager export, the leak now matters. Treat the pair as one secret.

---

## Where credentials actually live

The wiki refers to credentials by *path*, never by content. My convention:

```
~/Desktop/API Key/
├── anthropic-api-key.txt
├── openai-api-key.txt
├── gemini-api-key.txt
├── aws-access-key.txt
├── stripe.txt
├── supabase.txt
├── plaid.txt
├── mapbox.txt
├── firecrawl.txt
└── gcp-oauth.keys.json
```

A wiki page that needs to reference one of these says: *"key body in `~/Desktop/API Key/anthropic-api-key.txt`"*. Never the actual key.

This works because:

1. The folder is on my local Desktop, not in the vault. Even if the entire vault syncs to iCloud, the keys don't.
2. Scripts that need credentials read them at runtime via `cat "$HOME/Desktop/API Key/<name>.txt"` — the credential is in process memory, never in a config file.
3. If I need to rotate a key, I update one file. Every wiki reference still resolves.

You don't have to use this exact convention. Anything that physically separates credential storage from the vault works: a password manager, an OS keychain, a separate encrypted disk image. The point is that the vault should never contain the credential itself.

---

## What Screenpipe redacts at the source

Before content even reaches the vault, Screenpipe's built-in redaction has already replaced these patterns in OCR/audio output:

- `[EMAIL]` — email addresses
- `[IP_ADDRESS]` — IP addresses (including private ranges)
- `[URL_WITH_CREDENTIALS]` — URLs with embedded passwords
- `[ENV_SECRET]` — likely environment variables
- `[IBAN]` — international bank account identifiers

So the ingest skill receives content that's already had a regex pass. The skill does a second pass for patterns Screenpipe missed, but the bulk of the work is done at capture time.

---

## What the ingest skill scrubs (second pass)

When the skill processes any source — screenpipe dump, conversation export, pasted text, anything — it looks for additional credential patterns and either redacts them or refuses to write them to raw:

- API keys with vendor-specific prefixes (`sk_*`, `pk_*`, `xoxb-*`, `ghp_*`, etc.)
- Bearer tokens in HTTP headers
- 2FA codes (6-digit numbers in unambiguous "your code is" context)
- Password manager unlock content (anything that looks like it came from a 1Password / Bitwarden export)
- Session cookies in copy-pasted browser data

For each one redacted, the change-summary records: `Raw had a 1Password vault token → redacted, not ingested`. So I can audit later.

---

## What stays in (intentionally)

These are *identifiers* and *personal context*, and they go in the vault normally:

- Home address, work address, office floors
- Email addresses (mine and others')
- Phone numbers
- Bank names (without account/routing)
- Investment positions, account balances, budget details
- Health log entries, medication, doctor names, dates
- Family member names, schedules, conversations
- Employer name, salary, benefits, equity grants
- Apartment/lease details (term, rent, landlord contact)
- Vehicle info (make/model, license plate)
- Immigration status, case numbers, attorney contact
- Travel itineraries

This is the stuff that makes the vault *useful as a second brain*. Stripping it would leave you with a generic note-taking app.

---

## What the public-facing version of the system looks like

This repo contains the *system* — the scripts, the skill, the conventions. It does *not* contain my actual vault. That stays private to my devices.

If you build the same system, your vault will look different from mine. The privacy posture is what makes it safe to do so without worrying that copying the system means copying anyone else's data.

The skill itself, the cron scripts, the AppleScript launcher — all are fully sanitized in [`scripts/`](./scripts/), with personal paths replaced by generic placeholders (`$HOME`, `~/`, `/Users/yourname/`).

---

## Reading: where the rule is enforced

- The skill's "Step 6: Security Redaction" section enforces it during every ingest
- The vault's `CLAUDE.md` documents it as the project-level instruction Claude Code reads on every invocation
- The change-summary entries log redaction decisions for audit

---

## Why this matters for AI workflows generally

There's a lot of public hand-wringing about LLMs leaking personal data. The mitigation strategy I see most often is "don't put personal data in your prompts." That's the wrong tradeoff. Personal data is what makes an AI assistant useful for *me*; the right answer to "what's a good lunch place" depends on where I live, what I like, how much I want to spend, and what my dietary restrictions are.

The actual risk surface is *credentials*, not *context*. An LLM that knows my address but can't access my email is fundamentally different from one that knows my access tokens and can act on them. The identifier/authenticator rule is how I get the assistant to know *me* without ever giving it the keys to act *as* me.

---

## Files in this section

The privacy posture is enforced in two places, both already in this repo:

- [`scripts/unprocessed-ingest.SKILL.md`](./scripts/unprocessed-ingest.SKILL.md) — Step 6 contains the rule
- The vault's project-level `CLAUDE.md` (you write your own when you set up the system) — documents the rule for Claude Code's awareness on every invocation
