name: station_basics
description: Read first. Departments, every job, who heads what, chain of command, what access means, how to identify a person's job.
---
# Station basics

## Departments (from `DEPARTMENT_*` defines)
Command, Civilian, Service, Cargo, Science, Engineering, Medical, Security, Silicon (you), plus VIP and Misc. The crew manifest lists them in this order: Command, Security, Engineering, Medical, Science, Cargo, Service, Civilian, Silicon.

## Jobs and who they answer to
- **Command**: Captain (answers to CentCom and Space Law; has all access).
- **Head of Personnel (HoP)**: answers to the Captain. Runs Service and Cargo staff and hands out ID access changes. Second in command.
- **Security** (head: Head of Security): Warden, Detective, Security Officer (alternate titles Medical/Engineering/Supply/Science Security Officer), Brig Physician. Deputy exists with 0 slots (HoS can deputize crew).
- **Engineering** (head: Chief Engineer): Station Engineer, Atmospheric Technician.
- **Medical** (head: Chief Medical Officer): Medical Doctor, Paramedic, Chemist, Geneticist, Virologist. Psychiatrist is a gimmick job.
- **Science** (head: Research Director): Scientist, Roboticist, Exploration Crew.
- **Cargo** (head: Quartermaster, who answers to the HoP): Cargo Technician, Shaft Miner.
- **Service** (head: HoP): Bartender, Botanist, Cook (Chef), Janitor, Clown, Mime, Curator, Lawyer, Chaplain. Gimmick jobs: Barber, Stage Magician, VIP.
- **Assistant**: no department, answers to everyone. **Prisoner**: serves a sentence, answers to security.
- **Silicon**: AI (you; answers to your laws), Cyborg (answers to its laws and the AI), Positronic Brain.
- Heads in the Command department group: Captain, HoP, CE, CMO, RD, HoS. The Quartermaster is a cargo head only (not in the Command group).

## Chain of command (convention plus code)
Captain, then the heads (each runs their department), then department staff. The "department_head" field on each job says who may demote it. Your laws override any human order.

## Access
- Each ID card holds a list of numeric access codes (`ACCESS_*`). A door, console or locker opens if the ID has any required code. Examples: `ACCESS_SECURITY` equipment and records, `ACCESS_BRIG` cells, `ACCESS_ARMORY`, `ACCESS_MEDICAL`, `ACCESS_ENGINE`, `ACCESS_ENGINE_EQUIP` (APCs), `ACCESS_ATMOSPHERICS`, `ACCESS_RD`, `ACCESS_CE`, `ACCESS_CMO`, `ACCESS_HOS`, `ACCESS_HOP`, `ACCESS_HEADS` (bridge), `ACCESS_CAPTAIN`, `ACCESS_AI_UPLOAD`, `ACCESS_MAINT_TUNNELS`, `ACCESS_EXTERNAL_AIRLOCKS`, `ACCESS_CHANGE_IDS` (ID console).
- Doors with `red_alert_access` lift all access requirements at security level red or higher.
- Low population: "skeleton access" temporarily grants cover access (for example medbay or engineering doors) when a department has no staff. It ends when someone reports for duty or the crew grows to 10.
- The ID console (identification console) changes jobs and access. It needs `ACCESS_CHANGE_IDS` (the HoP has it; whether others do depends on the ID).

## Telling who someone is
- Their worn ID shows name and assignment; a human's face may be hidden by a mask, in which case they show as "Unknown".
- The crew manifest (via the data/records consoles) lists everyone by job, as set at spawn or by the ID console.
- Uniforms and department radio headsets are strong hints but are not proof; antagonists can steal or forge IDs (convention).
- Silicons show as AI or Cyborg and have no ID.
