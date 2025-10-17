# GreenEnergy Smart Contract

## Overview
GreenEnergy is a blockchain-based platform for funding renewable energy installations. It enables project owners to raise capital for solar, wind, and other renewable energy projects while providing investors with transparent milestone tracking.

## Features
- **Stage-based Construction**: Projects divided into clear build stages
- **Clean Energy Focus**: Designed specifically for renewable energy installations
- **Investor Protection**: Automatic refunds if build stages aren't completed
- **Capacity Tracking**: Monitor funding progress toward capacity targets

## Key Functions

### `register-installation`
Register a new renewable energy installation project.

**Parameters:**
- `capacity-target` (uint): Total STX needed for installation
- `build-stages` (uint): Number of construction stages (1-10)
- `timeframe` (uint): Project completion deadline in blocks (max 52,560 blocks ≈ 1 year)

**Returns:** Installation ID

### `invest-in-installation`
Invest in a renewable energy project.

**Parameters:**
- `installation-id` (uint): ID of the installation
- `investment` (uint): Amount of STX to invest

### `complete-build-stage`
Mark a construction stage as complete (project owner only).

**Parameters:**
- `installation-id` (uint): ID of the installation

### `withdraw-project-funds`
Withdraw funds after completing all build stages (project owner only).

**Parameters:**
- `installation-id` (uint): ID of the installation

### `reclaim-investment`
Reclaim investment if build stages aren't completed or project becomes overdue.

**Parameters:**
- `installation-id` (uint): ID of the installation

## Installation Stages
- `STAGE-PLANNING (1)`: Active planning, accepting investments
- `STAGE-OPERATIONAL (2)`: All stages complete, installation operational
- `STAGE-DISCONTINUED (3)`: Project discontinued, refunds processed
- `STAGE-OVERDUE (4)`: Deadline expired

## Usage Example
```clarity
;; Register solar farm installation
(register-installation u1000000 u5 u20000)

;; Invest in the project
(invest-in-installation u0 u100000)

;; Complete construction stages
(complete-build-stage u0)

;; After all stages, withdraw funds
(withdraw-project-funds u0)
```

## Typical Build Stages
1. **Site Preparation**: Land clearing and infrastructure
2. **Foundation Work**: Mounting structures and electrical groundwork
3. **Equipment Installation**: Solar panels, wind turbines, or other equipment
4. **Grid Connection**: Electrical connections and testing
5. **Commissioning**: Final testing and certification

## Error Codes
- `ERR_INSTALLATION_NOT_FOUND (400)`: Installation doesn't exist
- `ERR_NOT_PROJECT_OWNER (403)`: Only project owner can perform action
- `ERR_STAGES_INCOMPLETE (404)`: All build stages must be completed
- `ERR_INVALID_CAPACITY (405)`: Capacity target must be greater than 0
- `ERR_INSTALLATION_OVERDUE (410)`: Project deadline expired

## Environmental Impact
This contract supports the following renewable energy types:
- Solar photovoltaic installations
- Wind turbine farms
- Hydroelectric projects
- Geothermal energy systems
- Biomass energy facilities

## Security Features
- Only project owner can complete stages and withdraw funds
- Investors can only reclaim their own investments
- Deadline enforcement prevents stalled projects
- All fund transfers validated before execution

## Investor Benefits
- Direct investment in clean energy
- Transparent milestone tracking
- Refund protection
- Supporting sustainable development goals