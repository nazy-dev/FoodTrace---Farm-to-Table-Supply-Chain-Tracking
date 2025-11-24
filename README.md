# FoodTrace - Farm-to-Table Supply Chain Tracking

A blockchain-based food traceability system that ensures transparency, food safety, and quality assurance from farm to consumer through immutable supply chain records.

## Overview

FoodTrace enables producers, distributors, retailers, and consumers to track food products throughout their entire journey with complete transparency. Every checkpoint, quality inspection, and certification is permanently recorded on the blockchain, ensuring food safety and authenticity.

## Features

### Core Functionality
- **Producer Registration**: Farm and producer verification system
- **Batch Tracking**: Track food batches with unique identifiers
- **Supply Chain Checkpoints**: Record every stage from farm to table
- **Quality Inspections**: Document food safety tests and results
- **Certifications**: Organic, fair trade, and safety certifications
- **Temperature & Humidity Monitoring**: Cold chain compliance
- **Expiry Tracking**: Automatic expiration status checking
- **Recall Management**: Rapid identification and recall of contaminated batches
- **Origin Verification**: Transparent farm-to-table provenance

### Key Features
- ✅ Complete farm-to-table traceability
- ✅ Food safety compliance (FSMA, HACCP)
- ✅ Organic certification tracking
- ✅ Temperature and humidity logging
- ✅ Contamination detection and alerts
- ✅ Rapid recall capability
- ✅ Producer verification system
- ✅ Multi-party supply chain collaboration

## Contract Architecture

### Data Structures

#### Food Batches
Core product batch information:
- Producer principal and current holder
- Product name and category
- Quantity and unit (kg, lbs, boxes, etc.)
- Production and expiry dates
- Origin location (farm/facility)
- Status (harvested, in-transit, inspected, contaminated, recalled)
- Organic certification flag
- Creation timestamp

#### Supply Chain Checkpoints
Event records throughout the journey:
- Associated batch ID
- Handler principal
- Geographic location
- Checkpoint type (harvest, processing, storage, transport, retail)
- Optional temperature reading (cold chain)
- Optional humidity reading
- Notes (up to 256 characters)
- Timestamp

#### Batch Checkpoints
Links batches to their checkpoint history:
- Maps batch ID to list of checkpoint IDs (max 30)
- Maintains chronological order
- Enables complete journey reconstruction

#### Quality Inspections
Food safety test records:
- Inspector principal
- Pass/fail status
- Test results details
- Contaminants detected flag
- Inspection date

#### Certifications
Official certifications and compliance:
- Certification type (organic, fair trade, kosher, halal, etc.)
- Certifier principal
- Issue date and validity period
- Certificate hash for verification

#### Producer Profiles
Farm and producer information:
- Farm name and location
- Certifications list (up to 5)
- Total batches produced
- Verification status

#### Recalls
Food recall records:
- List of affected batch IDs (up to 20)
- Recall reason
- Severity level (low, medium, high, critical)
- Issuing authority
- Issue timestamp

## Public Functions

### Producer Management

#### `register-producer`
```clarity
(register-producer
  (farm-name (string-ascii 128))
  (location (string-ascii 128))
  (cert-list (list 5 (string-ascii 32))))
```
Register as a food producer. Producers must register before creating batches.

**Certifications Examples**:
- "USDA-Organic"
- "Fair-Trade"
- "Non-GMO"
- "Kosher"
- "Halal"

**Returns**: `(ok true)`

#### `verify-producer`
```clarity
(verify-producer (producer principal))
```
Verify a producer's legitimacy. **Owner-only function.**

**Returns**: `(ok true)`

### Batch Management

#### `create-batch`
```clarity
(create-batch
  (product-name (string-ascii 128))
  (category (string-ascii 32))
  (quantity uint)
  (unit (string-ascii 16))
  (expiry-days uint)
  (origin (string-ascii 128))
  (organic bool))
```
Create a new food batch. Only registered producers can create batches.

