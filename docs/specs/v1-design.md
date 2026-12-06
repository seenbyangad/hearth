# Version 1: The Hearth look

Status: built and tested by Angad, in review (pull request)
Branch: `design-v1`

## Story

"When I log in, Hearth looks and feels like a real web app in our own style, not a Bootstrap demo."

This version only changes **how things look**. No new features and no database changes, so if something breaks, we know it's the styling.

## What's in it

1. **Colours and fonts from Claude Design**: deep plum, warm cream, soft pink and the rounded Nunito font, across the whole app.
2. **Real avatars**: the six illustrated animals (Sprout, Bao, Pepper, Auntie Marigold, Juno, Wren), cut from the "Village v2" design screen, replacing the emojis.
3. **Web app layout** (when logged in): a dark plum sidebar on the left with
   - the Hearth logo
   - a "Village" link
   - your recent chats (mentor avatar + chat title, newest first, the open one highlighted)
   - "My account" and "Log out" at the bottom

   The page content sits in the cream area on the right. This replaces the current top navbar.
4. **Village page** (mentors list): "Hi Angad 👋 Who do you need today?", Bao as a big featured card, and the other five mentors as cards in a grid.
5. **Chat page**, matching the "Chat with Bao" design: Bao's avatar and name at the top, Bao's messages in pink rounded bubbles on the left, yours in plum on the right, and a rounded message box with a send button.

## Not in it (later versions)

- Memories and the "What Bao remembers" panel
- Quick-reply buttons ("Can't switch off", "Deadline panic", "Feeling lonely")
- Live typing / streaming replies (next version: v2)
- Full redesign of the Bao profile page (it only picks up the new colours and font)
- The phone tab bar
- Heroku

## How Angad will test it (about 5 minutes)

- [ ] **Log in.** I land in the village: plum sidebar, featured Bao card, five illustrated mentor cards.
- [ ] **Click Bao, then "Talk to Bao".** The chat page looks like the design: pink bubbles for Bao, plum for me, rounded message box.
- [ ] **Send a message.** Bao still replies like before (nothing broke).
- [ ] **Check the sidebar.** My recent chats are listed newest first, the open chat is highlighted, and clicking another chat opens it.
- [ ] **Log out.** The landing and login pages still work and use the new colours.
- [ ] **Make the browser window narrow.** Nothing overlaps or runs off the screen, and the sidebar moves to the top.

## How it gets built

- About 12 files plus the 6 avatar images, all on the `design-v1` branch.
- Claude checks each screen in the built-in browser and shows screenshots first.
- Angad runs the test above, reads the changes, and merges.

## Round 2 (after Angad's first test)

Angad's feedback, and what changed:

1. **Mobile top bar looked uneven** → now one row: logo on the left, icon buttons on the right.
2. **Avatars** → replaced with sharp SVG drawings (`app/assets/images/avatars/*.svg`). The PNG cut-outs are gone.
3. **Enter should send** → Enter sends, Shift + Enter makes a new line (`app/javascript/controllers/chat_controller.js`).
4. **Streaming replies** → moved to v2, because it changes how the server works and should be tested on its own.
5. **Logged-out page should show the characters, Dippy-style** → the village is now the home page for everyone, with a colourful "night village" banner. Visitors can browse mentors; "Talk to Bao" asks them to sign up, then brings them back to Bao.
6. **Chat should fill the page** → the chat takes the full screen height: messages scroll in the middle, the message box stays at the bottom, and it opens at the newest message.

Also: the login and sign-up forms now sit in a centred white card.

### Round 2 test

- [ ] **Logged out, desktop:** the home page shows the plum banner with houses, then "Meet the residents" with all six mentors. The sidebar has Sign up / Log in.
- [ ] **Sign up through a mentor:** click Bao → "Sign up to talk to Bao" → sign up → you land back on Bao's page.
- [ ] **Chat fills the page:** talk to Bao. The message box is at the bottom of the screen from the start.
- [ ] **Enter sends:** press Enter → the message sends. Shift + Enter → a new line instead.
- [ ] **Long chat scrolls:** after 5–6 messages, only the messages scroll; the header and message box stay put. Reopening the chat starts at the newest message.
- [ ] **Phone width:** the top bar is one even row (logo left, icons right). The banner and chat fit, with nothing running off the side.

## Round 3 (logged-out polish)

1. More space between "Village" and "Your chats will live here" in the sidebar.
2. Calmer banner: "Mentors who remember you." with one short line under it, and more breathing room.
3. Sprout: "Guide" → "Start here", tagline "Not sure who to talk to? I'll point you to the right mentor."
4. "Talk to Bao" on the home page: logged out → straight to sign up; logged in → straight into a new chat.
5. Mentor page redesigned: "← Village" button, big pink card (avatar, specialty, name, tagline, button), "What to expect" cards, and your past chats as cards when logged in.
6. Sprout removed: Bao is already featured, so a "guide" mentor wasn't needed. Hearth now has 5 mentors.

Angad's logged-in feedback (streaming, one chat per mentor, deleting chats) is about how chat *works*, so it moved to [v2-live-chat.md](v2-live-chat.md).
