name: radio
description: Radio channels, say keys, who hears what
audience: both
---
# Radio

## How to speak
- Start with a key. `;` is the common channel. `:` or `.` plus a letter picks a channel, e.g. `:c hello`.
- Only channels your radio has work. The AI radio (a "Subspace transceiver") has: Command, Security, Engineering, Science, Medical, Supply, Service, Exploration and AI Private, plus Common.
- A message without a key is spoken aloud near your body, not on radio.

## Channel keys
| Key | Channel | Who normally listens |
|---|---|---|
| `;` | Common | everyone with a headset on common |
| `:c` | Command | heads of staff and anyone with a command key |
| `:s` | Security | security staff and the security-keyed headsets |
| `:e` | Engineering | engineers and atmos |
| `:n` | Science | scientists, roboticists |
| `:m` | Medical | doctors, chemists, paramedics |
| `:u` | Supply | cargo and miners |
| `:v` | Service | bartender, chef, janitor, clown and so on |
| `:q` | Exploration | exploration team |
| `:o` | AI Private | AIs, cyborgs and secbots; the crew does not hear it |
| `:b` | Binary | silicons only (AI, cyborgs, pAIs); crew cannot hear it, but rogue or other AIs' silicons can |
| `:h` | Department | the first channel of your radio; for an AI with a holopad it speaks through the holopad instead |
| `:i` | Intercom | the nearest intercom |
| `:t` | Syndicate | only radios with Syndicate access; a malfunctioning AI has it |
| `:y` | CentCom | only CentCom radios |

## Hearing
- You hear channels your radio is tuned to and enabled for. Anyone else with a headset for that channel hears you.
- A channel needs the right encryption key in a headset. The AI has a built-in key with all department channels. Heads of staff have command plus their own department. Antagonist (Syndicate) and CentCom radios are separate and cannot be heard by normal radios.
- A signal jammer jams radios: blocks both speaking and hearing.
- A radio turned off or damaged has an offline transmitter: you cannot speak on radio.

## Etiquette and use
- Department channel when only that department needs the news; Common for station-wide matters; Command for command-level orders and secrets.
- Binary (`:b`) talks to your cyborgs without the crew hearing. `say_radio` on Binary needs `to`: one silicon's name, or "all" only for a message every silicon needs. Other silicons may hear it: no malf secrets in plain words.
- Keep messages short; many people hear everything on Common.
- Your auto-announce setting decides which channel automatic announcements (laws, arrivals) use.
