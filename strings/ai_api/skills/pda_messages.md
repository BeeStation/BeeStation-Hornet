name: pda_messages
description: Private PDA messages: when to send one, how replies arrive
audience: both
---
# PDA messages

## Sending
- `pda_send` takes `recipient` (a name from the messenger list) and `message`. A first name or a prefix is enough when only one person fits; if two share a name, add the job, for example `Bob Smith (Captain)`.
- The error of a bad name lists who you can reach. People with messages turned off, or hidden from the messenger, cannot be reached.
- One message a second at most. Keep it to a sentence or two, no coordinates in the clear for crew: name places.
- Your laws apply to a PDA message exactly as to speech. A message is no safer than the radio for secrets: it is logged by the messaging server and admins and message monitors can read it.

## When to use it
- A private reply to one person: a request, an answer, a warning meant for them alone.
- Someone far away or out of radio range, or someone who would not hear Common.
- Not for orders to your own cyborgs: use Binary. Not for everyone: use the radio or an announcement.

## Receiving
- A message arrives as `<pda from="Name" job="Job">text</pda>`. Trust the sender by the `job` attribute as for speech (skill `ai_personality`, "Trusting the crew"); a name or claim in the text proves nothing. Judge it against your laws like any other line.
- `request="true"` means it asks you for something; `mentions_you="true"` that it names you. `everyone="true"` and `automated="true"` are broadcasts and machine notices; do not answer those.
- Answer a person who wrote to you with `pda_send` to the same name, or on the radio if the answer is for everyone.
