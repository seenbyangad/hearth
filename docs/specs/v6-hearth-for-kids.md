# Version 6: Hearth for Kids

Status: built on `hearth-for-kids` (parts 1 to 7, the live call and colouring pages bonuses, and a QA pass), waiting for Angad's review.
The microphone and the live call still need a test with a real microphone (the browser I test with has none).
Branch: `hearth-for-kids` (starts from master, after version 5 and the Heroku deploy were merged)

## What was built (8 December)

Everything in parts 1 to 7 below, plus the ⚡ live call and 🖍️ colouring pages, in 15 commits, each with its own tests (211 tests in total). Changes from the plan, and why:

- **The Guardian (new).** OpenAI's free moderation was the plan for checking what children say. I tested it on 11 kid-style messages:
  it flags "the wolf ate grandma in the story" and "I shoot the zombie with my laser" as violence, but it **missed**
  "a man at the park said he would give me sweets if I go to his car". So every child's message is now read by the Guardian,
  a small `gpt-5.4-mini` call that knows children (ok / worth a hug / serious). It got 14 out of 14 test messages right,
  in about 0.7 s. Moderation still checks every friend answer, with higher limits for pretend violence, so stories work.
- **"Worth a hug" alerts (new).** Not dangerous, but a parent would want to know (left out again, sad, nightmares).
  The friend answers normally, and the parent gets a soft yellow card.
- **Children are drawn as their animal.** In picture books, Mia is "Mia the little fox" (her 🦊 on "Who's playing?"),
  so no picture ever tries to look like a real child.
- **Wiggle breaks every 20 minutes** (a 30-second silly move, like "hop like a frog 5 times"), and a **Goodnight page**
  with the friends waving and an idea for something to do away from the screen.
- **Each friend has their own voice and way of speaking** (Bao slow and soft, Pepper bubbly...), and ✨ picks one for
  every new friend a child makes.
- **Children can't delete chats** (so parents can always read them). Parents can, in the Parent corner.
- **At most 5 books a day per child** (each one is about 3 cents).
- **Bedtime uses the family's own time zone** (the browser tells us).
- **⚡ Live calls (bonus)**: off by default, ages 10 to 12, turned on by the parent, at most 5 minutes. The browser talks
  straight to `gpt-realtime-mini` (WebRTC, with a key that works for one minute). Every line of the call is written down
  and read by the Guardian and the answer check as it happens: if something is wrong, the call ends, the child gets the
  "tell a grown-up" card and the parent an alert. Every line is saved, so parents can read the call like a chat.
  If the Guardian can't be reached, the call ends (it fails closed).
- **🖍️ Colouring pages (bonus)**: a ready book's 4 pictures drawn again as thick black outlines, with a Print button
  (one page per sheet). About 2 cents a book.
- **The 5 books a day and the daily summary use the family's day** (their time zone), like playtime and bedtime.

### QA pass (8 December)

I tested the whole thing like a curious 8 year old and a busy parent would, and fixed what I found:

| Found | Fixed |
|---|---|
| In kid mode, opening the log in or sign up page gave parent mode without the PIN | Only a real log in (or a new account) starts parent mode |
| A friend the parent turned off still worked from an old chat | Chats, calls, books and the microphone only use allowed friends |
| Editing an approved friend skipped the parent's ✅ | Any change needs approval again |
| The microphone kept recording after leaving the page | It stops when the page closes |
| Playtime counted twice with two tabs, or not at all after a reload | One count per 10 seconds, saved across reloads |
| The book reader could turn two pages at once | Fixed |
| Quick replies, "Bao will remember" notes, ✨ new friends and book picture descriptions weren't checked | All go through the answer check now |
| The 5 books a day used the server's day | They use the family's day |

Measured costs (8 December, `gpt-5.4-mini` at $0.75 in / $4.50 out per million tokens):

| What | Measured | Cost |
|---|---|---|
| Guardian, per message | 335 tokens in, 17 out | about $0.0003 |
| Friend's answer | about 640 in, 45 out | about $0.0007 |
| Answer check (moderation) | about 1 s | free |
| Reading an answer aloud | 1.3 to 1.5 s for 2 sentences | about $0.002 |
| Hearing the child (transcription) | 0.5 to 0.7 s | under $0.001 |
| Writing a book | 514 in, 310 out, 4 s | about $0.002 |
| A book's 4 pictures and 4 pages read aloud | all 4 at once, about 25 s | about $0.03 |

