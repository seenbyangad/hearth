# Version 3: Bao remembers you

Status: built on `memories` while Angad was in a meeting, waiting for Angad's review
Branch: `memories` (starts from `live-chat`, so merge version 2 first)

## Story

"I told Bao last week that I have three deadlines and can't sleep. When I come back, even after deleting our chat, Bao still knows, and I can see and remove what Bao remembers about me."

This is the promise in Hearth's tagline: *Mentors who remember you.*

## Why this is its own version

Version 2 changed how chat works. This version adds a new table and a background job (the AI is asked a second, small question after each reply). If memories go wrong, we'll know it's here, and we can turn them off without touching the chat.

## What's in it

### 1. Bao learns about you
- After Bao replies, Hearth quietly asks the AI: "Is there anything new and useful to remember about this person from what they just said?"
- The answer is saved as short memories, like "Has three deadlines this week" or "Finds it hard to fall asleep".
- Small talk ("thanks!", "ok") makes no memory. Nothing is saved twice.
- This runs in the **background** (an Active Job), so you never wait for it.

### 2. Bao uses what it remembers
- Every time Bao answers, its instructions include "Things you remember about Angad: …".
- This works in a brand-new chat too, so it still works after you delete a chat.
- Each mentor has their own memories: Pepper doesn't know what you told Bao.

### 3. You can see it happen
- When Bao saves a memory, a small note appears in the chat under the reply: "💭 Bao will remember: Has three deadlines this week".

### 4. You're in control
- On Bao's profile page: "What Bao remembers about you", a list with a **Forget** button on each memory.
- Forget asks "Forget this? Bao won't remember it anymore." and removes it.

## Decisions I made (change any of them)
- **Memories survive deleting a chat.** Deleting a chat clears the conversation, but what Bao remembers is managed on Bao's page. That's the "remembers you" promise. If you'd rather "delete chat" also wipe Bao's memories, it's a one-line change.
- **One mentor's memories stay with that mentor.** It's simpler and feels more private. Sharing them across the village could be a later version.
- **At most 20 memories go into Bao's instructions** (the newest), so the AI prompt stays small and cheap.
- **Cost:** each message now makes two AI calls (the reply plus a short memory check on `gpt-4.1-mini`). The memory check is small, but it uses the Le Wagon key's limit a bit faster.

## Not in it (later versions)
- Editing a memory's text (you can only forget it)
- Memories shared between mentors
- Quick-reply buttons, Heroku

## How Angad will test it (about 5 minutes)

Run `bin/rails db:migrate` first.

- [ ] **Learn:** tell Bao "I have three deadlines this week and I can't sleep" → a "💭 Bao will remember: …" note appears under Bao's reply.
- [ ] **No noise:** say "thanks!" → no new note.
- [ ] **See it:** open Bao's profile → "What Bao remembers about you" lists the memory.
- [ ] **Remember after delete:** delete your chat with Bao, talk to Bao again, ask "what do you remember about me?" → Bao mentions your deadlines.
- [ ] **Separate mentors:** ask Pepper the same → Pepper doesn't know.
- [ ] **Forget:** click Forget on Bao's page → confirm → it's gone. Delete the chat, talk to Bao again and ask "what do you remember about me?" → Bao doesn't mention it. (In the *same* chat Bao may still mention it, because Bao re-reads the conversation itself.)
- [ ] **Phone width:** the memory note and the list look right.

## Risks
- **The AI may save odd memories.** The memory prompt is strict ("only lasting, useful facts about the person"), and you can always Forget. We'll tune the prompt after real use.
- **Background jobs on Heroku:** production uses the `async` job adapter (already set in `config/environments/production.rb`), so jobs run inside the web dyno. Nothing extra to set up, but we'll check it on Heroku before the demo, along with streaming.
