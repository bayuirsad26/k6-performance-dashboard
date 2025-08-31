# API Performance Testing with K6

## Overview

This project provides a containerized, configurable setup for performance testing any REST API using [k6](https://k6.io/), a modern load testing tool. The tests are designed to evaluate API performance under various load conditions, helping identify bottlenecks and ensure APIs can handle expected traffic.

## Table of Contents

- [Prerequisites](#prerequisites)
- [Quick Start](#quick-start)
- [Configuration](#configuration)
- [Project Structure](#project-structure)
- [Test Scenarios](#test-scenarios)
- [Running Tests](#running-tests)
- [Visualizing Results](#visualizing-results)
- [Customizing Tests](#customizing-tests)
- [Interpreting Results](#interpreting-results)
- [Integration with CI/CD](#integration-with-cicd)
- [Security](#security)
- [Troubleshooting](#troubleshooting)

## Prerequisites

- Docker and Docker Compose
- Basic understanding of API testing concepts
- Network access to the target API endpoints

## Quick Start

1. **Clone the repository**:
   ```bash
   git clone <this-repository>
   cd api-performance-testing
   ```

2. **Set up environment variables**:
   ```bash
   cp .env.example .env
   ```

3. **Edit `.env` file with your configuration**:
   ```bash
   nano .env  # or use your preferred editor
   ```

4. **Run a smoke test**:
   ```bash
   ./run-scenario.sh smoke
   ```

5. **Run with dashboard visualization**:
   ```bash
   ./run-with-dashboard.sh load
   ```

## Configuration

### Environment Variables

All configuration is done through environment variables defined in the `.env` file:

| Variable | Description | Required | Default |
|----------|-------------|----------|---------|
| `TARGET_API_URL` | The API endpoint to test | **Yes** | - |
| `API_AUTH_TOKEN` | Bearer token for API authentication | No | - |
| `INFLUXDB_ADMIN_USER` | InfluxDB admin username | No | admin |
| `INFLUXDB_ADMIN_PASSWORD` | InfluxDB admin password | **Yes** | - |
| `GRAFANA_ADMIN_USER` | Grafana admin username | No | admin |
| `GRAFANA_ADMIN_PASSWORD` | Grafana admin password | **Yes** | - |
| `DEFAULT_SCENARIO` | Default test scenario to run | No | smoke |

### Example Configuration

```bash
# Required - Set to your API endpoint
TARGET_API_URL=https://api.yourcompany.com/api/v1/users

# Optional - Add if your API requires authentication
API_AUTH_TOKEN=your_bearer_token_here

# Required - Set secure passwords
INFLUXDB_ADMIN_PASSWORD=secure_influx_password
GRAFANA_ADMIN_PASSWORD=secure_grafana_password
```

## Project Structure

```
api-performance-testing/
├── .env.example               # Environment variables template
├── .env                      # Your environment configuration (git-ignored)
├── .gitignore               # Git ignore file
├── docker-compose.yml       # Docker configuration
├── tests/
│   └── api-test.js         # Configurable performance test script
├── results/                # Directory where test results are stored (git-ignored)
├── grafana/                # Grafana dashboards and provisioning
│   ├── dashboards/
│   └── provisioning/
├── run-scenario.sh         # Helper script to run specific test scenarios
├── run-with-dashboard.sh   # Script to run tests with InfluxDB and Grafana
└── run-all-scenarios.sh    # Script to run all scenarios sequentially
```

## Test Scenarios

The test suite includes the following scenarios:

1. **Smoke Test** (`smoke`): Light testing with 1 virtual user for 30 seconds to verify API functionality
2. **Load Test** (`load`): Gradually increases to 10 concurrent users, maintains for 3 minutes, then ramps down
3. **Stress Test** (`stress`): Incrementally scales to 100 users to identify breaking points
4. **Spike Test** (`spike`): Suddenly increases to 100 users to simulate traffic spikes
5. **Soak Test** (`soak`): Maintains 5 users for 30 minutes to identify degradation over time

## Running Tests

### Prerequisites Check

Before running tests, ensure your `.env` file is properly configured:

```bash
# Check if required variables are set
grep -E "TARGET_API_URL|INFLUXDB_ADMIN_PASSWORD|GRAFANA_ADMIN_PASSWORD" .env
```

### Running a Single Scenario

```bash
./run-scenario.sh <scenario_name>
```

Available scenarios: `smoke`, `load`, `stress`, `spike`, `soak`

Example:
```bash
./run-scenario.sh smoke
```

### Running with Dashboard Visualization

```bash
./run-with-dashboard.sh <scenario_name>
```

This will:
- Start InfluxDB and Grafana services
- Run the specified test scenario
- Store results in InfluxDB for visualization
- Provide access to Grafana dashboard at http://localhost:3000

### Running All Scenarios

```bash
./run-all-scenarios.sh
```

This runs all scenarios sequentially and stores results for comparison.

## Visualizing Results

### Access Grafana Dashboard

1. Run tests with dashboard: `./run-with-dashboard.sh load`
2. Open http://localhost:3000 in your browser
3. Login with credentials from your `.env` file
4. Navigate to the K6 Performance Dashboard

### Key Metrics Visualization

The dashboard includes:
- **Virtual Users**: Current number of simulated users
- **Request Rate**: Requests per second
- **Response Time**: p95, p99, and median response times
- **Error Rate**: Percentage of failed requests
- **Request Phase Durations**: Breakdown of connection, sending, and receiving times
- **Success Rate**: Percentage of successful checks

## Customizing Tests

### Modifying Test Parameters

Edit `tests/api-test.js` to customize:

1. **Test Scenarios**: Modify the `scenarioConfigs` object
2. **Performance Thresholds**: Update the `thresholds` section in `options`
3. **Custom Checks**: Add specific validation logic in the `check()` function

### Example: Adding Custom Validation

```javascript
const checkResult = check(response, {
  "status is 200": (r) => r.status === 200,
  "response time < 500ms": (r) => r.timings.duration < 500,
  "has user data": (r) => {
    try {
      const body = JSON.parse(r.body);
      return body.users && Array.isArray(body.users);
    } catch (e) {
      return false;
    }
  },
});
```

### Adding New Test Scenarios

Add new scenarios to the `scenarioConfigs` object:

```javascript
const scenarioConfigs = {
  // ... existing scenarios
  custom: {
    executor: "ramping-vus",
    startVUs: 5,
    stages: [
      { duration: "2m", target: 20 },
      { duration: "5m", target: 20 },
      { duration: "2m", target: 0 },
    ],
    tags: { test_type: "custom" },
  },
};
```

## Security

### Environment Variables

- **Never commit `.env` files** to version control
- Use strong passwords for InfluxDB and Grafana
- Rotate API tokens regularly
- Use least-privilege access tokens for API testing

### Network Security

- Run tests from trusted networks
- Consider using VPN for testing internal APIs
- Monitor API rate limiting and respect limits

### Data Protection

- Test results may contain sensitive response data
- Results directory is git-ignored by default
- Clean up test data regularly

## Integration with CI/CD

### GitHub Actions Example

```yaml
name: API Performance Tests

on:
  schedule:
    - cron: "0 0 * * 1" # Weekly on Mondays
  workflow_dispatch:

jobs:
  performance-test:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v3
      
      - name: Create .env file
        run: |
          echo "TARGET_API_URL=${{ secrets.TARGET_API_URL }}" >> .env
          echo "API_AUTH_TOKEN=${{ secrets.API_AUTH_TOKEN }}" >> .env
          echo "INFLUXDB_ADMIN_PASSWORD=${{ secrets.INFLUXDB_PASSWORD }}" >> .env
          echo "GRAFANA_ADMIN_PASSWORD=${{ secrets.GRAFANA_PASSWORD }}" >> .env
      
      - name: Run Performance Tests
        run: ./run-scenario.sh load
```

### Required Secrets

Set these secrets in your CI/CD platform:
- `TARGET_API_URL`
- `API_AUTH_TOKEN` (if required)
- `INFLUXDB_PASSWORD`
- `GRAFANA_PASSWORD`

## Interpreting Results

### Key Metrics

1. **Response Time Percentiles**:
   - p95 < 500ms: Excellent
   - p95 500ms-1s: Good
   - p95 > 1s: Needs attention

2. **Error Rate**:
   - < 1%: Excellent
   - 1-5%: Acceptable for some scenarios
   - > 5%: Critical issue

3. **Throughput**:
   - Measure requests/second capacity
   - Monitor for degradation under load

### Performance Thresholds

Default thresholds are configured in the test script:

```javascript
thresholds: {
  http_req_duration: ['p(95)<850', 'p(99)<1500'],
  'http_req_duration{status:200}': ['avg<500'],
  http_req_failed: ['rate<0.01'],
  error_rate: ['rate<0.05'],
  successful_checks: ['rate>0.95'],
}
```

## Troubleshooting

### Common Issues

1. **Environment Variables Not Set**:
   ```bash
   ERROR: TARGET_API_URL environment variable is required
   ```
   **Solution**: Check your `.env` file configuration

2. **Docker Permission Issues**:
   ```bash
   ./run-scenario.sh: Permission denied
   ```
   **Solution**: Make scripts executable: `chmod +x *.sh`

3. **API Authentication Failures**:
   ```bash
   status is 200: false
   ```
   **Solution**: Verify `API_AUTH_TOKEN` in `.env` file

4. **Dashboard Not Loading**:
   - Check if services are running: `docker-compose ps`
   - View logs: `docker-compose logs grafana`
   - Verify port 3000 is available

### Getting Help

- [k6 Documentation](https://k6.io/docs/)
- [Grafana Documentation](https://grafana.com/docs/)
- [InfluxDB Documentation](https://docs.influxdata.com/influxdb/v1.8/)

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Test with your own API endpoints
5. Submit a pull request

## License

This project is licensed under the MIT License - see the LICENSE file for details.

---

**Happy Performance Testing!** 🚀
