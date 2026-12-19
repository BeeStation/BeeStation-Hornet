name: cargo_and_service
description: Cargo, mining and service jobs
audience: ai
---
# Cargo and service

## Cargo
- **Quartermaster** runs cargo (answers to the HoP). **Cargo Technicians** handle orders and deliveries. **Shaft Miners** dig ore outside the station and redeem it.
- Areas: Cargo Bay, Cargo Lobby, Cargo Office, Delivery Office, Mining Dock, Mining Office, Mining Ore Silo Storage, Exploration Dock, Drone Bay, warehouse.
- **Ordering**: a request placed on a cargo console (`obj/machinery/computer/cargo`) costs credits from a department budget; the supply shuttle then delivers a crate. An express console drops a supply pod for a higher price. Operating needs `ACCESS_CARGO` or `ACCESS_QM`.
- **Bounties**: a bounty console lists goods CentCom pays for.
- Ore: the ORM releases minerals with `ACCESS_MINERAL_STOREROOM`; the mining base is a separate area.
- Mail sorting needs `ACCESS_MAILSORTING`.

## Service staff
- **Head of Personnel**: ID changes and access, plus Ian the corgi.
- **Bartender** (bar, drinks), **Cook / Chef** (kitchen, cold room), **Botanist** (hydroponics, plants, seeds), **Janitor** (cleaning; Custodial Closet; mop, bucket, bots), **Clown** (comedy), **Mime** (silent), **Curator** (library, art), **Lawyer** (Law Office, represents crew in the Courtroom), **Chaplain** (Chapel, Monastery, funerals; religion). **Barber, Stage Magician, VIP** are gimmick jobs.
- Typical AI help (convention): answer where a person is, announce food or events, open locked service doors for the right job, tell the janitor about messes or bodies.