**Categories**:
- "Produce" (fruits, vegetables)
- "Dairy" (milk, cheese, yogurt)
- "Meat" (beef, pork, poultry)
- "Seafood" (fish, shellfish)
- "Grain" (wheat, rice, corn)
- "Beverage" (juice, coffee, tea)

**Units**: kg, lbs, tons, boxes, crates, liters, gallons

**Initial State**:
- Status: "harvested"
- Current holder: Producer
- Expiry date: Current block + expiry-days

**Returns**: `(ok batch-id)`

#### `update-batch-status`
```clarity
(update-batch-status
  (batch-id uint)
  (new-status (string-ascii 32)))
```
Update batch status. Only current holder can update.

**Common Status Values**:
- "harvested" - Initial state
- "processing" - Being processed/packaged
- "in-transit" - Being transported
- "inspected" - Passed quality inspection
- "stored" - In warehouse/storage
- "retail" - At retail location
- "contaminated" - Failed inspection
- "recalled" - Subject to recall

**Returns**: `(ok true)`

### Supply Chain Tracking

#### `add-checkpoint`
```clarity
(add-checkpoint
  (batch-id uint)
  (location (string-ascii 128))
  (checkpoint-type (string-ascii 32))
  (temperature (optional uint))
  (humidity (optional uint))
  (notes (string-ascii 256)))
```
Record a checkpoint in the batch's journey. Anyone can add checkpoints.

**Checkpoint Types**:
- "harvest" - Farm harvest
- "processing" - Processing facility
- "packaging" - Packaging facility
- "storage" - Warehouse/cold storage
- "transport" - In transit
- "inspection" - Quality check
- "retail" - Retail location
- "delivery" - Final delivery

**Temperature/Humidity**: Stored as uint for precision (e.g., 4.0°C → u40)

**Returns**: `(ok checkpoint-id)`

#### `transfer-custody`
```clarity
(transfer-custody
  (batch-id uint)
  (new-holder principal))
```
Transfer batch custody to another party. Only current holder can transfer.

**Validations**:
- Must be current holder
- Batch must not be expired

**Returns**: `(ok true)`

### Quality & Safety

#### `add-quality-inspection`
```clarity
(add-quality-inspection
  (batch-id uint)
  (inspection-id uint)
  (passed bool)
  (test-results (string-ascii 256))
  (contaminants bool))
```
Record a food safety inspection. Anyone can add inspections.

**Test Types**:
- Microbial testing (E. coli, Salmonella, Listeria)
- Pesticide residue analysis
- Heavy metal testing
- Allergen testing
- Nutritional analysis

**Effects**:
- If contaminants detected, status automatically set to "contaminated"

**Returns**: `(ok true)`

#### `add-certification`
```clarity
(add-certification
  (batch-id uint)
  (cert-type (string-ascii 32))
  (valid-days uint)
  (cert-hash (string-ascii 64)))
```
Add official certification to batch. **Owner-only function.**

**Certification Types**:
- "USDA-Organic"
- "Fair-Trade-Certified"
- "Non-GMO-Verified"
- "Kosher"
- "Halal"
- "GAP-Certified" (Good Agricultural Practices)
- "HACCP-Certified"

**Returns**: `(ok true)`

#### `issue-recall`
```clarity
(issue-recall
  (batch-ids (list 20 uint))
  (reason (string-ascii 256))
  (severity (string-ascii 16)))
```
Issue a food recall for contaminated batches. **Owner-only function.**

**Severity Levels**:
- "low" - Minor quality issues
- "medium" - Potential health concern
- "high" - Probable health risk
- "critical" - Immediate health danger

**Returns**: `(ok recall-id)`

## Read-Only Functions

### `get-batch`
Retrieve complete batch information including current status and holder.

### `get-checkpoint`
Retrieve specific checkpoint details including temperature and humidity.

### `get-batch-history`
Get list of all checkpoint IDs for a batch (max 30).

**Returns**: `(ok (list checkpoint-ids))`

### `get-inspection`
Retrieve quality inspection results by batch and inspection ID.

### `get-certification`
Get certification details for a batch and certification type.

### `get-producer-profile`
Retrieve producer information including certifications and verification status.

### `get-recall`
Get recall information including affected batches and severity.

