import http from "k6/http";
import { check, sleep } from "k6";
import { Rate, Trend } from "k6/metrics";
import { randomIntBetween } from "https://jslib.k6.io/k6-utils/1.2.0/index.js";

// Custom metrics - make sure to export them to make them available in Grafana
export const errorRate = new Rate("error_rate");
export const requestDuration = new Trend("request_duration");
export const successfulChecks = new Rate("successful_checks");

// Get configuration from environment variables
const TARGET_API_URL = __ENV.TARGET_API_URL || "https://api.example.com/api/v1/endpoint";
const API_AUTH_TOKEN = __ENV.API_AUTH_TOKEN || "";
const SELECTED_SCENARIO = __ENV.SCENARIO || "smoke";

// Validate required environment variables
if (!TARGET_API_URL || TARGET_API_URL === "https://api.example.com/api/v1/endpoint") {
  console.error("ERROR: TARGET_API_URL environment variable is required and must be set to your actual API endpoint");
  console.error("Please set TARGET_API_URL in your .env file or environment");
}

// Define all scenario configurations
const scenarioConfigs = {
  smoke: {
    executor: "constant-vus",
    vus: 1,
    duration: "30s",
    tags: { test_type: "smoke" },
  },
  load: {
    executor: "ramping-vus",
    startVUs: 1,
    stages: [
      { duration: "1m", target: 10 },
      { duration: "3m", target: 10 },
      { duration: "1m", target: 0 },
    ],
    gracefulRampDown: "30s",
    tags: { test_type: "load" },
  },
  stress: {
    executor: "ramping-vus",
    startVUs: 1,
    stages: [
      { duration: "2m", target: 50 },
      { duration: "5m", target: 50 },
      { duration: "2m", target: 100 },
      { duration: "5m", target: 100 },
      { duration: "2m", target: 0 },
    ],
    gracefulRampDown: "30s",
    tags: { test_type: "stress" },
  },
  spike: {
    executor: "ramping-vus",
    startVUs: 1,
    stages: [
      { duration: "10s", target: 1 },
      { duration: "1m", target: 100 },
      { duration: "3m", target: 100 },
      { duration: "1m", target: 1 },
    ],
    gracefulRampDown: "30s",
    tags: { test_type: "spike" },
  },
  soak: {
    executor: "constant-vus",
    vus: 5,
    duration: "30m",
    tags: { test_type: "soak" },
  },
};

// Determine which scenarios to include
const activeScenarios = {};
if (SELECTED_SCENARIO === "all") {
  // Include all scenarios
  Object.assign(activeScenarios, scenarioConfigs);
} else if (scenarioConfigs[SELECTED_SCENARIO]) {
  // Include only the selected scenario
  activeScenarios[SELECTED_SCENARIO] = scenarioConfigs[SELECTED_SCENARIO];
} else {
  console.error(
    `Unknown scenario: ${SELECTED_SCENARIO}. Defaulting to smoke test.`
  );
  activeScenarios.smoke = scenarioConfigs.smoke;
}

// Test configuration
export const options = {
  // Only include active scenarios
  scenarios: activeScenarios,
  thresholds: {
    http_req_duration: ["p(95)<850", "p(99)<1500"],
    "http_req_duration{status:200}": ["avg<500"],
    http_req_failed: ["rate<0.01"],
    // Add thresholds for custom metrics
    error_rate: ["rate<0.05"],
    successful_checks: ["rate>0.95"],
  },
  // Important: explicitly set InfluxDB tags for better visualization
  tags: {
    api: "target-api",
    version: "v1",
  },
  // Ensure all metrics are properly sent to InfluxDB
  noConnectionReuse: false,
  // Don't discard response bodies to ensure we can check content
  discardResponseBodies: false,
};

