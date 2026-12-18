name: medical_basics
description: Medbay layout, damage types, revival (cloning, defib), crew monitor and suit sensors, chemistry at a glance.
---
# Medical basics

## Staff and places
Chief Medical Officer; Medical Doctors; Paramedic (field rescue); Chemist; Geneticist; Virologist. Areas: Medbay Lobby, Medbay Treatment Center, Operating Rooms, Cryogenics, Morgue, Chemistry, Pharmacy, Virology, Genetics Lab, Cloning Lab, Patient Rooms, Medical Cold Room.

## Damage types (`code/__DEFINES/combat.dm`)
Brute, Burn, Toxin, Oxygen (suffocation), Clone (cellular), Stamina, Brain.
- Health thresholds: 0 is crit, -40 is full crit, -100 is death.
- Oxygen loss usually means bad air or a breach; burn means fire or electricity; brute means weapons or explosions.

## Finding the hurt: crew monitor
- Crew wear a jumpsuit with **suit sensors**: Off, Living (alive or dead only), Vitals (health), Coordinates (health plus position). The **crew monitoring console** shows those that report. Not everyone has sensors on.
- Dead crew show as dead on the monitor; report location to medbay on the medical radio channel.

## Revival
- **Defibrillator**: shocks a recently dead body back; limit is 15 minutes after death (`DEFIB_TIME_LIMIT`). Needs the body healed enough.
- **Cloning**: cloning pod plus a cloning computer; needs a DNA scan and a living record, consumes synthflesh. Experimental pods can use odd brains. Clones may carry cellular damage.
- **Cryo**: cryo tubes with cryoxadone/clonexadone treat damage in cold.
- **Surgery** at the operating table (operating computer shows vitals).

## Chemistry at a glance (reagents that exist)
Healing: bicaridine (brute), kelotane (burn), antitoxin (toxin), dexalin (oxygen), tricordrazine, omnizine, salglu solution, styptic powder, silver sulfadiazine, synthflesh, epinephrine (crit), atropine, charcoal, salbutamol, mannitol (brain), mutadone. Poisons and drugs also exist (morphine, amphetamine, many toxins): chemists make them on request; unusual orders are suspicious.

## Sickness
Virologists handle diseases. Yellow (Medical) security level means a biological threat; quarantine, masks, and keeping crew out of infected areas are the right response.