### `is-batch-expired`
Check if batch has expired based on current block height.

**Returns**: `(ok bool)` - true if expired

### `get-platform-stats`
Get platform-wide statistics (total batches tracked).

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | `err-owner-only` | Action restricted to contract owner |
| u101 | `err-not-found` | Batch or resource not found |
| u102 | `err-unauthorized` | Caller not authorized |
| u103 | `err-expired` | Batch has expired |
| u104 | `err-contaminated` | Batch is contaminated |
| u105 | `err-invalid-quantity` | Quantity must be > 0 |

## Events

The contract emits events for all major actions:
- `producer-registered`: New producer registered
- `batch-created`: New food batch tracked
- `checkpoint-added`: Supply chain event recorded
- `custody-transferred`: Ownership changed
- `inspection-added`: Quality inspection recorded
- `certification-added`: Certification issued
- `recall-issued`: Food recall initiated
- `status-updated`: Batch status changed
- `producer-verified`: Producer verified

## Usage Examples

### Complete Farm-to-Table Journey

#### 1. Producer Registration & Batch Creation
```clarity
;; Register organic farm
(contract-call? .food-trace register-producer
  "Green Valley Organic Farm"
  "Salinas Valley, California"
  (list "USDA-Organic" "Fair-Trade" "Non-GMO"))

;; Owner verifies producer
(contract-call? .food-trace verify-producer 'SP-FARM-PRINCIPAL)

;; Create batch of organic lettuce
(contract-call? .food-trace create-batch
  "Organic Romaine Lettuce"
  "Produce"
  u5000      ;; 5000 kg
  "kg"
  u720       ;; ~5 days expiry
  "Green Valley Farm, Salinas, CA"
  true)      ;; Organic certified
```

#### 2. Harvest & Initial Processing
```clarity
;; Record harvest checkpoint
(contract-call? .food-trace add-checkpoint
  u1
  "Green Valley Farm - Field 7A"
  "harvest"
  (some u180)    ;; 18°C ambient temperature
  (some u65)     ;; 65% humidity
  "Harvest completed morning batch, Grade A quality")

;; Quality inspection at farm
(contract-call? .food-trace add-quality-inspection
  u1
  u1
  true           ;; Passed
  "Visual inspection passed. No signs of disease or pest damage."
  false)         ;; No contaminants
```

#### 3. Processing & Cold Chain
```clarity
;; Transfer to processing facility
(contract-call? .food-trace transfer-custody
  u1
  'SP-PROCESSING-FACILITY)

;; Processing checkpoint
(contract-call? .food-trace add-checkpoint
  u1
  "FreshPack Processing - Facility B"
  "processing"
  (some u40)     ;; 4°C cold processing
  (some u85)     ;; 85% humidity
  "Washed, sorted, packaged. 200 boxes prepared.")

;; Add organic certification
(contract-call? .food-trace add-certification
  u1
  "USDA-Organic"
  u720           ;; Valid for ~5 days
  "QmXy...abc")  ;; IPFS hash of certificate
```

#### 4. Distribution & Cold Storage
```clarity
;; Transfer to distributor
(contract-call? .food-trace transfer-custody
  u1
  'SP-DISTRIBUTOR)

;; Cold storage checkpoint
(contract-call? .food-trace add-checkpoint
  u1
  "CoolChain Distribution Center - Bay Area"
  "storage"
  (some u35)     ;; 3.5°C storage
  (some u90)     ;; 90% humidity
  "24-hour cold storage. Temp maintained.")

;; Microbial testing
(contract-call? .food-trace add-quality-inspection
  u1
  u2
  true
  "Microbial testing negative for E. coli, Salmonella, Listeria."
  false)
```

#### 5. Retail & Consumer Access
```clarity
;; Transfer to retailer
(contract-call? .food-trace transfer-custody
  u1
  'SP-ORGANIC-MARKET)

;; Final checkpoint
(contract-call? .food-trace add-checkpoint
  u1
  "Whole Earth Market - San Francisco"
  "retail"
  (some u38)     ;; 3.8°C retail display
  none           ;; No humidity tracking at retail
  "On shelf in produce section. Best by date: 2024-03-20")

;; Update status
(contract-call? .food-trace update-batch-status u1 "retail")

;; Consumer scans QR code to view complete journey
(contract-call? .food-trace get-batch u1)
(contract-call? .food-trace get-batch-history u1)
```

