# Fitness Motivation Depreciation Engine

A comprehensive blockchain-based system that quantifies the exponential decay of New Year's resolution enthusiasm measured against gym membership utilization rates.

## Overview

The Fitness Motivation Depreciation Engine is a satirical yet functional smart contract system built on the Stacks blockchain using Clarity. This project humorously tracks the inevitable decline of fitness motivation over time, providing data-driven insights into the cyclical nature of exercise resolutions.

## Core Concept

This system operates on the principle that fitness motivation follows a predictable depreciation curve, much like asset depreciation in traditional finance. The engine tracks various metrics related to workout gear utilization, fitness app engagement, and the creative excuses humans generate to avoid exercise.

## Smart Contracts

### 1. Workout Gear Dust Accumulation Tracker (`workout-gear-dust-accumulation-tracker`)

This contract correlates the pristine condition of exercise equipment with the frequency of "I'll start tomorrow" declarations. Key features include:

- **Equipment Registration**: Users can register their workout equipment with initial condition metrics
- **Dust Accumulation Tracking**: Automated tracking of equipment usage (or lack thereof)
- **Condition Depreciation**: Mathematical models for equipment condition decay over time
- **Excuse Correlation**: Links between equipment condition and procrastination patterns

### 2. Fitness App Notification Dismissal Counter (`fitness-app-notification-dismissal-counter`)

This contract archives the creative excuses generated in response to "You haven't logged a workout this week" reminders. Features include:

- **Notification Tracking**: Logs all fitness app notifications and user responses
- **Excuse Categorization**: Classifies user excuses into various creative categories
- **Dismissal Patterns**: Analyzes patterns in notification dismissal behavior
- **Motivation Decay Metrics**: Quantifies the decline in user engagement over time

## Technical Architecture

### Blockchain Platform
- **Network**: Stacks Blockchain
- **Language**: Clarity
- **Framework**: Clarinet for development and testing

### Data Models

#### Equipment Data Structure
```
{
  equipment-id: uint,
  owner: principal,
  equipment-type: (string-ascii 50),
  purchase-date: uint,
  last-used: uint,
  condition-score: uint,
  dust-level: uint
}
```

#### Notification Data Structure
```
{
  notification-id: uint,
  user: principal,
  app-name: (string-ascii 50),
  notification-type: (string-ascii 100),
  dismissal-time: uint,
  excuse-category: (string-ascii 100),
  creativity-score: uint
}
```

## Key Features

### Motivation Depreciation Algorithm
The system employs a sophisticated algorithm that calculates motivation decay based on:
- Time since last workout
- Equipment usage frequency
- Excuse creativity level
- Seasonal factors (New Year boost, summer preparation spike)

### Gamification Elements
- **Procrastination Points**: Earn points for creative excuse generation
- **Dust Accumulation Levels**: Track how dusty your equipment becomes
- **Motivation Decay Visualizations**: Real-time charts of declining enthusiasm

### Analytics Dashboard
- Equipment utilization heatmaps
- Excuse creativity trends
- Motivation lifecycle tracking
- Comparative analysis with other users

## Installation and Setup

### Prerequisites
- Clarinet CLI installed
- Stacks wallet configured
- Basic understanding of Clarity smart contracts

### Development Setup
```bash
git clone <repository-url>
cd Fitness-Motivation-Depreciation-Engine
clarinet check
clarinet test
```

### Deployment
```bash
clarinet deploy --testnet
```

## Usage Examples

### Registering Workout Equipment
```clarity
(contract-call? .workout-gear-dust-accumulation-tracker 
  register-equipment 
  "Treadmill" 
  u1640995200) ;; Purchase timestamp
```

### Logging Fitness App Dismissal
```clarity
(contract-call? .fitness-app-notification-dismissal-counter 
  log-dismissal 
  "MyFitnessApp" 
  "Weekly Reminder" 
  "Too busy with Netflix")
```

## Motivation Decay Formulas

### Base Depreciation Rate
```
motivation(t) = initial_motivation * e^(-decay_rate * t)
```

### Equipment Dust Factor
```
dust_level(t) = base_dust + (usage_frequency_inverse * time_factor)
```

### Excuse Creativity Score
```
creativity_score = uniqueness_factor * humor_rating * plausibility_inverse
```

## Contributing

We welcome contributions that add more creative tracking mechanisms or improve the mathematical models for motivation decay. Please ensure all contributions maintain the humorous yet functional nature of the project.

### Development Guidelines
1. All smart contracts must be thoroughly tested
2. Maintain satirical tone while ensuring functional utility
3. Document any new depreciation algorithms
4. Ensure gas optimization for all contract functions

## Testing

The project includes comprehensive tests for:
- Equipment registration and tracking
- Notification dismissal logging
- Motivation decay calculations
- Edge cases and error handling

Run tests with:
```bash
clarinet test
```

## License

This project is licensed under the MIT License - because even our licensing should be as optimistic as New Year's resolutions.

## Disclaimer

This project is intended for educational and entertainment purposes. Any actual correlation between smart contract data and real fitness motivation is purely coincidental and should not be used as a substitute for actual exercise or professional fitness advice.

## Acknowledgments

- Inspired by countless abandoned gym memberships worldwide
- Dedicated to everyone who has ever promised to "start working out tomorrow"
- Special thanks to the creativity of human procrastination

---

*"The only thing that depreciates faster than workout motivation is the value of unused gym equipment." - Anonymous Fitness Philosopher*