# Blockchain-Based Public Sidewalk and Pedestrian Infrastructure

A comprehensive smart contract system for managing public sidewalk and pedestrian infrastructure maintenance, repairs, and accessibility improvements using Clarity blockchain technology.

## System Overview

This system consists of five interconnected smart contracts that manage different aspects of pedestrian infrastructure:

### 1. Sidewalk Repair Coordination Contract (`sidewalk-repair.clar`)
- Manages repair requests for cracked, uneven, and damaged sidewalk sections
- Tracks repair status, priority levels, and completion
- Handles contractor assignments and payment processing
- Maintains repair history and quality assessments

### 2. Crosswalk Maintenance Contract (`crosswalk-maintenance.clar`)
- Coordinates repainting and maintenance of pedestrian crossing markings
- Schedules regular maintenance cycles
- Tracks paint quality and visibility ratings
- Manages maintenance crew assignments

### 3. Pedestrian Signal Management Contract (`pedestrian-signals.clar`)
- Maintains walk signals and audible crossing signals
- Ensures ADA compliance for disabled pedestrians
- Tracks signal functionality and repair needs
- Manages emergency signal repairs

### 4. Sidewalk Snow Removal Contract (`snow-removal.clar`)
- Coordinates clearing of sidewalks and pedestrian paths during winter storms
- Manages snow removal crew assignments
- Tracks completion status and quality
- Handles priority routing for accessibility

### 5. Accessibility Ramp Installation Contract (`accessibility-ramps.clar`)
- Manages installation and maintenance of ADA-compliant curb ramps
- Tracks compliance status and inspection results
- Coordinates with city planning and accessibility boards
- Maintains installation and maintenance schedules

## Key Features

- **Decentralized Management**: Each contract operates independently while maintaining data integrity
- **Transparency**: All maintenance activities are recorded on the blockchain
- **Accountability**: Contractor performance and completion tracking
- **Priority System**: Emergency and accessibility-focused prioritization
- **Quality Assurance**: Built-in quality tracking and assessment mechanisms
- **ADA Compliance**: Specific focus on accessibility requirements

## Data Structures

### Common Data Types
- Location coordinates and address mapping
- Priority levels (emergency, high, medium, low)
- Status tracking (pending, in-progress, completed, verified)
- Contractor and crew management
- Quality assessment scores
- Timestamp tracking for all activities

### Contract-Specific Features
- **Repair Contract**: Damage assessment, material requirements, cost estimation
- **Crosswalk Contract**: Paint type tracking, visibility measurements, traffic coordination
- **Signal Contract**: Audio system management, timing configurations, emergency protocols
- **Snow Removal**: Weather integration, route optimization, equipment tracking
- **Ramp Contract**: ADA compliance verification, inspection scheduling, accessibility audits

## Installation and Setup

1. Install Clarinet CLI tool
2. Clone this repository
3. Run `clarinet check` to validate contracts
4. Run `npm test` to execute the test suite
5. Deploy contracts using `clarinet deploy`

## Testing

The system includes comprehensive tests using Vitest:
- Unit tests for each contract function
- Integration tests for cross-contract scenarios
- Edge case testing for error conditions
- Performance and gas optimization tests
