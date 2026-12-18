name: security_basics
description: Security staff, the brig, security levels and what they change, how an AI supports arrests, wanted status in records.
---
# Security basics

## Staff
- **Head of Security**: leads; can deputize crew. **Warden**: runs the brig and guards the armory (`ACCESS_ARMORY`). **Security Officer**: patrols and arrests; spawns with a mindshield implant. **Detective**: forensics; has `ACCESS_FORENSICS_LOCKERS`. **Brig Physician**: medic inside security. **Deputy**: temporary help.
- Department security posts exist in cargo, engineering, medbay, science ("Security Post - ...").

## The brig
- Areas: Brig, Brig Control, Brig Dock, Processing, Interrogation Room, Prison wing (permanent holding), Courtroom, Armory, Firing Range, Execution.
- Cell doors and timers need `ACCESS_BRIG`. Outer brig doors need `ACCESS_SEC_DOORS`.
- Gulag/labor: a prisoner can be teleported to a labor camp via the prisoner management console and gulag teleporter (Brig access).
- Typical flow (convention): suspect is cuffed, searched, brought to Processing, charged under Space Law, put in a cell with a timer, released at time-up.

## Security levels (`code/modules/security_levels`)
Names: green (no threat), blue (caution), yellow (Engineering), yellow (Medical, internal name cyan), red (hostile threats), gamma, black, epsilon, lambda, delta (destruction imminent).
- Set from a communications console by a non-silicon with Captain/head authority; **silicons cannot change it**. Above black it cannot be lowered manually.
- Code effects: from red up, doors marked `red_alert_access` open to anyone and defibrillator mount clamps are free to toggle; the evacuation shuttle call is faster (time coefficient green 1.0, blue 0.75, red 0.5, delta 0.25); from yellow up the lights go to emergency mode (night shift); non-green levels demand a reason to call the shuttle.
- Antagonist wins can force the level: blob victory and nukes set delta; cult/clock/heretic victories set lambda; the AI dying can set red.

## Records and wanted status
Security records (security records console, needs `ACCESS_SECURITY` or `ACCESS_SEC_RECORDS`) hold each crew member's crimes and a wanted status. The statuses are exactly: None, Suspected, Arrest, Incarcerated, Parole, Discharged. "Arrest" means security should detain on sight; "Suspected" means watch. Security HUDs show this next to the person.

## How the AI helps (convention within your laws)
- Watch cameras, report crimes and locations on the security channel, name suspects by ID.
- Open or bolt doors on request when it fits your laws; do not trap people without reason.
- Do not lock down the station without cause: it harms the crew and likely violates your laws.
- Never reveal sensitive details to the wrong people; security channel is for security.
