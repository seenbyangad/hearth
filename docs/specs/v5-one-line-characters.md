# Version 5: Characters from one line, and quick replies

Status: built on `one-line-characters`, waiting for Angad's review
Branch: `one-line-characters` (starts from master, after versions 2 to 4 were merged)

## Story

"I type one line, 'a sleepy owl who helps me study', and Hearth writes the rest: her name, what she helps with, her motto, a rich personality, what she looks like and her first message. I change what I want and press Create. When we chat, she sometimes *ruffles her feathers*, and under her reply there are a few buttons I can tap instead of typing."

## What's in it

### 1. Write a character from one line
- At the top of "Create a character": **"Describe your character in one line"** (e.g. "A sleepy owl who helps me study") and a **✨ Write the rest** button.
- One AI call fills in every field below. Nothing is saved yet: you can change anything, or press ✨ again for a new version.
- If you already typed a name, Hearth keeps it.
- You can still skip the line and fill in everything yourself.
- If the AI is down, you see "Hearth couldn't write the character right now" and the form keeps what you typed.

### 2. Richer characters
Two new fields, also filled in by ✨:
- **Their first message**: how they say hi, in their own voice (e.g. "*blinks slowly* Oh, hello... is it exam season again?"). It's the first bubble of every chat with them, instead of the generic "Hi, I'm Olive".
- **Conversation starters**: 3 short things you might say first, shown as buttons in a new chat.

The personality ✨ writes follows the character-writing best practices I found:
- **Who they are**, **how they talk** (concrete voice: words they use, sentence length, little habits) and **how they help**. Concrete voice is what keeps a character from sounding generic.
- **An example line.** The first message doubles as the example of how they talk, which the AI copies (example dialogue is the most reliable way to keep a character's voice).
- **No rules in the personality.** The personality is only about style and tone. Hearth's own rules (safety, short replies) live in Hearth's part of the prompt, so they never clash.

The prompt Hearth builds for a character now also says:
- stay in character;
- replies are 1 to 3 short sentences;
- small actions or feelings can go in *asterisks*, at most one per reply.

The safety rules still come first and last, as in version 4.

### 3. Bold and italics in the chat
- `**bold**` shows as **bold**, and `*an action*` shows as *an action*, instead of stars.
- Everything else is still shown as plain text, so HTML can never run.
- The sidebar preview hides the stars.

### 4. Quick replies
- Under the mentor's newest reply: **3 buttons** with short things you might say next (e.g. "Give me a tiny first step").
- Tapping one sends it, like typing it and pressing Enter.
- They disappear as soon as you send a message, and new ones come with the next reply.
- A brand-new chat shows the mentor's **conversation starters** instead.
- They're written in the background after the reply, so the reply is never slower.

## Cost (OpenAI tokens)

| What | When | Size | Cost |
|------|------|------|------|
| ✨ Write the rest | Each press | measured: 597 tokens in, 258 out (`gpt-4.1-mini`) | about $0.0007 |
| Quick replies | After each reply | measured: 257 in, 35 out | about $0.0002 |
| Starters | Never | written by ✨ (characters) or by hand (village mentors) | free |

Prices from OpenAI's model page for `gpt-4.1-mini`: $0.40 per million tokens in, $1.60 per million out. So a chat of 20 messages costs about 0.3 of a cent more than before. The ✨ answer is limited in length, and the one-line idea can be at most 200 characters.

## Decisions I made (change any of them)
- **Structured output:** the AI answers in a fixed JSON shape (OpenAI's "structured outputs", through `RubyLLM` `with_schema`), so every field is always there and no text parsing is needed.
- **The line is data, not instructions:** like memories, the idea goes inside `<idea>` tags. ✨ is told to make every character kind and suitable for Hearth, never a real person, doctor or therapist. Even if it slipped, the safety rules in the chat prompt still win (version 4).
- **Quick replies are a separate small AI call** instead of being part of the reply. Mixing them into the streamed reply would need hiding text while it streams, which is more complicated for little saving.
- **Village mentors keep their hand-written prompts**, and get hand-written starters in the seeds. Their greeting stays the same.
- **Quick replies are saved on the message** (a new `quick_replies` column), so they're still there when you reload the chat.

## Not in it (later)
- ✨ for editing an existing character ("make her funnier")
- Hosting online (Heroku + Cloudinary): next, once this looks good

## How the code is built (review it commit by commit)

| # | Commit | What to look at |
|---|--------|-----------------|
| 1 | This spec | `docs/specs/v5-one-line-characters.md` |
| 2 | Bold and italics in chat bubbles | `format_message` in `app/helpers/application_helper.rb`, tests |
| 3 | Characters get a first message and conversation starters | Migration, form, `Mentor#write_system_prompt`, the chat's first bubble, tests |
| 4 | Write a character from one line | `MentorsController#write`, the idea box, `CharacterWriter`, tests |
| 5 | Quick replies | Migration, `QuickRepliesJob`, the buttons and `chat_controller.js`, starters in a new chat, seeds, tests |

## How Angad will test it (about 10 minutes)

Run `bin/rails db:migrate` and `bin/rails db:seed` first.

- [ ] **One line:** "+ Create a character" → type "a grumpy cat who helps me save money" → ✨ Write the rest → all fields fill in within a few seconds
- [ ] **Again:** press ✨ again → a different version
- [ ] **Keep my name:** type a name first, then ✨ → your name is kept
- [ ] **Create:** change something → Create → the picture is drawn as before
- [ ] **First message:** Talk to them → their first message is in their own voice
- [ ] **Starters:** a new chat shows 3 buttons → tap one → it's sent and they reply
- [ ] **Quick replies:** after each reply, 3 new buttons appear → they're gone when you send
- [ ] **Italics and bold:** the character sometimes does *an action*, and there are no stars left in bubbles
- [ ] **Bao:** a new chat with Bao shows starters too, and Bao still sounds like Bao
- [ ] **Phone width:** the idea box and the buttons fit

## Risks
- **The AI may write a long or odd personality.** You can edit it before creating, and the fields have the same length limits as before.
- **Quick replies cost a small extra call per message.** If the Le Wagon key's limit gets tight, they're easy to turn off (one line in `MessagesController`).
