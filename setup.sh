#!/bin/bash

# setup.sh - Initial setup script for API Performance Testing

echo "🚀 API Performance Testing Setup"
echo "================================="

# Check if Docker is installed
if ! command -v docker &> /dev/null; then
    echo "❌ Error: Docker is not installed. Please install Docker and try again."
    exit 1
fi

# Check if Docker Compose is installed
if ! command -v docker-compose &> /dev/null; then
    echo "❌ Error: Docker Compose is not installed. Please install Docker Compose and try again."
    exit 1
fi

echo "✅ Docker and Docker Compose are installed"

# Check if .env file exists
if [ -f ".env" ]; then
    echo "⚠️  .env file already exists. Do you want to overwrite it? (y/N)"
    read -r response
    if [[ ! "$response" =~ ^[Yy]$ ]]; then
        echo "Skipping .env file creation..."
    else
        rm .env
        cp .env.example .env
        echo "✅ .env file created from template"
    fi
else
    cp .env.example .env
    echo "✅ .env file created from template"
fi

# Make all shell scripts executable
chmod +x *.sh
echo "✅ Made all shell scripts executable"

# Create results directory if it doesn't exist
mkdir -p results
echo "✅ Created results directory"

echo ""
echo "📝 Next Steps:"
echo "1. Edit the .env file with your configuration:"
echo "   nano .env"
echo ""
echo "2. Required configuration:"
echo "   - Set TARGET_API_URL to your API endpoint"
echo "   - Set secure passwords for INFLUXDB_ADMIN_PASSWORD and GRAFANA_ADMIN_PASSWORD"
echo "   - Optionally set API_AUTH_TOKEN if your API requires authentication"
echo ""
echo "3. Run your first test:"
echo "   ./run-scenario.sh smoke"
echo ""
echo "4. Run tests with visualization dashboard:"
echo "   ./run-with-dashboard.sh load"
echo ""
echo "⚡ Quick validation of your setup:"
echo "   To verify your API is accessible, you can run:"
echo "   curl -I \$TARGET_API_URL"
echo ""
echo "📚 For more information, see README.md"
echo ""
echo "Happy testing! 🎯"