### Food Recall Scenario

```clarity
;; Contamination discovered in related batch
(contract-call? .food-trace add-quality-inspection
  u2
  u3
  false          ;; Failed inspection
  "E. coli O157:H7 detected in sample testing. Immediate recall required."
  true)          ;; Contaminants found

;; Status automatically set to "contaminated"

;; Issue recall for all related batches
(contract-call? .food-trace issue-recall
  (list u1 u2 u3 u4 u5)
  "E. coli contamination detected in irrigation water source. All batches from Field 7A affected. Remove from sale immediately."
  "critical")

;; All downstream parties notified
;; Batches can be identified and removed within hours
```

### Organic Certification Verification

```clarity
;; Consumer wants to verify organic claims
;; Scans QR code on product

;; Check batch details
(contract-call? .food-trace get-batch u1)
;; Returns: organic-certified: true

;; Verify certification
(contract-call? .food-trace get-certification u1 "USDA-Organic")
;; Returns: {certifier: ..., issued-at: ..., valid-until: ..., certificate-hash: "QmXy..."}

;; View complete farm-to-table journey
(contract-call? .food-trace get-batch-history u1)
;; Returns list of checkpoints showing complete provenance

;; Check producer
(contract-call? .food-trace get-producer-profile 'SP-FARM-PRINCIPAL)
;; Returns: {farm-name: "Green Valley Organic Farm", verified: true, ...}
```

## Food Safety Compliance

### FSMA (Food Safety Modernization Act)
✅ **Traceability Rule**: One-up, one-down tracking  
✅ **Records**: Immutable blockchain records  
✅ **Rapid Recall**: Quick lot identification  
✅ **Temperature Monitoring**: Cold chain documentation  

### HACCP (Hazard Analysis Critical Control Points)
✅ **Critical Control Points**: Recorded as checkpoints  
✅ **Monitoring**: Temperature and humidity tracking  
✅ **Documentation**: Permanent inspection records  
✅ **Corrective Actions**: Status updates and recalls  

### Organic Certification (USDA NOP)
✅ **Origin Verification**: Farm-to-table provenance  
✅ **Certification Tracking**: Valid certifications on-chain  
✅ **Audit Trail**: Complete handling history  
✅ **Third-Party Verification**: Certifier principal recorded  

## Temperature & Humidity Monitoring

### Encoding for Precision
```clarity
Temperature: Celsius × 10
Examples:
  4.0°C  → u40
  2.5°C  → u25
  -18°C  → Requires special handling

Humidity: Percentage × 10
Examples:
  85.0%  → u850
  92.5%  → u925
```

### Cold Chain Thresholds
```
Leafy Greens: 0-5°C (32-41°F)
Dairy Products: 0-4°C (32-39°F)
Fresh Meat: 0-2°C (32-36°F)
Frozen Foods: ≤-18°C (0°F)
```

### Example Cold Chain Monitoring
```clarity
Checkpoint 1: Farm Cold Room      → 4°C  ✓
Checkpoint 2: Refrigerated Truck  → 3°C  ✓
Checkpoint 3: Distribution Center → 8°C  ⚠️ Excursion!
Checkpoint 4: Retail Cold Case    → 4°C  ✓

Action: Report quality issue for temperature excursion
```

## Industry Applications

### Fresh Produce
- **Traceability**: Farm origin verification
- **Food Safety**: E. coli, Salmonella tracking
- **Organic Verification**: Certification tracking
- **Shelf Life**: Expiry date management

### Dairy Products
- **Cold Chain**: Temperature-controlled distribution
- **Pasteurization**: Processing verification
- **Allergen Info**: Lactose, casein tracking
- **Recall Speed**: Rapid lot identification