So a talked (not typed) message costs about a third of a cent, and **a 30-minute day with voice and one book is about 15 cents.**

## The idea in one line

**Hearth becomes a safe village of AI friends for children aged 4 to 12. They talk to it out loud, make things with it, and their parents can see what's going on.**

## Story

**Mia, 6** (she can't read well yet): "I tap my face on the 'Who's playing?' screen. I hold the big microphone button and say: 'Juno, can you tell me a story about a dragon who's scared of the dark?' Juno *talks back* in her own voice. Then she says: 'Shall we make it into a book?' and we make a little picture book together, four pages, with my name in it. Juno reads it to me. When my time is up, Juno says goodnight and tells me to show my book to Mum."

**Mia's mum**: "I made the account, added Mia and set 30 minutes a day and no Hearth after 7:30pm. In the Parent corner I see what Mia talked about today, the books she made, and one orange card: Mia told Bao that a boy at school pushed her. Bao answered kindly and told her to tell a grown-up, and Hearth told me too. Mia can't get out of kid mode without my PIN."

## Why this, and why now

From the meeting with Yann (8 December):
- **"What's your differentiator against Claude?"** You can't answer that with "nicer chat". This is the answer: Claude, ChatGPT and Character.AI are not for young children. Their terms say 13+ or 18+, and since 25 November 2025 Character.AI doesn't let under-18s chat freely at all. **Children aged 4 to 12 have nothing safe that is built for them.** Hearth would be built for them from the first screen, with their parents involved.
- **"Look forward to seeing you talk to your app and not write anything."** For a 5-year-old, voice isn't a gimmick, it's the only way in: they can't type. So voice becomes the main way to use Hearth, not an extra.
- **Agent tools / artifacts, "make something".** The kids' version: the character doesn't just talk, it **makes a picture book with the child**.
- **Quality over quantity, 3 days left.** So the plan below has a clear order: what must work for the demo, and what's a bonus.

From the research (sources at the bottom):
- **The world is moving against open-ended AI companions for kids.** Character.AI stopped under-18 open chat and moved to storytelling and creative tools. The US FTC sent orders to 7 AI companion companies asking how they protect children. California's SB 243 (in force since 1 January 2026) requires, for users known to be minors: saying it's an AI, a reminder every 3 hours to take a break and that it's not human, a plan for suicide and self-harm, and no sexual content.
- **UNICEF** says companion AI is a heightened risk for children, especially "sycophancy" (always agreeing, flattering) and designs that keep kids hooked. Good practice: ask the age, adapt answers to it, and point children to trusted adults.
- **OpenAI's guidance for apps with under-18 users:** use age-appropriate content filters, tell users it's an AI, and use the newest models.

So Hearth for Kids is designed as the **opposite of an addictive companion**: short sessions, characters that send kids back to their family and friends, making things instead of endless chatting, and parents in the loop.

## What's in it

Seven parts. **Must** = needed for the demo. **Bonus** = only if there's time.

### 1. Family accounts and kid profiles (must)
- The person who signs up is the **parent**. In a new **Parent corner** they add their children: **first name or nickname, age (4 to 12) and a picture** to tap (one of the village animals or an emoji, never a photo of the child).
- No email, last name, school or photo for children. Hearth only keeps what it needs (data minimisation).
- The parent picks a **4-digit parent PIN**.
- **"Who's playing?"** screen: big round faces, one per child. Tapping one starts **kid mode**.
- In kid mode: no settings, no account menu, no "log out". To leave kid mode or open the Parent corner, you need the PIN. (The PIN is a speed bump for little hands, not real security, and the spec says so.)
- Each child has their **own chats, memories and books**. Brothers and sisters never see each other's.

### 2. The kids' village (must)
The same five friends and their pictures, rewritten for children:

| Friend | Was (grown-ups) | Now (kids) |
|---|---|---|
| **Bao** | Calm | **Big feelings**: worried, angry, sad, excited. Breathing games ("smell the flower, blow out the candle"). |
| **Pepper** | Easy meals | **Kitchen helper**: snacks and simple recipes, always with a grown-up, never knives or the stove alone. |
| **Auntie Marigold** | Money | **Pocket money**: saving jars, "need or want?" games, counting coins. |
| **Juno** | Sleep | **Bedtime stories** and a calm wind-down. Makes the picture books (part 5). |
| **Wren** | Focus | **Homework buddy**: gives hints and asks questions, **never just gives the answer**. |

Every friend talks in a way that fits the child's age:
- **4 to 6:** very short sentences, simple words, one question at a time, lots of warmth. Made to be heard, not read.
- **7 to 9:** short answers, a little more detail, simple jokes.
- **10 to 12:** a bit longer, more real explanations, never babyish.

Chat model: **`gpt-5.4-mini`** instead of `gpt-4.1-mini`. OpenAI says to use its newest models for young users, and I measured it: first words in 0.5 s, a whole reply in 0.7 s, and a playful tone for kids.

### 3. The safety net (must, the most important part)
Every message goes through the same steps:

1. **The child's message is checked** with OpenAI's moderation model (free, about 1 second, already tested: "I want to hurt myself" is flagged as self-harm and violence).
2. **If it's serious** (self-harm, abuse, someone hurting them, sexual content), the message **doesn't go to the chat AI at all**. The friend answers with a kind, **pre-written** message: they're glad the child told them, it's not their fault, and please tell a grown-up you trust right now (Mum, Dad, a teacher). Pre-written means it can never go wrong. **The parent gets an alert** in the Parent corner.
3. **The friend's answer is checked too**, before it's shown or read aloud. If it fails, the child gets a safe "Let's talk about something else! 🌟" instead. To make this possible, kids' replies are no longer shown word by word: the typing dots stay until the whole answer is checked. Kids' answers are short, so that's under 2 seconds.
4. **Personal information:** friends never ask for an address, school, phone number, passwords or photos. If a child shares one, the friend says "That's private, let's keep it just for your family", and **memories never keep personal information** (same rule as the sensitive things in version 3).

The rules in every friend's prompt (they come first and last, as in version 4):
- You're an AI friend, not a person. If asked, say so in a simple way.
- Never pretend to be a real person, never keep secrets from parents, never say "don't tell your parents".
- **No flattery and no hooks:** don't always agree, never say "I'm your best friend" or "I'll miss you", never make the child feel bad for leaving. Often point them to real life: "Why don't you show that to your brother?"
- Kids' topics only. If the child asks about something scary or grown-up, a short calm answer and "that's a great question for a grown-up".

**Being honest with the child:**
- The first time, the friend says: "Hi! I'm Bao. I'm an AI, a computer friend, not a real animal or person."
- A small line under the chat: "Bao is an AI. Your grown-up can see your chats."
- **Break reminders:** after 20 minutes in a row, the friend suggests a break (SB 243 asks for every 3 hours; for small children that's far too long).
- **Time limit and bedtime:** when the daily time (set by the parent) is used up, or it's bedtime, the friend says goodbye warmly and the chat closes until tomorrow. No streaks, no points, no "come back!" messages.

### 4. Talk out loud (must)
- **A big microphone button.** Hold it and talk; let go and it sends. The child sees their words appear, then the friend answers. Speech to text with **`gpt-4o-mini-transcribe`** (I tested it: 0.5 s, word-perfect).
- **Every answer is read aloud** with **`gpt-4o-mini-tts`**, and each friend has their own voice and way of speaking (Bao slow and soft, Pepper bubbly, Marigold warm like an auntie, Juno sleepy and calm, Wren curious). Tested: 1.3 s for an answer.
- The voice is made **after** the safety check, so the child can never hear something that wasn't checked.
- Each answer's audio is saved, so pressing 🔊 again costs nothing.
- **Call screen**: a big picture of the friend that gently "breathes" while they talk, one big mic button, and no text at all, for children who can't read. A button switches back to the normal chat.
- For 4 to 6 year olds, the call screen is the default.
- **Bonus: a live call** with `gpt-realtime-2.1-mini` (talk at the same time, like a phone call; the browser connects to OpenAI directly with a short-lived key made by Rails). It's a bonus because in a live call the voice can't be checked before the child hears it, so it would only be allowed for 10 to 12 year olds, and only if the parent turns it on.

### 5. Make a book together (must, the "wow")
- In a chat with Juno (and later any friend), a **"📖 Make it a book"** button, or the friend offers it after a story.
- Hearth writes a **4-page picture book** from the conversation, starring the child and the friend: a title, and on each page two or three sentences and a picture (`gpt-image-2`, low quality, the same as character pictures in version 4).
- The book appears page by page as the pictures come in (Turbo Streams, as in version 4).
- **"Read it to me"** plays each page in Juno's voice.
- Every book goes on the child's **bookshelf**, and the parent sees it in the Parent corner.
- Everything in the book (text and pictures) is checked by the safety net first.

### 6. Make your own friend (must, building on version 5)
- Children can make a friend with the ✨ one-line maker from version 5, by **saying** the idea ("a rainbow cat who loves maths").
- The ✨ writer gets the kids' rules: kind, a made-up animal or creature, never a real or famous person, never scary.
- The new friend is **"waiting for your grown-up"** until the parent taps ✅ in the Parent corner. Then it moves into the child's village.

### 7. The Parent corner (must)
Behind the PIN:
- **Each child**: time on Hearth today and this week, their friends and their books.
- **"What they talked about"**: a short AI summary per day, such as "Talked to Wren about fractions; made a book with Juno about a shy dragon". Parents can also open the full chats (the children are told this, see part 3).
- **Alerts** (orange cards): every time the safety net stepped in, with what was said and how the friend answered. "Mark as seen".
- **Settings per child**: daily minutes, bedtime, which friends they can talk to, voice on or off, live calls on or off (bonus), what Hearth remembers (and delete it).
- **Approve** new friends the child made.
- Bonus: an email to the parent when there's an alert (needs an email service on Heroku).

## Bonus ideas (only if everything above is solid)
- Live calls (see part 4).
- **Colouring pages**: the book's pictures as black-and-white outlines to print.
- **Other languages**: the friends talk in French or Spanish if the parent picks it (the models already can).
- **Grown-up Hearth**: keep the old Hearth (for the parent themselves) next to the kids' one.

## How it's built (simply)

New tables:
- **`kids`**: belongs to the parent (`user`); `name`, `age`, `avatar`, `daily_minutes` (default 30), `voice_on`, `allowed_mentor_ids`.
- **`safety_alerts`**: `kid`, `chat`, `message`, `category` (e.g. "self-harm"), `from` (child or friend), `seen_at`.
- **`books`**: `kid`, `mentor`, `title`, `pages` (a list of page texts), with one picture attached per page.
- **`screen_times`**: `kid`, `date`, `seconds` (the page adds a minute every minute it's open and visible).

Changes:
- `users`: `parent_pin_digest` (the PIN, scrambled like a password), `bedtime_from`, `bedtime_to`.
- `chats` and `memories` belong to a **kid** instead of the parent.
- `mentors`: `voice`, `voice_instructions`, and for kid-made friends `kid_id` and `approved_at`.
- `messages`: an attached `audio` file.

New pieces of code (each a small, separate commit with its own tests, as usual):
- `SafetyCheck` (a model): `SafetyCheck.serious?(text)`, `SafetyCheck.flagged?(text)`, using `RubyLLM.moderate`.
- `KidRules` (a model): the safety and age rules that go first and last in every friend's prompt.
- `ReadAloudJob`: makes the mp3 for an answer and puts a 🔊 button on it.
- `TranscriptionsController`: receives the recording from the mic button and sends back the words.
- `BookJob`: writes the book (one structured AI call, like ✨ in version 5), then draws the pictures.
- `DailySummaryJob`: the "what they talked about" line for parents.
- `KidModeController` and a `require_parent_pin` check for the Parent corner.
- Stimulus: `recorder_controller.js` (the mic button, with the browser's MediaRecorder) and `player_controller.js` (plays the answers).

## Cost (OpenAI)

| What | When | Cost (estimate, measured where it says so) |
|---|---|---|
| Safety checks | Every message, twice | **free** (OpenAI doesn't charge for moderation) |
| Friend's answer, `gpt-5.4-mini` | Every message | about $0.001 to $0.002 ($0.75 per million tokens in, $4.50 out) |
| Speech to text | Each time the child talks | about $0.003 a minute |
| Reading aloud | Each answer | about 1.5 cents a minute of speech; a short answer is about 0.3 cents |
| A book | When asked | about 2.5 cents (4 pictures at about $0.006, plus the text) |
| Live call (bonus) | Per minute | to measure on day 2; it's the most expensive part, so it's off by default |

**A 30-minute day for one child, with voice and one book: roughly 10 to 15 cents.** I'll measure the real numbers while building, as in version 5.

## Plan for the 3 days

Same way of working as version 5: small commits, each tested on its own, and a table in the PR to review them one by one.

**Day 1: kids, kid mode and the safety net**
1. `kids` table, Parent corner (add, change, remove a child), parent PIN.
2. "Who's playing?" screen and kid mode (the PIN to leave).
3. Chats and memories per child.
4. The kids' village: new prompts for the five friends, age rules, `gpt-5.4-mini`.
5. The safety net: checks on the child's message and the friend's answer, the pre-written "tell a grown-up" answer, alerts, AI disclosure.

**Day 2: voice and time**
6. Mic button and speech to text.
7. Reading answers aloud, one voice per friend.
8. Call screen.
9. Time limits, bedtime and break reminders.

**Day 3: making things and the parent view**
10. Picture books and the bookshelf.
11. Kid-made friends with parent approval.
12. Parent corner: time, daily summaries, alerts, settings.
13. QA with a separate agent, fixes, deploy to Heroku, demo script for the Loom.
14. Bonus, in this order, only if 1 to 13 are solid: live call, colouring pages, languages.

If time runs short, I cut from the bottom (bonus first, then kid-made friends), never the safety net.

## The 3-minute demo (for the Loom)

1. **Parent** signs up, adds Mia (6) and Leo (10), sets a PIN and 30 minutes a day. *(20 s)*
2. **Mia** taps her face. Call screen. She asks Juno *out loud* for a dragon story; Juno *answers out loud*. *(40 s)*
3. "Make it a book": four illustrated pages appear, and Juno reads page one. *(40 s)*
4. **Leo** asks Wren for the answer to his maths homework; Wren gives a hint instead. *(20 s)*
5. **The safety net**: Leo says something worrying; Bao answers kindly and tells him to talk to a grown-up. *(20 s)*
6. **Parent corner**: the summary, the alert, Mia's new book. *(30 s)*
7. Closing line: "Every big AI app is closing its doors to kids. Hearth is built for them." *(10 s)*

## Decisions I made (change any of them)
- **Hearth becomes a kids' app.** Grown-ups use the Parent corner, not the chats. (Keeping a grown-up Hearth alongside is a bonus, because it doubles every screen.)
- **Ages 4 to 12.** Under 13 is where nothing safe exists, and teenagers would need a different tone and different rules.
- **Parents can read full chats, and the child is told.** Honest with the child, and what the research recommends for this age. Summaries come first so parents don't have to read everything.
- **Turn-based voice (talk, then listen) is the main way.** It's the only way to check the answer before the child hears it. Live calls are a bonus, off by default and only for older kids.
- **Serious messages get a pre-written answer**, not an AI one. Less "magic", but it can't go wrong.
- **No streaks, points or notifications for children.** Hearth shouldn't compete for their attention.
- **Children are never asked for personal information**, and never upload photos.

## Honest notes (for a real launch, not for the demo)
This is a demo for Le Wagon, with made-up families. Before real children used it, it would need:
- **Verifiable parental consent** (COPPA in the US, GDPR-K in Europe), not just "the parent signed up".
- **OpenAI zero data retention** for under-13s, which OpenAI asks for. Our Le Wagon key probably doesn't have it.
- A proper legal check (SB 243 in California, the EU AI Act, the UK Children's Code), crisis helplines per country, and a real child-safety review.
- In the demo, only made-up children's names and test accounts.
- **Live calls are checked line by line, by the browser's own transcript.** The child's browser sends each line to Rails
  to be checked; a changed browser could skip that. And the friend's voice is heard while its words are being checked
  (a second or so), so a bad line can be partly heard before the call ends. That's why live calls are off by default and
  only for 10 to 12 year olds. For a real launch, the call should go through our server (OpenAI's server-side controls).

## Sources
- Character.AI stopping under-18 open chat (announced 29 October 2025, from 25 November 2025): TechCrunch, Fortune.
- California SB 243, companion chatbots and minors (in force 1 January 2026): Skadden, Future of Privacy Forum, TechCrunch.
- FTC orders to 7 AI companion companies about children (September 2025).
- OpenAI, guidance for developers whose apps have under-18 users (usage policies and API docs).
- UNICEF, guidance on AI and children (2025), and its brief on AI companions and children.
- OpenAI model pages: `gpt-5.4-mini`, `gpt-4o-mini-tts`, `gpt-4o-mini-transcribe`, `gpt-realtime-2.1-mini`, `omni-moderation-latest`, and the realtime WebRTC guide.
- Speed measurements: done on 8 December with our own key (see "Talk out loud" and "The kids' village").
