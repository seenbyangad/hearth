# Version 2: Live chat

Status: built on `live-chat`, waiting for Angad's review
Branch: `live-chat` (start from `master` after design v1 is merged)

## Story

"Chatting with a mentor feels like a real companion app: my message shows up straight away, Bao types his reply word by word, I have one ongoing conversation with each mentor, and I can delete it if I want to start over."

## Why this is its own version

Design v1 only changed how things look. This version changes how chat **works**: the database rules for chats, the controllers, and a live connection between the browser and the server (Action Cable) for streaming. If something breaks, we'll know it's here.

## What's in it

### 1. One chat per mentor
- Each user has **one** ongoing chat with each mentor, like a WhatsApp conversation.
- "Talk to Bao" opens your existing chat with Bao, or creates it the first time.
- The sidebar's "Recent chats" lists each mentor you've talked to **once**: avatar, name, and a preview of the last message, with the most recently active at the top.
- "My chats" page: the same list.

### 2. Delete a chat
- A trash icon in the chat header, and on each chat in the sidebar when you hover over it.
- It asks "Delete your chat with Bao? This can't be undone." and then deletes the chat and all its messages.
- After deleting, you go back to the village. Talking to Bao again starts a fresh chat.

### 3. Streaming replies
- When you press Enter, **your message appears instantly** and the box clears. No page reload.
- A **typing bubble** (three animated dots) appears where Bao's reply will go.
- Bao's reply then **appears word by word** as the AI writes it, like Character AI and Dippy.
- The chat scrolls down by itself as the reply grows.

**How it works (in short):** the server sends the reply to the browser in small pieces over Action Cable, Rails' built-in live connection, using Turbo Streams, as shown in the Le Wagon AI lectures. No new libraries.

## Not in it (later versions)
- Memories ("Bao remembers you")
- Quick-reply buttons
- Deleting single messages
- Heroku (we turn it back on once the demo is ready)

## How Angad will test it (about 5 minutes)

- [ ] **One chat:** click "Talk to Bao", send a message, go back to the village, click "Talk to Bao" again → you're back in the **same** chat, with your earlier messages.
- [ ] **Sidebar:** Bao appears once, with a preview of the last message. Chat with Pepper too → Pepper moves to the top of the list.
- [ ] **Instant message:** press Enter → your message appears right away and the box empties.
- [ ] **Typing and streaming:** a typing bubble appears, then Bao's reply appears word by word.
- [ ] **Scrolling:** in a long chat, the page follows the reply down as it streams.
- [ ] **Delete from the chat:** click the trash icon → confirm → you land in the village and Bao's chat is gone from the sidebar.
- [ ] **Delete from the sidebar:** hover a chat in the sidebar → click its trash icon → confirm → it disappears.
- [ ] **Fresh start:** talk to Bao again → a brand-new, empty chat.
- [ ] **Phone width:** all of the above still works and looks right.

## Risks
- **Streaming on Heroku:** the live connection works on one server (that's how our Heroku app is set up). We'll test it on Heroku before the demo, not just on the laptop.
- **Old duplicate chats:** your local database has several chats with Bao from testing. I'll merge them into one, keeping all the messages, or simply delete them, since it's only test data on your laptop.
