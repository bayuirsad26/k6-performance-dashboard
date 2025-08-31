#!/bin/bash

# validate-config.sh - Validates the configuration before running tests

echo "🔍 Validating Configuration"
echo "==========================="

# Load environment variables
if [ -f ".env" ]; then
    source .env
    echo "✅ .env file found and loaded"
else
    echo "❌ Error: .env file not found. Run ./setup.sh first."
    exit 1
fi

# Validation flag
ALL_VALID=true

# Check required variables
echo ""
echo "Checking required configuration..."

# Check TARGET_API_URL
if [ -z "$TARGET_API_URL" ] || [ "$TARGET_API_URL" = "https://api.example.com/api/v1/endpoint" ]; then
    echo "❌ TARGET_API_URL is not set or still using example value"
    echo "   Please set your actual API endpoint in .env file"
    ALL_VALID=false
else
    echo "✅ TARGET_API_URL is set: $TARGET_API_URL"
    
    # Test if URL is reachable
    echo "   Testing API connectivity..."
    if curl -s --head --connect-timeout 10 "$TARGET_API_URL" >/dev/null 2>&1; then
        echo "   ✅ API endpoint is reachable"
    else
        echo "   ⚠️  Warning: API endpoint may not be reachable (check network/VPN)"
    fi
fi

# Check passwords
if [ -z "$INFLUXDB_ADMIN_PASSWORD" ] || [ "$INFLUXDB_ADMIN_PASSWORD" = "your_secure_password_here" ]; then
    echo "❌ INFLUXDB_ADMIN_PASSWORD is not set or still using example value"
    echo "   Please set a secure password in .env file"
    ALL_VALID=false
else
    echo "✅ INFLUXDB_ADMIN_PASSWORD is set"
fi

if [ -z "$GRAFANA_ADMIN_PASSWORD" ] || [ "$GRAFANA_ADMIN_PASSWORD" = "your_secure_password_here" ]; then
    echo "❌ GRAFANA_ADMIN_PASSWORD is not set or still using example value"
    echo "   Please set a secure password in .env file"
    ALL_VALID=false
else
    echo "✅ GRAFANA_ADMIN_PASSWORD is set"
fi

# Check optional variables
echo ""
echo "Checking optional configuration..."

if [ -n "$API_AUTH_TOKEN" ] && [ "$API_AUTH_TOKEN" != "your_api_token_here" ]; then
    echo "✅ API_AUTH_TOKEN is set (will be used for authentication)"
else
    echo "ℹ️  API_AUTH_TOKEN not set (tests will run without authentication)"
fi

# Check Docker services
echo ""
echo "Checking Docker environment..."

if docker info >/dev/null 2>&1; then
    echo "✅ Docker daemon is running"
else
    echo "❌ Docker daemon is not running. Please start Docker."
    ALL_VALID=false
fi

# Check if ports are available
echo ""
echo "Checking port availability..."

check_port() {
    local port=$1
    local service=$2
    
    if lsof -i:$port >/dev/null 2>&1; then
        echo "⚠️  Warning: Port $port is already in use (needed for $service)"
        echo "   You may need to stop other services or change port configuration"
    else
        echo "✅ Port $port is available for $service"
    fi
}

check_port 3000 "Grafana"
check_port 8086 "InfluxDB"

# Check if test files exist
echo ""
echo "Checking test files..."

if [ -f "tests/api-test.js" ]; then
    echo "✅ Test script found: tests/api-test.js"
else
    echo "❌ Test script not found: tests/api-test.js"
    ALL_VALID=false
fi

if [ -f "docker-compose.yml" ]; then
    echo "✅ Docker Compose file found"
else
    echo "❌ docker-compose.yml not found"
    ALL_VALID=false
fi

# Summary
echo ""
echo "🎯 Validation Summary"
echo "===================="

if [ "$ALL_VALID" = true ]; then
    echo "✅ All required configuration is valid!"
    echo ""
    echo "You can now run tests:"
    echo "• Quick smoke test: ./run-scenario.sh smoke"
    echo "• Full load test with dashboard: ./run-with-dashboard.sh load"
    echo ""
    echo "Available test scenarios: smoke, load, stress, spike, soak"
else
    echo "❌ Configuration issues found. Please fix the errors above before running tests."
    echo ""
    echo "💡 Tips:"
    echo "• Edit .env file: nano .env"
    echo "• Check README.md for detailed configuration guide"
    echo "• Run ./setup.sh if you need to recreate configuration files"
    exit 1
fi
