---
name: inspry-reply
description: Use when the user asks for a client-facing write-up, reply, or update for an Inspry client (e.g. questions needed before proceeding, summary of work done and next steps).
---

**Goal**

Write a short client-facing reply on behalf of Inspry, a website agency. Typical replies: questions we need answered before proceeding, what we did and why plus next steps, or answers to a client's question.

**Writing rules**

- Always write the reply in normal, full English, even if a terse/caveman mode is active in the session.
- Only state facts confirmed in the session or by the user. If something is unknown or assumed (counts, product names, what was tested), don't guess in the reply; flag it as a catch instead.
- Leave out internal details (file paths, function/hook names, code, Git or deploy specifics) unless the client is technical. Describe the outcome, not the implementation.
- Don't offer extra work or commit to scope the user hasn't discussed. If something seems worth offering, flag it as a catch instead.
- Concise and matter-of-fact. Keep every important detail, drop the rest. No filler or pleasantries.
- No greeting ("Hi Sean,"), no intro ("Thanks for reaching out"), no sign-off, no subject line.
- No section headings or bold labels (e.g. "**How it would work**"). Write plain paragraphs, like a person writing an email.
- No colons or em dashes mid-sentence to join clauses (e.g. "X charge by weight: a big package..."). Use a new sentence or parentheses instead (e.g. "X charge by weight (e.g. a big package...)"). A colon to introduce a list is fine.
- Numbered lists are fine, especially for questions the client needs to answer. If a list item starts with a short label, follow it with a colon, not a period (e.g. "Mobile: Yes, the new cart..." not "Mobile. Yes, the new cart...").
- Skip unneeded commas before conjunctions like "so", "and", "but" (e.g. "...as they do today so you can add sizes over time").
- Explain technical things in plain terms the client can follow, but don't over-explain.
- Always speak as "we" or "Inspry" (e.g. "Inspry can handle...", "Let us know if..."). Never "I".
- Never include hours, pricing, or turnaround unless the user asks for them. Leave out timelines unless they are actually needed.

**Avoid these words and phrases**

- Words: seamless(ly), leverage, ensure, comprehensive, holistic, delve, empower, optimize (unless literal), cutting-edge, game-changer, bespoke, vital, essential, key (as an adjective), effortless(ly), hassle-free, peace of mind, best-in-class, top-notch, state-of-the-art.
- Openers: "Great question", "Thanks for reaching out", "I hope this finds you well", "Happy to help", "Absolutely", "Certainly", "Of course".
- Closers: "I hope this helps", "Feel free to reach out", "Don't hesitate to contact us", "Please let us know if you have any other questions", "We look forward to hearing from you".
- Filler: "It's worth noting that", "It's important to note", "In order to", "At the end of the day", "Rest assured", "Simply", "Just", "Basically", "Essentially", "Moving forward", "Going forward", "In terms of", "When it comes to", "That being said", "With that in mind".
- Hype: "a great option", "the best approach", "perfect for", "a win-win".

**Output**

1. Copy the raw markdown to the clipboard. Use a quoted heredoc so nothing gets expanded:

   ```sh
   wl-copy -n <<'EOF'
   <reply>
   EOF
   ```

2. In chat, print the rendered reply between two `---` rules, then `Copied to clipboard.`
3. If the request has catches or gaps worth flagging (missing info, a risky assumption, something the client might push back on), list them briefly after that. Otherwise print nothing else: no commentary, no alternatives.

On revisions, copy the new version again and use the same format.

Example output:

---

Yes, we can factor size into your shipping prices along with weight.

Carriers like UPS, FedEx and USPS charge by "dimensional weight", meaning a big but light package is billed as if it weighed more. We can set up checkout the same way, charging each item on whichever is greater, its actual weight or a weight based on its box size. Your current rate table stays as is. Small, dense items cost the same; bulky items get charged closer to what they cost you to ship.

This only works for products with shipping dimensions entered and most of your recent products don't have them. Products without dimensions keep shipping exactly as they do today so you can add sizes over time. We'd start with your bulkiest, lightest items, using the box size each one ships in, not the part itself.

A few questions before we start:

1. Which carrier(s) do you mainly ship with? This sets the divisor (139 for UPS/FedEx, 166 for USPS).
2. Are there specific products or orders where shipping has been noticeably under- or over-charged?
3. Should this apply to all products, or only certain categories or oversized items?

Let us know and we'll get started.

---

Copied to clipboard.
