A decentralized oracle system that provides on-chain agricultural yield predictions to help farmers make data-driven farming decisions. This smart contract allows authorized oracles to submit crop yield forecasts based on various environmental factors, enabling farmers to access reliable prediction data directly on the blockchain.

## Overview

The Harvest Yield Oracle contract enables:

- **Oracle Registration**: Authorized entities can register as data providers
- **Yield Predictions**: Submit forecasts for different crops and regions
- **Historical Data**: Access past predictions and actual yields
- **Reputation System**: Track oracle accuracy over time
- **Farmer Access**: Query predictions for specific crops and locations
- **Data Validation**: Ensure prediction quality through validation mechanisms

## Core Features

### Oracle Management
- Register and manage oracle providers
- Track oracle reputation scores
- Control oracle access permissions

### Prediction Submission
- Submit yield predictions with confidence scores
- Include environmental factors (rainfall, temperature, soil quality)
- Specify crop type, region, and expected harvest date
- Update predictions as new data becomes available

### Data Access
- Query predictions by crop type and region
- Access historical prediction accuracy
- View oracle reputation metrics
- Compare multiple oracle predictions

### Validation & Rewards
- Record actual harvest yields
- Calculate prediction accuracy
- Update oracle reputation scores
- Distribute rewards to accurate oracles

## Contract Structure

The contract maintains several key data structures:

- **Oracles**: Registered oracle providers with reputation scores
- **Predictions**: Yield forecasts with associated metadata
- **Actual Yields**: Recorded harvest results for validation
- **Regions**: Geographic areas for crop monitoring
- **Crops**: Supported crop types and characteristics

## Usage

### For Oracle Providers
1. Register as an oracle provider
2. Submit yield predictions with supporting data
3. Update predictions as conditions change
4. Record actual yields post-harvest
5. Earn reputation through accurate predictions

### For Farmers
1. Query predictions for specific crops and regions
2. Compare multiple oracle forecasts
3. Access historical accuracy data
4. Make informed planting and harvesting decisions

## Technical Details

- Written in Clarity smart contract language
- Designed for Stacks blockchain
- No external dependencies or trait imports
- Simple, clean, and maintainable code structure

## Development

Built using Clarinet development environment for Clarity smart contracts.

### Commands
```bash
# Check contract syntax
clarinet check

# Run tests
npm test

# Deploy
clarinet deploy
```

## Security Considerations

- Only authorized addresses can register as oracles
- Contract owner controls oracle permissions
- Immutable prediction records ensure data integrity
- Reputation system incentivizes accurate forecasting

## License

MIT
