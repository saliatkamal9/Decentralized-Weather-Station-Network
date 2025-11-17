# Decentralized Weather Station Network Smart Contract

A robust Clarity smart contract for building a decentralized weather observation network on the Stacks blockchain. Register weather stations, submit real-time atmospheric data, and access verifiable weather records in a transparent, tamper-proof manner.

## Overview

This contract enables anyone to operate weather stations and contribute to a global, decentralized weather data network. All data is immutably stored on-chain, auditable, and accessible for climate monitoring, agricultural planning, research, and parametric insurance applications.

## Features

- **Station Registration**: Create weather stations with GPS coordinates and metadata
- **Data Submission**: Submit real-time readings (temperature, humidity, pressure, wind, precipitation)
- **Input Validation**: Strict bounds checking on all parameters to ensure data quality
- **Access Control**: Role-based permissions (station owners, contract admin)
- **Data Integrity**: Immutable, timestamped records of all submissions
- **Query Functions**: Retrieve station info and weather readings on-demand
- **Admin Controls**: Update temperature thresholds and manage network parameters

## Contract Data Structures

### Stations Map
\`\`\`
{
  station-id: uint,
  owner: principal,
  name: string,
  latitude: int (-90 to 90),
  longitude: int (-180 to 180),
  active: bool,
  created-at: uint,
  updated-at: uint
}
\`\`\`

### Weather Readings Map
\`\`\`
{
  station-id: uint,
  timestamp: uint,
  temperature: int,
  humidity: uint (0-100),
  pressure: uint,
  wind-speed: uint (0-500),
  precipitation: uint,
  recorded-by: principal
}
\`\`\`

## Public Functions

### `register-station(name, latitude, longitude) -> uint`
Register a new weather station. Returns the station ID on success.
- **Parameters**: Station name (64 chars max), latitude (-90 to 90), longitude (-180 to 180)
- **Returns**: Station ID (uint)
- **Access**: Anyone

### `submit-reading(station-id, temperature, humidity, pressure, wind-speed, precipitation) -> bool`
Submit a weather reading for a station.
- **Parameters**: 
  - Temperature: -50 to 60°C (configurable)
  - Humidity: 0-100%
  - Pressure: > 0
  - Wind Speed: 0-500 units
  - Precipitation: 0-1000 units
- **Access**: Station owner or contract admin

### `deactivate-station(station-id) -> bool`
Deactivate a station. Only the station owner can deactivate their station.
- **Access**: Station owner only

### `update-temp-thresholds(min-temp, max-temp) -> bool`
Update the acceptable temperature range for all stations.
- **Access**: Contract admin only

## Read-Only Functions

### `get-station(station-id) -> (optional station)`
Retrieve station details by ID.

### `get-latest-reading(station-id) -> (optional reading)`
Get the most recent weather reading for a station.

### `get-owner-stations(owner) -> { count: uint }`
Get the number of stations owned by a principal.

### `is-station-active(station-id) -> (result bool)`
Check if a station is currently active.

### `get-total-stations() -> uint`
Get the total number of registered stations.

## Error Codes

| Code | Meaning |
|------|---------|
| u100 | Unauthorized (insufficient permissions) |
| u101 | Invalid station ID |
| u102 | Invalid data (out of bounds parameters) |
| u103 | Duplicate station (ID already exists) |
| u104 | Not found |

## Deployment

1. **Deploy to Testnet**:
   \`\`\`
   clarinet contract publish weather-station
   \`\`\`

2. **Set Principal as Admin**: The contract deployer becomes the contract owner with admin privileges.

3. **Register Stations**: Call `register-station` to create weather stations.

4. **Submit Readings**: Call `submit-reading` with weather data.

## Usage Example

```clarity
;; Register a new station
(contract-call? .weather-station register-station
  "NYC Weather Tower"
  40  ;; latitude
  -74 ;; longitude
)
;; Returns: (ok 0)

;; Submit a reading
(contract-call? .weather-station submit-reading
  0           ;; station-id
  22          ;; temperature (22°C)
  65          ;; humidity (65%)
  1013        ;; pressure
  15          ;; wind-speed
  0           ;; precipitation
)
;; Returns: (ok true)

;; Query station info
(contract-call? .weather-station get-station 0)

;; Check if station is active
(contract-call? .weather-station is-station-active 0)
```

## Security Considerations

- **Input Validation**: All parameters are validated before storage to prevent invalid data
- **Access Control**: Only authorized users can submit data for their stations
- **Immutability**: Historical data cannot be modified or deleted
- **Rate Limiting**: Implement at the application layer if needed
- **Bounds Checking**: All numeric values checked against realistic ranges


## Gas Optimization

- Efficient map lookups with composite keys
- Pre-validation to avoid failed transactions
- Minimal state mutations per operation
- ~260 lines of well-optimized Clarity code


## Future Enhancements

- Reputation system for reliable stations
- Data aggregation and statistical functions
- Multi-signature station ownership
- Reading fees and rewards for quality data
- Geospatial querying (nearby stations)