// Default function that is executed for each virtual user
export default function () {
  const url = TARGET_API_URL;

  // Prepare headers - include auth token if provided
  const headers = {
    "Content-Type": "application/json",
    "User-Agent": "k6-performance-test",
  };

  if (API_AUTH_TOKEN) {
    headers["Authorization"] = `Bearer ${API_AUTH_TOKEN}`;
  }

  // Add custom headers and tags for better filtering in Grafana
  const params = {
    headers: headers,
    tags: {
      name: "TargetAPI",
      endpoint: "api_endpoint",
      test_type: SELECTED_SCENARIO,
    },
  };

  // Make the API request
  const startTime = new Date().getTime();
  const response = http.get(url, params);
  const duration = new Date().getTime() - startTime;

  // Record custom metrics
  requestDuration.add(duration, {
    endpoint: "api_endpoint",
    test_type: SELECTED_SCENARIO,
  });

  // Debug logging for the first iteration
  if (__ITER === 0) {
    console.log("Target URL:", url);
    console.log("Response Status Code:", response.status);
    console.log("Response Content Type:", response.headers["Content-Type"]);
    console.log(
      "Response Body Length:",
      response.body ? response.body.length : 0
    );
    console.log("Current scenario:", SELECTED_SCENARIO);

    // Log the first part of the response body
    try {
      const bodyPreview = response.body.substring(0, 200) + "...";
      console.log("Response Body Preview:", bodyPreview);
    } catch (e) {
      console.log("Error previewing response body:", e);
    }
  }

  // Perform basic checks on the response
  const checkResult = check(response, {
    "status is 200": (r) => r.status === 200,
    "response time < 850ms": (r) => r.timings.duration < 850,
    "content type is JSON": (r) =>
      r.headers["Content-Type"] &&
      r.headers["Content-Type"].includes("application/json"),
    "has response body": (r) => r.body && r.body.length > 0,
    "is valid JSON": (r) => {
      try {
        JSON.parse(r.body);
        return true;
      } catch (e) {
        return false;
      }
    },
  });

  // Record error rate and successful checks with proper tags
  errorRate.add(!checkResult, {
    endpoint: "api_endpoint",
    test_type: SELECTED_SCENARIO,
  });
  successfulChecks.add(checkResult, {
    endpoint: "api_endpoint",
    test_type: SELECTED_SCENARIO,
  });

  // Add variable sleep time between requests
  sleep(randomIntBetween(1, 3));
}

// Perform a warm-up request before the actual test
export function setup() {
  console.log("=== Test Setup ===");
  console.log(`Running scenario: ${SELECTED_SCENARIO}`);
  console.log(`Target URL: ${TARGET_API_URL}`);
  console.log(`Auth token provided: ${API_AUTH_TOKEN ? 'Yes' : 'No'}`);

  // Warm-up request to establish connection and prime any caches
  console.log("Performing warm-up request...");
  
  const headers = {
    "Content-Type": "application/json",
    "User-Agent": "k6-performance-test-warmup",
  };

  if (API_AUTH_TOKEN) {
    headers["Authorization"] = `Bearer ${API_AUTH_TOKEN}`;
  }

  const warmupResponse = http.get(TARGET_API_URL, { headers });
  console.log(`Warm-up request status: ${warmupResponse.status}`);

  // Log the response format for debugging
  try {
    if (warmupResponse.body) {
      const body = JSON.parse(warmupResponse.body);
      console.log("Warm-up response type:", typeof body);
      if (Array.isArray(body)) {
        console.log("Warm-up response is array with length:", body.length);
      } else if (typeof body === 'object') {
        console.log("Warm-up response keys:", Object.keys(body).join(", "));
      }
    }
  } catch (e) {
    console.log("Warm-up response is not valid JSON:", e.message);
  }

  sleep(2);

  return {
    targetUrl: TARGET_API_URL,
    scenario: SELECTED_SCENARIO,
  };
}

export function teardown(data) {
  console.log("=== Test Teardown ===");
  console.log(`Completed scenario: ${data.scenario}`);
  console.log(`Target URL: ${data.targetUrl}`);
}
