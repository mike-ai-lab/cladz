# REVISED BURGER PATTERN LOGIC DOCUMENTATION

## Overview

The burger pattern script has been modified to implement a new logic that ensures patty pieces remain exactly 300mm while avoiding decimal dimensions in all pieces.

## Original vs. Revised Logic

### Original Logic (REPLACED)
- Identified pieces labeled as "patty" (600mm width)
- Cut them into two pieces, each initially 300mm
- **Subtracted** the 3mm spacer (1.5mm from each piece)
- Result: Two pieces slightly less than 300mm (298.5mm each)

### Revised Logic (NEW)
- The two pieces labeled as "patty" must remain **exactly 300mm** each
- The spacer gap is **NOT** subtracted from the 300mm "patty" pieces
- Instead, the spacer distance is **added** to the "bun" pieces
- Result: Clean, whole number dimensions throughout

## New Pattern Structure

```
Bun (above)    - 610mm pieces (covers 2×300mm + 10mm spacer)
Spacer         - 10mm gap
Patty          - 300mm (EXACTLY)
Patty          - 300mm (EXACTLY)
Spacer         - 10mm gap
Bun (below)    - 610mm pieces (covers 2×300mm + 10mm spacer)
```

## Key Changes

### 1. Patty Piece Dimensions
- **Before**: ~298.5mm (300mm - 1.5mm spacer)
- **After**: Exactly 300mm (no subtraction)

### 2. Bun Piece Dimensions
- **Before**: 600mm
- **After**: 610mm (600mm + 10mm spacer allowance)

### 3. Spacer Handling
- **Before**: Subtracted from patty pieces
- **After**: Added to bun pieces

### 4. Decimal Avoidance
- All final dimensions are whole numbers
- 610mm bun pieces instead of 600.3mm
- 300mm patty pieces (exact)
- 10mm spacer (adjustable)

## Files Modified

### 1. `burger_pattern_preset.rb`
- Updated pattern generation logic
- Changed from 600mm/300mm to 610mm/300mm cycling
- Added spacer calculation to bun length
- Updated dialog messages to reflect new logic

### 2. `revised_patty_cutter.rb` (NEW FILE)
- Completely new cutting logic
- Targets 610mm "bun" pieces instead of 600mm
- Cuts into exactly 300mm patty pieces
- Maintains 10mm spacer gap without subtracting from patties

## Technical Implementation

### Pattern Generation
```ruby
spacer_distance = 10.0  # 10mm total spacer (adjustable)
patty_length = 300.0    # Exactly 300mm (non-negotiable)
bun_length = (2 * patty_length) + spacer_distance  # 610mm

# Pattern lengths: "0.61;0.3" (610mm bun, 300mm patty)
```

### Cutting Logic
```ruby
# Calculate exact 300mm pieces with spacer
patty_width_su = 300.0 * unit_conversion  # Exactly 300mm in SketchUp units

# Position pieces with spacer between them
left_start = bounds.min.x
left_end = left_start + patty_width_su

right_start = left_end + spacer_distance_su
right_end = right_start + patty_width_su
```

## Benefits

1. **Exact Dimensions**: Patty pieces are precisely 300mm
2. **No Decimals**: All dimensions are clean whole numbers
3. **Flexible Spacer**: Spacer distance can be adjusted to maintain whole numbers
4. **Clear Logic**: Spacer is added to covering pieces, not subtracted from target pieces
5. **Scalable**: Can use 6100mm instead of 610mm for larger projects

## Usage

### For Pattern Generation
1. Use "🍔 Burger Pattern (Preset)" menu item
2. Select a face to apply the pattern
3. Choose Preview or Commit
4. Pattern will use 610mm bun pieces and 300mm patty pieces

### For Cutting Existing Pieces
1. Use "🍔 Revised Patty Cutter" menu item
2. Select 610mm width pieces (bun pieces)
3. Script will cut them into exactly 300mm patty pieces
4. 10mm spacer gap maintained without affecting patty dimensions

## Verification

The script includes verification messages:
```
REVISED CUTTER: Left patty piece: 300.0mm (target: 300mm)
REVISED CUTTER: Right patty piece: 300.0mm (target: 300mm)
```

## Adjustable Parameters

### Spacer Distance
Can be modified to maintain whole numbers:
- 10mm spacer → 610mm bun pieces
- 20mm spacer → 620mm bun pieces
- 100mm spacer → 700mm bun pieces

### Example for Large Projects
```ruby
spacer_distance = 100.0  # 100mm spacer
bun_length = 700.0       # 700mm bun pieces
# Result: 700mm bun, 300mm patties (all whole numbers)
```

## Backward Compatibility

- Original files remain unchanged
- New logic is in separate files
- Both systems can coexist
- Clear naming distinguishes revised versions

## Testing

Use the test functions to verify targeting:
- "🍔 Test Bun ID" - Highlights 610mm pieces that would be processed
- Visual confirmation before cutting
- Orange highlighting for bun pieces

This revised logic ensures all piece dimensions are clean, whole numbers while maintaining the exact 300mm requirement for patty pieces.