### Meat & Poultry
- **Source Verification**: Farm/ranch identification
- **USDA Inspection**: Inspection records
- **Temperature Critical**: Cold chain compliance
- **Antibiotic-Free**: Certification tracking

### Seafood
- **Catch Location**: GPS coordinates
- **Sustainability**: MSC, ASC certifications
- **Mercury Testing**: Lab results
- **Ice Temperature**: Cold chain critical

### Organic Products
- **USDA Organic**: Certification verification
- **Non-GMO**: Verification tracking
- **Fair Trade**: Ethical sourcing proof
- **Pesticide-Free**: Test results

## Security Considerations

### Custody Protection
✅ Only current holder can transfer custody  
✅ Cannot transfer expired batches  
✅ Complete custody chain recorded  

### Quality Control
✅ Anyone can report inspections (democratized)  
✅ Contamination automatically flags batch  
✅ Immutable inspection records  

### Recall Authority
✅ Only owner can issue recalls  
✅ Up to 20 batches per recall  
✅ Severity classification  

### Producer Verification
✅ Only owner can verify producers  
✅ Producers must register before creating batches  
✅ Verification status publicly visible  

## Integration Examples

### QR Code Consumer App
```javascript
// Consumer scans QR code on packaging
const batchId = parseQR(qrCode);

// Get complete journey
const batch = await contract.getBatch(batchId);
const history = await contract.getBatchHistory(batchId);

// Display timeline
const timeline = await Promise.all(
  history.map(id => contract.getCheckpoint(id))
);

// Show farm-to-table journey
displayJourney({
  origin: batch.originLocation,
  producer: batch.producer,
  organic: batch.organicCertified,
  checkpoints: timeline,
  currentStatus: batch.status
});
```

### IoT Sensor Integration
```javascript
// Temperature sensor in refrigerated truck
setInterval(async () => {
  const temp = await sensor.readTemperature();
  const humidity = await sensor.readHumidity();
  
  await contract.addCheckpoint(
    batchId,
    gpsLocation,
    "transport",
    Math.round(temp * 10),
    Math.round(humidity * 10),
    `Automated reading: ${temp}°C, ${humidity}%`
  );
}, 3600000); // Every hour
```

### Retailer Dashboard
```javascript
// Check for recalls
async function checkRecalls() {
  const inventory = await getInventory();
  
  for (const item of inventory) {
    const batch = await contract.getBatch(item.batchId);
    
    if (batch.status === "contaminated" || batch.status === "recalled") {
      alert(`RECALL: ${batch.productName} - Remove from shelves`);
      removeFromShelves(item.batchId);
    }
  }
}
```

## Future Enhancements

### High Priority
- [ ] Batch splitting (divide into smaller batches)
- [ ] Batch merging (combine batches)
- [ ] Automated expiry notifications
- [ ] Carbon footprint calculation
- [ ] Enhanced producer statistics

### Medium Priority
- [ ] Consumer reviews and ratings
- [ ] Nutrition information tracking
- [ ] Allergen warnings
- [ ] Recipe suggestions
- [ ] Waste tracking

### Long Term
- [ ] AI-powered quality prediction
- [ ] Blockchain-based payments
- [ ] Insurance integration
- [ ] Cross-border compliance
- [ ] Sustainability scoring

## Development

### Prerequisites
- Clarinet CLI
- Stacks blockchain node
- Understanding of food supply chains

### Testing
```bash
clarinet test
```

### Deployment
```bash
clarinet deploy
```

## Contributing

Contributions welcome! Priority areas:
- Food safety compliance features
- IoT integration examples
- Mobile app SDKs
- Industry-specific templates

## Resources

- [FDA FSMA](https://www.fda.gov/food/food-safety-modernization-act-fsma)
- [USDA Organic](https://www.usda.gov/topics/organic)
- [GS1 Food Standards](https://www.gs1.org/industries/food)
- [HACCP Guidelines](https://www.fda.gov/food/hazard-analysis-critical-control-point-haccp)

## License

MIT License

---

**Contract Version**: 1.0.0  
**Network**: Stacks Blockchain  
**Language**: Clarity  
**Purpose**: Food Safety & Supply Chain Transparency
