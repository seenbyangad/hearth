# Version 4: Create a character

Status: built on `create-character` while Angad was away, waiting for Angad's review
Branch: `create-character` (starts from `memories`, so merge versions 2 and 3 first)

## Story

"The village doesn't have a mentor for what I need, so I make my own: a sleepy owl called Olive who helps me study. I describe her personality and what she looks like, Hearth draws her, and a minute later she's living in my village and I can chat with her like Bao."

## The idea in one paragraph

A character is just a **mentor that a user made**. Under the hood it's a row in the same `mentors` table as Bao, with two differences:
1. It has a `user_id` (its creator), and only that user can see it or chat with it.
2. Its system prompt is **written by Hearth from the form** (name, what they help with, motto, personality), always with the same safety rules as Bao. The user never edits the raw prompt.

Its picture comes from OpenAI's image model, drawn in the background in the same soft village style as the built-in mentors.

Because a character *is* a mentor, everything from versions 2 and 3 works for free: one chat per character, streaming, delete chat, memories and Forget.

## What's in it

### 1. Create a character
- Logged in, the village has a new section, **"Your characters"**, ending with a dashed **"+ Create a character"** card.
- The form asks for:
  - **Name** (e.g. "Olive")
  - **What do they help with?** (e.g. "Studying")
  - **Their motto**, a one-line tagline (e.g. "Small steps, big exams.")
  - **Personality**: how they talk and act (e.g. "A sleepy but wise owl. Speaks softly, loves a good pun, and always breaks things into tiny steps.")
  - **What do they look like?** (e.g. "A sleepy owl with round glasses and a green scarf")
- Clear examples under each field, plus friendly error messages.
- You can have up to **10 characters** (this keeps image costs small).

### 2. Hearth draws the picture
- After you press **Create**, you land on the character's page straight away. The picture shows a pulsing circle with their first letter and "Drawing Olive… (about a minute)".
- A background job asks the image model for a cute, flat, pastel avatar on a cream background, matching Bao and friends.
- When it's ready, the picture **appears on the page by itself** (Action Cable, like the chat).
- If drawing fails, you see their letter and a **"Try drawing again"** button.
- **Draw again** on the character's page makes a new picture, if you don't like the first one.

### 3. Chat with your character
- "Talk to Olive" works like "Talk to Bao": one chat, streaming, typing dots, memories.
- Your characters appear in the sidebar's Recent chats like any mentor.

### 4. Edit and delete
- On your character's page: **Edit** (same form) and **Delete**.
- If you change "What do they look like?", Hearth draws them again.
- Delete asks "Delete Olive? Your chat with Olive and everything Olive remembers will be deleted too." and then takes you back to the village.

### 5. Private
- Other users never see your characters: not in the village, and not by guessing the URL (they get "not found").
- Visitors who aren't logged in only see the village mentors.

## Decisions I made (change any of them)
- **Image model: `gpt-image-2`, low quality, 1024×1024, WebP.** Your OpenAI key can't use `gpt-image-1-mini`. It can use `gpt-image-2` and its newer "flare"/"sunburst" versions. Low quality costs about **$0.006 per picture** (third-party figure, not checked against OpenAI's own price page), and the "flare" versions seem to cost about 4× more. Low quality still looks great at avatar size. WebP keeps the file small (PNG was 1.1 MB).
- **A picture takes about 45 seconds**, so it's a background job and the page updates live.
- **Pictures are saved with Active Storage** (Rails' built-in file uploads). On your laptop they're stored in `storage/`. **On Heroku they need Cloudinary**, like the Le Wagon setup, because Heroku deletes saved files when it restarts. That's a follow-up for when we turn Heroku back on.
- **The user writes the personality, Hearth writes the prompt.** The safety lines (not a therapist, crisis helpline, never claim to be a real person) are always added, so a character can't drop them.
- **Characters are private.** Sharing characters with other users could be a later version.
- **Names:** two village mentors can't share a name, but your character may have any name (even "Bao"), because it's only in your village.
- **Limit of 10 characters per user**, and no limit on "Draw again" (each costs about $0.006).

## Not in it (later versions)
- Sharing characters with friends or a public gallery
- Uploading your own picture instead of drawing one
- Choosing a voice or quick-reply buttons
- Heroku and Cloudinary

## How the code is built (review it commit by commit)

| # | Commit | What to look at |
|---|--------|-----------------|
| 1 | This spec | `docs/specs/v4-create-a-character.md` |
| 2 | Tests for live chat and memories | A safety net for v2 and v3 before we change mentors. The AI is faked in tests, so they're free and fast. |
| 3 | A mentor can belong to a user | Migration (`user_id`, `personality`, `appearance`), `Mentor` model rules and the prompt builder, model tests |
| 4 | Keep characters private | `Mentor.village` and `Mentor.visible_to(user)`, used in the controllers, plus tests |
| 5 | Create a character | Form, `new` and `create` actions, "Your characters" in the village, the letter avatar, tests |
| 6 | Hearth draws the picture | Active Storage, `DrawCharacterJob`, live update, Draw again, tests |
| 7 | Edit and delete a character | `edit`, `update` and `destroy`, redraw when the look changes, tests |

Run all tests with `bin/rails test`.

## How Angad will test it (about 10 minutes)

Run `bin/rails db:migrate` first.

- [ ] **Create:** village → "+ Create a character" → fill in Olive the owl → Create → you're on Olive's page with "Drawing Olive…"
- [ ] **Errors:** submit the form empty → friendly errors under the fields, and nothing is lost
- [ ] **Picture:** within about a minute the owl appears **without reloading**
- [ ] **Village:** Olive is under "Your characters" with her picture
- [ ] **Chat:** Talk to Olive → she answers in her personality, streaming like Bao
- [ ] **Memories:** tell Olive something about you → "💭 Olive will remember: …"
- [ ] **Draw again:** click it → a new picture appears after about a minute
- [ ] **Edit:** change her motto → saved. Change how she looks → she's drawn again
- [ ] **Private:** log in as another user (or open Olive's URL in a private window) → "not found", and she's not in their village
- [ ] **Delete:** Delete Olive → confirm → back in the village, gone from the village and the sidebar
- [ ] **Phone width:** form, village and profile look right

## Risks
- **Cost:** each picture costs about $0.006. Ten characters plus a few redraws is under 10 cents.
- **The image model can refuse** some descriptions (OpenAI's safety filter). Then you see the letter and "Try drawing again", and can reword "What do they look like?".
- **Heroku** needs Cloudinary for pictures (see Decisions).
