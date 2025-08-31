#!/bin/bash

# run-scenario.sh - Run a specific test scenario

# Display usage information
if [ -z "$1" ]; then
    echo "Usage: ./run-scenario.sh [smoke|load|stress|spike|soak]"
    echo ""
    echo "Available scenarios:"
    echo "  smoke  - Quick test with 1 user for 30 seconds"
    echo "  load   - Gradual ramp-up to 10 users for 5 minutes"
    echo "  stress - Scale up to 100 users to find breaking points"
    echo "  spike  - Sudden traffic spike simulation"
    echo "  soak   - Long-running test with 5 users for 30 minutes"
    echo ""
    echo "Example: ./run-scenario.sh smoke"
    exit 1
fi

SCENARIO=$1

# Validate scenario
valid_scenarios=("smoke" "load" "stress" "spike" "soak")
if [[ ! " ${valid_scenarios[@]} " =~ " ${SCENARIO} " ]]; then
    echo "❌ Error: Invalid scenario '$SCENARIO'"
    echo "Valid scenarios: ${valid_scenarios[*]}"
    exit 1
fi

# Check if .env file exists and load it
if [ -f ".env" ]; then
    echo "Loading configuration from .env..."
    export $(grep -v '^#' .env | xargs)
else
    echo "⚠️  Warning: .env file not found. Using default configuration."
    echo "   Run ./setup.sh to create a configuration file."
fi

# Validate configuration
echo "Validating configuration..."
if [ -z "$TARGET_API_URL" ] || [ "$TARGET_API_URL" = "https://api.example.com/api/v1/endpoint" ]; then
    echo "❌ Error: TARGET_API_URL not configured properly"
    echo "Please run ./validate-config.sh to check your configuration"
    exit 1
fi

echo ""
echo "🚀 Running $SCENARIO test scenario"
echo "=================================="
echo "Target API: $TARGET_API_URL"
echo "Authentication: $([ -n "$API_AUTH_TOKEN" ] && echo "Enabled" || echo "Disabled")"
echo ""

# Create results directory
mkdir -p results

# Run the test
echo "Starting test..."
docker-compose run --rm \
    -e SCENARIO=$SCENARIO \
    -e TARGET_API_URL="$TARGET_API_URL" \
    -e API_AUTH_TOKEN="$API_AUTH_TOKEN" \
    k6

# Check if the test was successful
if [ $? -eq 0 ]; then
    echo ""
    echo "✅ Test completed successfully!"
    echo "📊 Results saved to results directory"
else
    echo ""
    echo "❌ Test failed. Check the output above for details."
    echo "💡 Try running ./validate-config.sh to check your configuration"
    exit 1
fi
