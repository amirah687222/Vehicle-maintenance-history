# Vehicle Maintenance History Platform

A comprehensive blockchain-based vehicle service record platform that tracks maintenance history, recalls, and ownership transfers for used car buyers. Built on the Stacks blockchain using Clarity smart contracts.

## Overview

The Vehicle Maintenance History Platform provides a transparent and immutable record-keeping system for vehicle maintenance, service history, and ownership changes. This platform helps used car buyers make informed decisions by providing verified vehicle history data.

## Features

### Core Functionality

- **Service History Recording**: Track all maintenance and repair activities with timestamps and mileage
- **Recall Management**: Monitor and record vehicle recalls and their resolution status
- **Mileage Verification**: Maintain accurate odometer readings to prevent fraud
- **Ownership Transfers**: Record and verify vehicle ownership changes
- **Condition Reports**: Generate comprehensive vehicle condition assessments

## Smart Contract: maintenance-tracker

The `maintenance-tracker` contract manages all vehicle-related data and operations.

### Key Capabilities

1. **Vehicle Registration**: Register vehicles with VIN and initial mileage
2. **Service Records**: Add and query maintenance history
3. **Recall Tracking**: Record recalls and mark them as resolved
4. **Mileage Updates**: Update and verify odometer readings
5. **Ownership Management**: Transfer vehicle ownership between parties
6. **Condition Reporting**: Generate and store vehicle condition assessments

## Data Structures

### Vehicle Record
- VIN (Vehicle Identification Number)
- Current owner
- Current mileage
- Registration timestamp
- Active status

### Service Entry
- Service type and description
- Timestamp and mileage at service
- Service provider information
- Cost and warranty details

### Recall Information
- Recall ID and description
- Issue date and severity
- Resolution status and date

## Use Cases

### For Buyers
- Verify complete vehicle history before purchase
- Check for outstanding recalls
- Validate mileage accuracy
- Review maintenance frequency and quality

### For Sellers
- Demonstrate vehicle care and maintenance
- Provide transparent history to increase buyer confidence
- Prove recall resolution

### For Service Providers
- Record services performed
- Build service history reputation
- Provide warranty tracking

## Technical Architecture

Built with:
- **Blockchain**: Stacks blockchain
- **Smart Contract Language**: Clarity
- **Development Framework**: Clarinet

## Getting Started

### Prerequisites
- Clarinet installed
- Node.js and npm
- Stacks wallet for interactions

### Installation

```bash
# Clone the repository
git clone [repository-url]

# Navigate to project directory
cd Vehicle-maintenance-history

# Install dependencies
npm install

# Check contracts
clarinet check

# Run tests
npm test
```

## Contract Interaction

### Register a Vehicle
```clarity
(contract-call? .maintenance-tracker register-vehicle "VIN123456789" u50000)
```

### Add Service Record
```clarity
(contract-call? .maintenance-tracker add-service-record "VIN123456789" "Oil Change" u52000)
```

### Transfer Ownership
```clarity
(contract-call? .maintenance-tracker transfer-ownership "VIN123456789" 'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG)
```

## Security Considerations

- Only vehicle owners can add service records
- Mileage can only increase (prevents rollback fraud)
- Ownership transfers require verification
- All data is immutable once recorded

## Future Enhancements

- Integration with OBD-II devices for automatic mileage updates
- Multi-signature requirements for high-value transfers
- Insurance company integration
- Accident history tracking
- Parts replacement tracking

## License

MIT License

## Contributing

Contributions are welcome! Please submit pull requests or open issues for bugs and feature requests.

## Contact

For questions and support, please open an issue in the repository.
